extends GutTest
## Spec 08 §4 (#145), fair work: every hauler has a wheelbarrow and loads it thing by thing, a pile
## grows into a heap you can see, loads go past a full belt or a full lift stop on foot, and only
## what somebody carried home is paid.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _next_column: int = 900


func before_each() -> void:
	seed(145)
	_next_column = 900
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_hauler_loads_its_wheelbarrow_thing_by_thing_in_the_time_the_data_says() -> void:
	var hauler: Hauler = _main.hauler
	var load_size: int = hauler.capacity()
	_lay_heap(load_size * 2, 300.0)
	var loading: Array[float] = [0.0]
	var steps: Dictionary[int, bool] = {}
	var pictures: Dictionary[int, bool] = {}
	var track: Callable = func() -> void:
		if hauler.is_loading():
			loading[0] += get_process_delta_time()
			pictures[hauler.anim()] = true
		steps[hauler.carried()] = true
	get_tree().process_frame.connect(track)
	Engine.time_scale = 2.0
	var full: Callable = func() -> bool: return hauler.carried() == load_size
	assert_true(await wait_until(full, 30.0), "it never filled its wheelbarrow")
	get_tree().process_frame.disconnect(track)
	assert_gte(steps.size(), load_size, "one after the other")
	assert_almost_eq(loading[0], _main.crew.load_seconds, _main.crew.load_seconds * 0.15)
	assert_true(pictures.has(PixelArt.Anim.SET), "it bends down while it loads")
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived == arrived + load_size
	assert_true(await wait_until(home, 30.0), "and takes the whole load home")


func test_a_big_pile_is_drawn_much_bigger_than_a_small_one() -> void:
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_lay_heap(6, 300.0)
	var small: float = _main.debris.heap_height(300.0, 0)
	_lay_heap(60, 300.0)
	var big: float = _main.debris.heap_height(300.0, 0)
	assert_gt(big, small + 100.0, "a heap you can see grow")


## With no more room at the belt's start a hauler walks past it and home; with room it leaves its
## load there.
func test_a_hauler_walks_past_a_full_belt_and_home() -> void:
	var belt: Belt = _home_belt()
	var hauler: Hauler = _main.hauler
	for full: bool in [true, false]:
		_main.belts.home_pile.assign([])
		if full:
			_main.belts.home_pile.assign(range(_main.pit.rules.waiting_most))
		_load(hauler, belt.right + 200.0)
		var arrived: int = _main.stock.arrived
		for i: int in 1800:
			hauler._act(1.0 / 30.0)
			if hauler.carried() == 0:
				break
		assert_eq(hauler.carried(), 0, "it got rid of its load")
		var waiting: int = _main.belts.home_pile.size()
		if full:
			assert_eq(_main.stock.arrived, arrived + 3, "it took the load home itself")
			assert_eq(waiting, _main.pit.rules.waiting_most, "no more waits than may")
		else:
			assert_eq(_main.stock.arrived, arrived, "the belt takes it home")
			assert_eq(waiting, 3, "left at the belt")


## The same below the ground: with a full lift stop it climbs the ladders with its load.
func test_a_hauler_climbs_past_a_full_lift_stop() -> void:
	_main.upgrades.tree.load_save({"level_1": 1, "lift": 1})
	_main.lifts.tick(0.0)
	_main.lifts.tick(_main.pit.rules.lift_build_seconds)
	assert_true(_main.lifts.reaches(1))
	_main.pit.tick(60.0)
	var hauler: Hauler = _main.hauler
	hauler.put_on(1)
	hauler.goal = 1
	_main.lifts.piles[1] = range(_main.pit.rules.waiting_most)
	_load(hauler, _main.pit.shaft_right())
	var climbed: bool = false
	for i: int in 1800:
		hauler._act(1.0 / 30.0)
		climbed = climbed or hauler.climbs_now()
		if hauler.carried() == 0:
			break
	assert_true(climbed, "up the ladder")
	assert_eq(_main.lifts.waiting_at(1), _main.pit.rules.waiting_most)
	assert_eq(_main.stock.arrived, 3, "and home")


## At a full face the smashers leave one after the other, so that the rest digs on once there is room.
func test_smashers_do_not_all_leave_a_full_face_at_once() -> void:
	var pause: float = _main.crew.helper_seconds
	assert_true(_main.debris.lets_help(0, pause))
	assert_false(_main.debris.lets_help(0, pause), "the next one waits")
	assert_true(_main.debris.lets_help(1, pause), "another level has its own turn")
	_main.debris._process(pause + 0.1)
	assert_true(_main.debris.lets_help(0, pause))


## A smasher only helps near its face: with a full belt it does not leave, and loaded it waits there.
func test_a_smasher_never_walks_home_past_a_full_belt() -> void:
	var belt: Belt = _home_belt()
	var smasher: Smasher = _main.smasher
	smasher.position.x = belt.right
	assert_true(smasher.is_way_free())
	_main.belts.home_pile.assign(range(_main.pit.rules.waiting_most))
	assert_false(smasher.is_way_free(), "no room at the belt")
	smasher.carry_again(_take_one())
	smasher._enter(Smasher.State.CARRY)
	for i: int in 300:
		smasher._act(1.0 / 30.0)
	assert_eq(smasher.carried(), 1, "it waits with its load")
	assert_almost_eq(smasher.position.x, belt.right, 1.0, "at the belt")
	_main.belts.home_pile.clear()
	smasher._act(1.0 / 30.0)
	assert_eq(smasher.carried(), 0, "room again: it leaves it there")


func _home_belt() -> Belt:
	_main.upgrades.tree.load_save({"crank_belt": 1, "level_1": 1})
	_main.belts.tick(0.0)
	var belt: Belt = _main.belts.all[0]
	belt.build = Pit.Build.UP
	belt.left = belt.right - 200.0
	return belt


## Three things in the hauler's wheelbarrow, standing at `x`; it does nothing on its own.
func _load(hauler: Hauler, x: float) -> void:
	hauler.process_mode = Node.PROCESS_MODE_DISABLED
	hauler.position.x = x
	for i: int in 3:
		hauler.carry_again(_take_one())


func _lay_heap(count: int, x: float) -> void:
	for i: int in count:
		var node: MeshInstance2D = _take_one()
		node.position = Vector2(x, Main.RULES.ground_y + 10.0)
		_main.debris.lay(node)


## A light thing from the top of a column far out.
func _take_one() -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Vector2i(_next_column, grid.height(_next_column) - 1)
	while grid.is_heavy(grid.id_at(cell)):
		_next_column += 1
		cell = Vector2i(_next_column, grid.height(_next_column) - 1)
	_next_column += 1
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell, true))
	node.set_meta(Debris.KIND, kind.id)
	return node
