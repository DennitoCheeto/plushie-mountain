extends GutTest
## Spec 06 §5 (#90): the lift in the shaft. Bought in the tree (era 2), the builders hang it in a well
## next to the ladders with a stop at every level, and put up a new stop for a new level. A hauler
## below drops its load at its level's stop instead of climbing; the lift carries it up and tips it
## out at the top, where the ground's haulers take it home. Bears ride it down to their level. A sign
## on the platform shows how full it is; a bigger platform and a faster winch come from the tree.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(90)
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
	# Quick builders, so that a test does not wait half a minute for a lift.
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	_main.pit.rules = rules
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_the_builders_hang_a_lift_with_a_stop_at_every_level_and_one_for_a_new_level() -> void:
	_open(1)
	assert_eq(_main.lifts.most(), 0)
	GearKit.add(_main.upgrades, &"lift")
	await wait_process_frames(2)
	assert_eq(_main.lifts.all.size(), 1, "the builders start the lift")
	for builder: Builder in _main.builders:
		assert_between(builder.site_x, _main.lifts.left(0), _main.pit.shaft_right(), "at the shaft")
	var up: Callable = func() -> bool: return _main.lifts.reaches(1)
	assert_true(await wait_until(up, 5.0), "the lift never ran")
	assert_eq(_main.lifts.all[0].stops, 2, "a stop at the ground and at level 1")
	assert_almost_eq(_main.shaft.lift_bottom(_main.lifts.all[0]), _main.pit.level_y(1), 0.01)
	# A new level gets a new stop.
	_open(2)
	await wait_process_frames(2)
	assert_false(_main.lifts.reaches(2), "not at once")
	assert_true(_main.lifts.needs_builders(), "the builders put it up")
	var stop: Callable = func() -> bool: return _main.lifts.reaches(2)
	assert_true(await wait_until(stop, 5.0), "level 2 never got a stop")
	assert_almost_eq(_main.shaft.lift_bottom(_main.lifts.all[0]), _main.pit.level_y(2), 0.01)


func test_a_hauler_below_drops_its_load_on_the_lift_and_it_comes_home_from_the_top() -> void:
	await _lift_standing()
	_main.spread_left = 1e9
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var below: Hauler = _main.hauler
	below.goal = 1
	# A second hauler stays on the ground to take what the lift brings up home.
	assert_true(_main.buy(Upgrades.Item.HAULER))
	assert_eq(_main.haulers[1].goal, 0)
	for x: float in [560.0, 600.0, 640.0]:
		_lay(Vector2(x, _main.pit.level_y(1) + 10.0))
	var climbed_with_load: Array[bool] = [false]
	var dropped: Array[int] = [0]
	var watch: Callable = func() -> void:
		if below.is_climbing() and below.carried() > 0:
			climbed_with_load[0] = true
		dropped[0] = maxi(dropped[0], _main.lifts.waiting_at(1))
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 3
	assert_true(await wait_until(home, 60.0), "the load from level 1 never came home")
	get_tree().process_frame.disconnect(watch)
	assert_false(climbed_with_load[0], "it never climbed with its load")
	assert_gt(dropped[0], 0, "it left its load at the lift stop")
	assert_eq(below.goal, 1, "and stayed below")


func test_a_bear_rides_the_lift_down_to_its_level_and_works_there() -> void:
	await _lift_standing()
	_main.spread_left = 1e9
	var bear: BigGremlin = _main._add_big(_main.lifts.middle(0) - 200.0)
	await wait_process_frames(1)
	bear.goal = 1
	var rode: Array[bool] = [false]
	var watch: Callable = func() -> void:
		if bear.is_riding() and _main.lifts.lift_of(bear.get_instance_id()) != null:
			rode[0] = true
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var hit_below: Array[bool] = [false]
	bear.hit.connect(
		func(at: Vector2) -> void: hit_below[0] = hit_below[0] or at.y > Main.RULES.ground_y
	)
	var worked: Callable = func() -> bool: return hit_below[0]
	assert_true(await wait_until(worked, 40.0), "the bear never worked below the ground")
	get_tree().process_frame.disconnect(watch)
	assert_true(rode[0], "it rode the lift")
	assert_eq(bear.level, 1)
	assert_eq(bear.floor_y, bear.floor_of(1))


func test_bears_are_only_sent_where_a_lift_stops() -> void:
	_open(2)
	_main.spread_left = 1e9
	for i: int in 3:
		_main._add_big(Main.RULES.face_x - 100.0)
	for i: int in 10:
		_main.spread_crew()
	for bear: BigGremlin in _main.bigs:
		assert_eq(bear.goal, 0, "no lift: it stays on the ground")
	await _lift_standing()
	for i: int in 10:
		_main.spread_crew()
	var below: int = 0
	for bear: BigGremlin in _main.bigs:
		below += int(bear.goal > 0)
	assert_gt(below, 0, "with a lift they go where the work is, below too")


func test_the_platform_shows_what_it_carries_and_how_much_fits() -> void:
	await _lift_standing()
	var lift: Lift = _main.lifts.all[0]
	assert_eq(_main.shaft.lift_sign(lift), "0/%d" % Main.PIT.lift_load)
	GearKit.add(_main.upgrades, &"big_platform")
	var bigger: int = _main.lifts.load_limit()
	assert_gt(bigger, Main.PIT.lift_load)
	assert_eq(_main.shaft.lift_sign(lift), "0/%d" % bigger)
	var speed: float = _main.lifts.speed()
	GearKit.add(_main.upgrades, &"fast_lift")
	assert_gt(_main.lifts.speed(), speed, "a faster winch")
	GearKit.add(_main.upgrades, &"lift")
	var second: Callable = func() -> bool: return _main.lifts.all.size() == 2
	assert_true(await wait_until(second, 2.0))
	# Things wait at the stop; the top few are drawn and a sign counts the rest.
	_main.set_process(false)
	var things: Array = []
	for i: int in Shaft.PILE_SHOWN + 5:
		things.append(_lay(Vector2(560.0, _main.pit.level_y(1) + 10.0)))
		assert_true(_main.debris.pick(things[-1]))
	_main.lifts.drop(1, things)
	await wait_process_frames(2)
	for i: int in things.size():
		var drawn: bool = things[i].get_parent() == _main.shaft
		assert_eq(drawn, i < Shaft.PILE_SHOWN, "the shaft draws only the top")
	_main.set_process(true)


## The tree with levels 1 to `count` standing (as if dug long ago), the garage and ladders too.
func _open(count: int) -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "workshop": 1, "big_mallet": 1, "ladders": 1}, true)
	for i: int in count:
		levels["level_%d" % (i + 1)] = 1
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## Level 1 open and a lift running in the shaft.
func _lift_standing() -> void:
	if _main.pit.levels() < 2:
		_open(1)
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels["lift"] = 1
	GearKit.give(_main.upgrades, levels)
	var up: Callable = func() -> bool: return _main.lifts.reaches(_main.pit.levels() - 1)
	assert_true(await wait_until(up, 5.0), "the lift never ran")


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
