extends GutTest
## Spec 08 §5 (#149): belts to the far end. Late in the game the crew works at the far right end of the
## mountain and what it digs rides home over the whole way; the builders follow the face on their own;
## a belt that is too short says so at its end and on its card; a belt full of things from one end to the
## other is saved.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const PATH: String = "user://test_54_far_belts.dat"
## Near the last of the 1,800 columns.
const FAR_COLUMN: int = 1600
const CREW: int = 24

var _main: Main


func before_each() -> void:
	seed(149)
	SaveFile.erase(PATH)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_the_crew_works_at_the_far_end_and_the_junk_rides_home() -> void:
	await _start_late(FAR_COLUMN, 0.0)
	var belts: Belts = _main.belts
	var far: float = Main.RULES.face_x + (FAR_COLUMN - 30) * Main.RULES.cell
	assert_gt(belts.level_belt(0).right, far, "the belt ends at the face")
	var arrived: int = _main.stock.arrived
	var walked_home: Array[bool] = [false]
	var watch: Callable = func() -> void:
		for hauler: Hauler in _main.haulers:
			if hauler.level == 0 and hauler.goal == 0 and hauler.carried() > 0:
				walked_home[0] = walked_home[0] or hauler.position.x < far - 4000.0
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 8.0
	var loose: int = _main.mountain.grid.removed_count
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 50
	assert_true(await wait_until(home, 400.0), "nothing from the far end came home")
	get_tree().process_frame.disconnect(watch)
	assert_gt(_main.mountain.grid.removed_count, loose + 50, "the crew digs there")
	assert_gt(belts.brought_along, 50, "it rode the long belts")
	assert_false(walked_home[0], "nobody carried it all the way")


func test_the_builders_follow_the_face_on_their_own() -> void:
	await _start_late(FAR_COLUMN, 0.0)
	var belt: Belt = _main.belts.level_belt(0)
	var rules: PitRules = Main.PIT.duplicate()
	rules.belt_lay_speed = 2000.0
	_main.pit.rules = rules
	# The belt ends where the face was a while ago.
	belt.right -= 3000.0
	var before: float = belt.right
	Engine.time_scale = 4.0
	var there: Callable = func() -> bool: return belt.length() >= _main.belts.wanted(0) - 200.0
	assert_true(await wait_until(there, 30.0), "the belt never reached the face again")
	assert_gt(belt.right, before + 2500.0)


func test_a_belt_that_is_too_short_says_so_at_its_end_and_on_its_card() -> void:
	await _start_late(FAR_COLUMN, 0.0)
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var page: MachinesPage = _main.menus.machines_page
	var belt: Belt = _main.belts.level_belt(0)
	page.refresh()
	var card: MachineCard = page.cards[MachineYard.DEPTH_BELTS]
	assert_eq(_main.conveyors.short_sign(belt), "", "it reaches the face")
	assert_false(card.line_label.text.contains("further on"), card.line_label.text)
	# As if the last levels were not bought yet.
	var machines: Machines = _main.upgrades.machines
	var saved: Dictionary = machines.to_save()
	for i: int in 4:
		saved["bought"].erase("longer_%d" % (17 - i))
	machines.load_save(saved)
	page.refresh()
	var missing: String = Short.number(roundi(_main.belts.short_by(0)))
	assert_gt(_main.belts.short_by(0), 1000.0)
	assert_eq(_main.conveyors.short_sign(belt), "The face is %s further on" % missing)
	var most: String = Short.number(roundi(_main.belts.most_short))
	assert_true(card.line_label.text.ends_with("The face is %s further on" % most))
	var sign: Rect2 = _main.conveyors.short_rect(belt)
	assert_false(sign.intersects(_main.conveyors.sign_rect(belt)), "beside the belt's own sign")


func test_a_belt_full_from_end_to_end_is_saved_and_comes_back_exactly() -> void:
	await _start_late(FAR_COLUMN, 30.0)
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	assert_gt(_main.belts.level_belt(0).count(), 4000, "thousands on one belt")
	_main.save_path = PATH
	var before: Dictionary = _main.belts.to_save(GameSave.id_of)
	assert_true(_main.save())
	_main.save_path = ""
	_main.free()
	_main = _open(PATH)
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var after: Dictionary = _main.belts.to_save(GameSave.id_of)
	assert_eq(after["belts"].size(), before["belts"].size())
	for i: int in before["belts"].size():
		var old: Array = before["belts"][i]
		var now: Array = after["belts"][i]
		# Where each thing lies, to a hundredth of a pixel (index 8); all else is the same.
		var old_spots: PackedFloat32Array = old[8]
		var now_spots: PackedFloat32Array = now[8]
		var off: float = 0.0
		for each: int in mini(old_spots.size(), now_spots.size()):
			off = maxf(off, absf(old_spots[each] - now_spots[each]))
		assert_lt(off, 0.01, "belt %d" % i)
		old.remove_at(8)
		now.remove_at(8)
		assert_true(old == now, "belt %d: the same things in the same lanes" % i)


func test_only_the_top_of_a_big_load_is_in_the_scene() -> void:
	await _start_late(FAR_COLUMN, 0.0)
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.haulers[0]
	var count: int = hauler.carried()
	for i: int in 60:
		hauler.carry_again(_main.mountain.drawing_of(i))
	assert_eq(hauler.carried(), count + 60)
	assert_lte(hauler._load.get_child_count(), Hauler.CART_SHOWN + 1)
	assert_eq(hauler.load_ids().size(), count + 60, "all of it is saved")
	var lying: int = _main.debris.count()
	# Sent away it lets go of everything (a bonk leaves the load in the wheelbarrow, spec 08b).
	hauler.leaving = true
	hauler._was_bonked()
	assert_eq(_main.debris.count(), lying + count + 60, "all of it falls out")


## The game near its end: everything bought, the mountain dug back to `column`, and belts up to the
## faces with a thing every `apart` pixels (0: empty).
func _start_late(column: int, apart: float) -> void:
	var fresh: Main = MAIN.instantiate()
	add_child(fresh)
	var saved: Dictionary = DugMountain.late_game(fresh, column, CREW)
	DugMountain.lay_belts(fresh, apart)
	saved["belts"] = fresh.belts.to_save(func(id: int) -> int: return id)
	fresh.belts.all.clear()
	fresh.free()
	assert_true(SaveFile.write(PATH, saved))
	_main = _open(PATH)
	_main.save_path = ""
	await wait_physics_frames(2)


func _open(path: String) -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = path
	add_child_autofree(main)
	main.save_path = ""
	return main
