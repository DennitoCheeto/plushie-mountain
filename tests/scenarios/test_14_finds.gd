extends GutTest
## Spec 04 §8 (#50): finds sparkle in the mountain and can be clicked; each becomes a statue at the
## base that gives its lasting bonus, and idle gremlins gather to worship it; an unclicked find
## still arrives and becomes a statue.

## Home right next to the mountain, as in the other tests about carrying (the long road is
## test_09).
const SHORT_ROAD_HOME: float = 90.0

var _main: Main


func before_each() -> void:
	seed(50)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	# Only the player (and the haulers) touch the finds here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_find_turns_up_in_the_mountain_and_sparkles() -> void:
	var finds: Finds = _main.finds
	assert_null(finds.waiting(), "none at the very start")
	assert_almost_eq(finds.left, Main.FINDS.first_seconds, 1.0, "the first one comes later")
	var chimes: Array[int] = [0]
	_main.sounds.played.connect(
		func(sound: StringName) -> void: chimes[0] += int(sound == Sounds.FOUND)
	)
	finds.left = 0.05
	var turned_up: Callable = func() -> bool: return finds.waiting() != null
	assert_true(await wait_until(turned_up, 2.0), "a find turned up")
	var out: Finds.Out = finds.waiting()
	assert_eq(out.kind, Main.FINDS.order[0])
	var grid: MountainGrid = _main.mountain.grid
	assert_eq(ThingLook.kind_of(grid, out.id).id, out.kind, "it is drawn as the find")
	assert_true(grid.is_reachable(out.cell), "on the slope, where it can be seen")
	assert_gte(out.cell.y, Main.CREW.reach_rows, "above where the smashers hit")
	assert_eq(chimes[0], 1, "a chime")
	assert_true(_main.note_label.visible)
	assert_eq(_main.note_label.text, Main.FIND_NOTE)
	# While one waits, no other turns up.
	finds.left = 0.05
	await wait_seconds(0.3)
	assert_eq(finds.out_there().size(), 1)
	assert_eq(finds.spawned, 1)


func test_a_clicked_find_flies_home_and_becomes_a_statue_that_helps_and_is_worshipped() -> void:
	var out: Finds.Out = _place_find(Vector2i(_main.mountain.grid.face(0) + 5, -1))
	var walk: float = _main.upgrades.walk_factor()
	var arrived: int = _main.stock.arrived
	await _click(_main.finds.position_of(out))
	assert_eq(_main.mountain.grid.locate(out.id, out.cell.x), Finds.NOWHERE, "out of the mountain")
	assert_false(_main.hands.holding, "the click did not grab")
	assert_eq(_main.finds.flights(), 1, "it flies home")
	assert_eq(_main.upgrades.statues.level(&"shoe"), 1)
	assert_almost_eq(_main.upgrades.walk_factor(), walk * 1.15, 0.0001, "haulers walk faster")
	assert_eq(_main.stock.arrived, arrived + 1, "it counts as removed")
	assert_string_contains(_main.statues_label.text, "Statues 1 / 20")
	assert_true(_main.statues_panel.is_visible_in_tree())
	assert_eq(_main.shrine.level_of(&"shoe"), 0, "not there yet")
	var landed: Callable = func() -> bool: return _main.shrine.level_of(&"shoe") == 1
	assert_true(await wait_until(landed, 5.0), "it never reached its pedestal")
	assert_eq(_main.finds.flights(), 0)
	# The builders have nothing to build: they come over, bow, dance and bring flowers.
	Engine.time_scale = 4.0
	var worshipping: Callable = func() -> bool:
		return _main.builders.any(func(each: Builder) -> bool: return each.is_worshipping())
	assert_true(await wait_until(worshipping, 20.0), "nobody came to worship")
	var spot: float = _main.shrine.world_spot(&"shoe").x
	for builder: Builder in _main.builders:
		if builder.is_worshipping():
			assert_almost_eq(builder.position.x, spot, 60.0, "at the statue")
	assert_gt(_main.shrine.flowers_at(&"shoe"), 0, "an offering")


