extends GutTest
## Spec 08 §5 (#150): depths to the bottom. The builders dig the shaft down to the last depth, whose floor is
## the bottom of the pit; the crew rides the lift there, digs, and the junk gets home; big things crack and
## finds can be clicked down there as anywhere else; a game at the bottom is saved.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const PATH: String = "user://test_55_giant_depths.dat"
const BOTTOM: int = 12
## The mountain is dug back this far when the crew works at the bottom.
const COLUMN: int = 12
const CREW: int = 26

var _main: Main


func before_each() -> void:
	seed(150)
	SaveFile.erase(PATH)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_the_shaft_is_dug_down_to_the_bottom_of_the_pit() -> void:
	_main = _open("")
	await wait_physics_frames(2)
	var machines: Machines = _main.upgrades.machines
	var bought: Array[String] = []
	for level: int in range(1, BOTTOM):
		bought.append("depth_%d" % level)
	machines.load_save({"bought": bought})
	_main.upgrades.tree.load_save({"workshop": 1, "factory": 1})
	_main.stock.diamonds = 10_000_000
	assert_true(_main.yard.level_up(&"shaft"))
	await wait_process_frames(2)
	assert_eq(_main.pit.levels(), BOTTOM, "bought, but not dug yet")
	assert_gt(_main.pit.shaft_y(), _main.pit.level_y(BOTTOM - 1), "the builders dig")
	machines.tick(1000.0)
	await wait_process_frames(2)
	assert_eq(_main.pit.levels(), BOTTOM + 1)
	assert_eq(_main.mountain.grid.shaft_bottom, -Main.RULES.pit_rows, "down to the last row")
	assert_string_contains(_main.note_label.text, "the very bottom")
	assert_true(machines.is_maxed(&"shaft"), "there is no deeper one")
	assert_gt(_main.world_rect().end.y, _main.pit.level_y(BOTTOM), "the player can look there")


func test_the_crew_works_at_the_bottom_and_the_junk_gets_home() -> void:
	await _start_deep()
	var pit: Pit = _main.pit
	for worker: Carrier in _main.smashers + _main.haulers:
		worker.put_on(BOTTOM)
	_only_at(BOTTOM)
	var loose: Array[int] = [0]
	for smasher: Smasher in _main.smashers:
		smasher.hit.connect(
			func(at: Vector2) -> void: loose[0] += int(at.y > pit.level_y(BOTTOM - 1))
		)
	var arrived: int = _main.stock.arrived
	Engine.time_scale = 6.0
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 60
	assert_true(await wait_until(home, 120.0), "nothing from the bottom came home")
	assert_gt(loose[0], 10, "they dig down there")
	assert_gt(_main.lifts.lifted + _main.belts.pumped, 50, "it came up the shaft")
	for node: MeshInstance2D in _main.debris.things():
		if node.has_meta(Debris.LYING):
			assert_lte(node.position.y, pit.level_y(BOTTOM) + 40.0, "nothing lies under the bottom")


func test_raccoons_ride_the_lift_to_the_bottom_and_back_up() -> void:
	await _start_deep()
	var smasher: Smasher = _main.smashers[1]
	var hauler: Hauler = _main.haulers[1]
	for worker: Carrier in [smasher, hauler]:
		worker.put_on(0)
		worker.position = Vector2(_main.lifts.drop_x() - 60.0, worker.floor_y)
	var rode: Dictionary[Gremlin, bool] = {}
	var climbed: Array[bool] = [false]
	var watch: Callable = func() -> void:
		for worker: Gremlin in [smasher, hauler]:
			if worker.is_riding():
				rode[worker] = true
				assert_false(worker.can_be_bonked(), "nothing falls on its head there")
			climbed[0] = climbed[0] or worker.is_climbing()
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	for to: int in [BOTTOM, 0]:
		rode.clear()
		smasher.goal = to
		hauler.goal = to
		var there: Callable = func() -> bool: return smasher.level == to and hauler.level == to
		assert_true(await wait_until(there, 60.0), "they never got to depth %d" % to)
		assert_eq(rode.size(), 2, "both rode the lift")
		assert_almost_eq(smasher.floor_y, smasher.floor_of(to), 0.01, "it stands on that floor")
	get_tree().process_frame.disconnect(watch)
	assert_false(climbed[0], "no ladder")


func test_a_short_way_is_still_climbed() -> void:
	await _start_deep()
	var smasher: Smasher = _main.smashers[1]
	smasher.put_on(1)
	assert_false(smasher._rides(2), "one small depth")
	assert_true(smasher._rides(BOTTOM), "all the way down")


