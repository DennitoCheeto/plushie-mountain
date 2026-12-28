extends GutTest
## Spec 06 §5 (#91): the conveyor belts. Bought in the tree (era 2), the builders lay a belt from the
## top of the shaft to the press. What the lift brings up and what the ground's haulers leave at its
## start rides to the press on its own; a full belt makes a growing pile at its start, and a sign
## shows how many things a second it carries. In era 3 belts run along the levels from near the face
## to the lift stop, and the haulers below leave their loads at them.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(91)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_tree = _main.upgrades.tree
	_main.stock.diamonds = RICH
	# Quick builders, so that a test does not wait for a lift or a belt.
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 600.0
	_main.pit.rules = rules
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_the_builders_lay_a_belt_from_the_top_of_the_shaft_to_the_press() -> void:
	await _lift_standing()
	assert_eq(_main.belts.most(), 0)
	GearKit.add(_main.upgrades, &"crank_belt")
	await wait_process_frames(2)
	assert_eq(_main.belts.all.size(), 1, "the builders start the belt")
	var belt: Belt = _main.belts.all[0]
	assert_eq(belt.right, _main.belts.home_x(), "at the top of the shaft")
	var at_end: Array[bool] = [false]
	var watch: Callable = func() -> void:
		for builder: Builder in _main.builders:
			at_end[0] = at_end[0] or absf(builder.site_x - belt.left) < 80.0
	get_tree().process_frame.connect(watch)
	var runs: Callable = func() -> bool: return _main.belts.home_running()
	assert_true(await wait_until(runs, 5.0), "the belt never ran")
	get_tree().process_frame.disconnect(watch)
	assert_true(at_end[0], "the builders worked at its end")
	assert_eq(belt.left, _main.crew.home_x + Camp.PRESS_X, "it reaches the press")


func test_loads_that_come_up_the_shaft_ride_the_belt_to_the_press_on_their_own() -> void:
	await _belt_standing()
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	# The only hauler works below: nobody carries anything home on the ground.
	var below: Hauler = _main.hauler
	below.goal = 1
	for x: float in [560.0, 600.0, 640.0]:
		_lay(Vector2(x, _main.pit.level_y(1) + 10.0))
	var rode: Array[bool] = [false]
	var watch: Callable = func() -> void: rode[0] = rode[0] or _main.belts.all[0].count() > 0
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 3
	assert_true(await wait_until(home, 60.0), "the load from level 1 never came home")
	get_tree().process_frame.disconnect(watch)
	assert_true(rode[0], "it rode the belt")
	assert_eq(below.level, 1, "the hauler stayed below")


func test_a_ground_hauler_leaves_its_load_at_the_start_of_the_belt() -> void:
	await _belt_standing()
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	for x: float in [560.0, 600.0, 640.0]:
		_lay(Vector2(x, Main.RULES.ground_y))
	var leftmost: Array[float] = [INF]
	var watch: Callable = func() -> void: leftmost[0] = minf(leftmost[0], hauler.position.x)
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 3
	assert_true(await wait_until(home, 60.0), "the load never came home")
	get_tree().process_frame.disconnect(watch)
	assert_gt(leftmost[0], _main.belts.home_x() - 40.0, "it never walked further than the belt")