func test_an_unclicked_find_is_carried_home_and_still_becomes_a_statue() -> void:
	# It only carries here; a digging hauler that finds one is in test_59.
	_main.hauler.mountain = null
	_main.hauler.state = Hauler.State.IDLE
	var out: Finds.Out = _place_find(Vector2i(_main.mountain.grid.face(0), 0))
	# Knocked loose like any other thing (here by hand): it lies around until a hauler comes.
	var mountain: Mountain = _main.mountain
	var kind: ThingKind = ThingLook.kind_of(mountain.grid, out.id)
	var flyer: MeshInstance2D = mountain.copy_of(out.cell)
	assert_true(mountain.remove(out.cell))
	_main._on_loose(kind, flyer)
	assert_eq(out.node, flyer, "it is followed off the mountain")
	var diamonds: int = _main.stock.diamonds
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.shrine.level_of(&"shoe") == 1
	assert_true(await wait_until(home, 30.0), "the hauler never brought it home")
	assert_eq(_main.upgrades.statues.level(&"shoe"), 1)
	assert_true(_main.finds.out_there().is_empty())
	assert_false(_main.mountain.grid.finds.has(out.id))
	assert_gt(_main.stock.arrived, arrived, "it counts as removed")
	assert_eq(_main.stock.diamonds, diamonds, "a find is not pressed into diamonds")


func test_the_second_of_a_pair_makes_a_bigger_statue() -> void:
	_main.upgrades.statues.add(&"shoe")
	_main.shrine.raise(&"shoe", 1, true)
	_main.finds.spawned = Main.FINDS.order.find(&"shoe", 1)
	var out: Finds.Out = _place_find(Vector2i(_main.mountain.grid.face(0) + 7, -1))
	assert_eq(out.kind, &"shoe")
	await _click(_main.finds.position_of(out))
	var bigger: Callable = func() -> bool: return _main.shrine.level_of(&"shoe") == 2
	assert_true(await wait_until(bigger, 5.0))
	assert_almost_eq(_main.upgrades.walk_factor(), 1.4, 0.0001)
	assert_string_contains(_main.hud.find_toast.hint_label.text, "Both shoes")


func test_a_buried_find_can_be_clicked_too_even_zoomed_far_out() -> void:
	var grid: MountainGrid = _main.mountain.grid
	var buried: Vector2i = Vector2i(grid.face(0) + 20, 3)
	assert_false(grid.is_reachable(buried))
	var out: Finds.Out = _place_find(buried)
	_main.zoom_to(0.05)
	await wait_process_frames(2)
	assert_false(_main.mountain.detailed, "the far picture shows")
	var at: Vector2 = _main.to_screen(_main.finds.position_of(out)) + Vector2(15, 10)
	await _click(_main.to_world(at))
	assert_eq(grid.locate(out.id, buried.x), Finds.NOWHERE)
	assert_eq(_main.upgrades.statues.level(&"shoe"), 1)


func test_a_click_beside_a_find_still_grabs_the_mountain() -> void:
	var out: Finds.Out = _place_find(Vector2i(_main.mountain.grid.face(0) + 5, -1))
	await _click(_main.finds.position_of(out) + Vector2(0, 400), false)
	assert_true(_main.hands.holding)
	assert_eq(_main.finds.flights(), 0)


## The next find, put into this cell (row -1: the top of that column).
func _place_find(at: Vector2i) -> Finds.Out:
	var grid: MountainGrid = _main.mountain.grid
	if at.y < 0:
		at.y = grid.height(at.x) - 1
	assert_true(_main.finds.place(at))
	return _main.finds.waiting()


## A left click at this world point (held down unless `release`).
func _click(point: Vector2, release: bool = true) -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = _main.to_screen(point)
	_main._unhandled_input(press)
	await wait_process_frames(1)
	if release:
		var up: InputEventMouseButton = press.duplicate()
		up.pressed = false
		_main._unhandled_input(up)
		await wait_process_frames(1)