func test_what_comes_loose_up_the_slope_rolls_down_to_the_foot_of_a_giant_face() -> void:
	await _start_deep()
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var grid: MountainGrid = _main.mountain.grid
	var pit: Pit = _main.pit
	var level: int = BOTTOM
	var row: int = pit.level_row(level) + 70
	var at: Vector2i = Vector2i(grid.face(row), row)
	var face: float = pit.face_x(grid, level)
	assert_gt(grid.centre(at).x, face + 500.0, "far up the slope over that face")
	assert_eq(pit.level_under(grid.centre(at).y), level)
	var flyer: MeshInstance2D = _main.mountain.copy_of(at)
	assert_true(_main.mountain.remove(at))
	_main.debris.throw(flyer)
	var last: float = grid.centre(at).x
	for i: int in 600:
		_main.debris._process(1.0 / 60.0)
		if flyer.has_meta(Debris.LYING):
			break
		var bit: Debris.Bit = _main.debris._flying[-1]
		assert_lt(absf(bit.position.x - last), 60.0, "it never jumps")
		last = bit.position.x
	assert_true(flyer.has_meta(Debris.LYING), "it came to rest")
	assert_lt(flyer.position.x, face, "in front of the face, where the crew walks")
	assert_almost_eq(flyer.position.y, pit.level_y(level), 40.0, "on its floor")


func test_big_things_crack_and_finds_can_be_clicked_at_the_bottom() -> void:
	await _start_deep()
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var grid: MountainGrid = _main.mountain.grid
	var bottom: int = -Main.RULES.pit_rows
	var big: Vector2i = Mountain.NONE
	for column: int in range(COLUMN, Main.RULES.columns):
		if grid.is_heavy(grid.id_at(Vector2i(column, bottom))):
			big = Vector2i(column, bottom)
			break
	assert_ne(big, Mountain.NONE, "there are big things in the last row")
	DugMountain.dig(grid, big.x, Main.RULES.pit_rows)
	var smasher: Smasher = _main.smashers[1]
	smasher.put_on(BOTTOM)
	assert_eq(Smasher.big_in_row(grid, smasher.floor_row()), big, "it stands at the face")
	var id: int = grid.id_at(big)
	smasher.target = big
	smasher._strike()
	assert_true(grid.cracks.has(id) or grid.broken.has(id), "a hit cracks it")
	for i: int in Main.RULES.heavy_hits:
		_main.mountain.crack(big, smasher.crack_power())
	assert_false(grid.is_heavy(id), "and it breaks in the end")
	# A find among the junk of the last row.
	var at: Vector2i = Vector2i(big.x + 1, bottom)
	while grid.is_heavy(grid.id_at(at)):
		at.x += 1
	assert_true(_main.finds.place(at))
	var spawned: int = _main.finds.flights()
	assert_true(_main.finds.click(grid.centre(at)))
	assert_eq(_main.finds.flights(), spawned + 1, "it flies home")


func test_the_depths_tab_shows_all_twelve_on_the_screen() -> void:
	await _start_deep()
	_main.menus.open(Menus.Page.CREW)
	_main.menus.show_crew_tab(&"depths")
	await wait_process_frames(3)
	var table: PinTable = _main.menus.pin_table
	assert_eq(table.levels_shown(), BOTTOM + 1)
	var screen: Rect2 = Rect2(Vector2.ZERO, Main.SCREEN)
	for level: int in BOTTOM + 1:
		var button: Rect2 = table.plus(&"hauler", level).get_global_rect()
		assert_true(screen.encloses(button), "depth %d at %s" % [level, button])
	assert_true(_main.crew_control.change_pin(&"hauler", BOTTOM, 1), "one is pinned to the bottom")


func test_a_game_at_the_bottom_is_saved_and_comes_back() -> void:
	await _start_deep()
	for i: int in 4:
		_main.smashers[i].put_on(BOTTOM - i)
	_main.lifts.all[0].at = 9.5
	_main.lifts.all[0].target = BOTTOM
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	_main.save_path = PATH
	var before: Dictionary = _main.save_data()
	assert_true(_main.save())
	_main.save_path = ""
	_main.free()
	_main = _open(PATH)
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	assert_eq(_main.pit.levels(), BOTTOM + 1)
	assert_eq(_main.mountain.grid.shaft_bottom, -Main.RULES.pit_rows)
	var after: Dictionary = _main.save_data()
	for part: String in ["upgrades", "mountain", "smasher_levels", "hauler_levels", "lifts"]:
		assert_true(before.has(part), part)
		assert_eq_deep(after[part], before[part])
	for i: int in 4:
		assert_eq(_main.smashers[i].level, BOTTOM - i)


## Only the work on `level` counts: the crew stays there.
func _only_at(level: int) -> void:
	_main.spread_left = 1e9
	for worker: Gremlin in _main.smashers + _main.haulers:
		worker.pinned = level


## A game with everything bought and the pit dug to the bottom, up to a few columns behind the shaft.
func _start_deep() -> void:
	var fresh: Main = MAIN.instantiate()
	add_child(fresh)
	var saved: Dictionary = DugMountain.late_game(fresh, COLUMN, CREW)
	fresh.belts.all.clear()
	fresh.free()
	assert_true(SaveFile.write(PATH, saved))
	_main = _open(PATH)
	_main.spread_left = 1e9
	for i: int in 40:
		_main.lifts.tick(10.0)
	_main.lifts.take_unloaded()
	await wait_physics_frames(2)


func _open(path: String) -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = path
	add_child_autofree(main)
	main.save_path = ""
	return main