func test_a_full_belt_makes_a_growing_pile_and_its_sign_shows_how_much_it_carries() -> void:
	await _belt_standing()
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	assert_eq(_main.conveyors.signs.belt_sign(), "17.8/s")
	var things: Array = []
	for i: int in Conveyors.HEAP_ALL + 20:
		things.append(_lay(Vector2(560.0, Main.RULES.ground_y)))
		assert_true(_main.debris.pick(things[-1]))
	_main.belts.drop_home(things)
	await wait_process_frames(2)
	var waiting: int = _main.belts.home_pile.size()
	assert_gt(waiting, Conveyors.HEAP_ALL, "a pile at its start")
	# Spec 07 §4 (#113): drawn by the belts in batches; a pile of tens of thousands of nodes in
	# the scene slowed every frame, so they wait outside it.
	for node: Node2D in _main.belts.home_pile:
		assert_false(node.is_inside_tree(), "waits outside the scene")
	_main.look_at_point(Vector2(_main.belts.home_x(), Main.RULES.ground_y))
	await wait_process_frames(1)
	var on_belts: int = 0
	for belt: Belt in _main.belts.all:
		on_belts += belt.count()
	var drawn: int = _main.conveyors.shown()
	assert_eq(drawn, Conveyors.heap_shown(waiting) + on_belts, "a heap; a sign counts them all")
	# More comes than it carries: the pile grows.
	await wait_seconds(0.25)
	var more: Array = []
	for i: int in 10:
		more.append(_lay(Vector2(560.0, Main.RULES.ground_y)))
		assert_true(_main.debris.pick(more[-1]))
	_main.belts.drop_home(more)
	await wait_process_frames(1)
	assert_gt(_main.belts.home_pile.size(), waiting, "it grows")
	GearKit.add(_main.upgrades, &"fast_belt")
	assert_eq(_main.conveyors.signs.belt_sign(), "26.7/s", "a faster belt carries more")


func test_in_era_three_a_hauler_below_leaves_its_load_at_the_belt_along_its_level() -> void:
	await _belt_standing()
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"factory": 1, "level_belts": 1}, true)
	GearKit.give(_main.upgrades, levels)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	# The face of level 1 has moved away from the shaft.
	var grid: MountainGrid = _main.mountain.grid
	var row: int = _main.pit.level_row(1)
	for column: int in 14:
		while grid.is_solid(Vector2i(column, row)):
			assert_true(_main.mountain.remove(Vector2i(column, row), true))
	# Haulers have worked there for a while: a belt runs along the level, laid out to the face.
	var along: Callable = func() -> bool:
		_main.belts.note(1)
		var laid: Belt = _main.belts.level_belt(1)
		return laid != null and laid.is_running() and not laid.extending
	assert_true(await wait_until(along, 5.0), "no belt along level 1")
	var belt: Belt = _main.belts.level_belt(1)
	assert_eq(belt.left, _main.lifts.drop_x(), "from the lift stop")
	assert_almost_eq(belt.right, _main.pit.face_x(grid, 1) - Main.PIT.belt_face_gap, 1.0)
	var below: Hauler = _main.hauler
	below.goal = 1
	var face: float = _main.pit.face_x(grid, 1)
	for x: float in [face - 60.0, face - 40.0, face - 20.0]:
		_lay(Vector2(x, _main.pit.level_y(1) + 10.0))
	var leftmost: Array[float] = [INF]
	var on_belt: Array[bool] = [false]
	var watch: Callable = func() -> void:
		if below.state == Hauler.State.HOME and below.level == 1:
			leftmost[0] = minf(leftmost[0], below.position.x)
		on_belt[0] = on_belt[0] or belt.count() > 0
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 3
	assert_true(await wait_until(home, 60.0), "the load from level 1 never came home")
	get_tree().process_frame.disconnect(watch)
	assert_true(on_belt[0], "it rode the belt along the level")
	assert_gt(leftmost[0], belt.left + 60.0, "the hauler never carried it to the lift stop")


## The tree with level 1 standing (as if dug long ago), the garage and ladders too.
func _open() -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "workshop": 1, "big_mallet": 1, "ladders": 1, "level_1": 1}, true)
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## Level 1 open and a lift running in the shaft.
func _lift_standing() -> void:
	_open()
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels["lift"] = 1
	GearKit.give(_main.upgrades, levels)
	var up: Callable = func() -> bool: return _main.lifts.reaches(1)
	assert_true(await wait_until(up, 5.0), "the lift never ran")


## A lift and a belt home running.
func _belt_standing() -> void:
	await _lift_standing()
	GearKit.add(_main.upgrades, &"crank_belt")
	GearKit.add(_main.upgrades, &"belt")
	var runs: Callable = func() -> bool: return _main.belts.home_running()
	assert_true(await wait_until(runs, 5.0), "the belt never ran")


## A thing out of the mountain, lying at `at`.
func _lay(at: Vector2) -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Smasher.cell_in_row(grid, 0)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	_main.debris.lay(node)
	return node
