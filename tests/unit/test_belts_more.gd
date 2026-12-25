extends GutTest
## Spec 07 §6 (#118): belts earlier, wider and more, and the junk pipe. A slow hand-cranked belt home
## in era 1, the full belt (with a motor) in era 2, a second and a third belt home, wider belts with
## two lanes, and in era 3 the junk pipe: a tube from the deepest lift stop up the side of the shaft
## to the home belts' pile that sucks up what waits at every lift stop on its way, past the lifts.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05
## The press, a short way from the shaft so that a belt is laid quickly.
const PRESS_X: float = -1000.0
## Everything a junk pipe needs, standing: two levels, a lift, a belt home, belts along the levels.
const PIPE_TREE: Dictionary = {
	"level_1": 1, "level_2": 1, "lift": 1, "belt": 1, "level_belts": 1, "junk_pipe": 1
}

var _gear: Upgrades
var _pit: Pit
var _lifts: Lifts
var _grid: MountainGrid
var _belts: Belts
var _rules: PitRules = preload("res://data/pit_rules.tres")


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	_pit = Pit.new(_rules, MOUNTAIN, _gear)
	_lifts = Lifts.new(_pit)
	_grid = MountainGrid.new(MOUNTAIN)
	_belts = Belts.new(_pit, _lifts, _grid, PRESS_X)
	# These tests measure how a belt carries: flat out, not fitted to the crew (test_belts_fit).
	_pit.rules = _rules.duplicate()
	_pit.rules.belt_fits = false
	# These tests measure what was bought: here the machines never grow by themselves (test_growth).
	_pit.growth.rules = _rules.duplicate()
	_pit.growth.rules.grow_seconds = 1e9


func test_the_hand_cranked_belt_comes_in_era_one_slow_and_a_motor_makes_it_fast() -> void:
	assert_eq(_gear.machines.step_named(&"crank").era, 1, "the crank belt: era 1")
	assert_eq(_gear.machines.step_named(&"motor").era, 2, "the motor: era 2")
	_set_tree({"level_1": 1, "ladders": 1, "crank_belt": 1})
	assert_eq(_gear.tree.era(), 1)
	assert_eq(_belts.most(), 1, "one belt home")
	assert_false(_belts.has_motor, "turned by hand")
	var full: float = _rules.belt_speed
	assert_almost_eq(_belts.speed(), full * _rules.belt_crank_factor, 0.001, "slow")
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	assert_true(_belts.home_running(), "the builders laid it without a lift")
	_belts.drop_home([1, 2])
	var arrived: Array = []
	for i: int in roundi(60.0 / STEP):
		_belts.tick(STEP)
		arrived.append_array(_belts.take_arrived())
	assert_eq(arrived, [1, 2], "it carries to the press")
	_set_tree({"level_1": 1, "ladders": 1, "crank_belt": 1, "lift": 1, "belt": 1})
	assert_true(_belts.has_motor)
	assert_almost_eq(_belts.speed(), full, 0.001, "full speed with the motor")
	assert_eq(_belts.most(), 1, "still the one belt")
	assert_eq(_belts.all.size(), 1)


func test_the_conveyor_belt_lays_a_second_and_a_third_belt_home() -> void:
	_set_tree({"level_1": 1, "lift": 1, "belt": 3})
	assert_eq(_belts.most(), 3)
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	for spot: int in 3:
		assert_not_null(_belts.home_belt(spot), "belt %d" % spot)
		assert_true(_belts.home_belt(spot).is_running())
	assert_almost_eq(_belts.home_per_second(), 3.0 * _belts.per_second(), 0.001)


func test_wider_belts_carry_two_lanes_twice_as_much() -> void:
	_set_tree({"level_1": 1, "lift": 1, "belt": 1})
	var narrow: float = _belts.per_second()
	_set_tree({"level_1": 1, "lift": 1, "belt": 1, "wide_belts": 1})
	assert_eq(_belts.lanes(), 2)
	assert_almost_eq(_belts.per_second(), 2.0 * narrow, 0.001, "twice as many a second")
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	var arrived: int = 0
	var seconds: float = 30.0
	_belts.drop_home(range(2000))
	for i: int in roundi(seconds / STEP):
		_belts.tick(STEP)
		arrived += _belts.take_arrived().size()
	var belt: Belt = _belts.home_belt(0)
	var trip: float = (_belts.home_x() - PRESS_X) / _belts.speed()
	var one_lane: float = (seconds - trip) * _belts.speed() / _rules.belt_gap
	assert_between(float(arrived), one_lane * 1.8, one_lane * 2.0 + 2.0, "two lanes' worth")
	var lanes_used: Dictionary[int, bool] = {}
	var last: Dictionary[int, float] = {}
	var lanes: PackedByteArray = belt.lanes_used()
	var spots: PackedFloat32Array = belt.spots()
	for i: int in belt.count():
		lanes_used[lanes[i]] = true
		if last.has(lanes[i]):
			assert_gte(spots[i] - last[lanes[i]], _rules.belt_gap - 0.001, "a gap per lane")
		last[lanes[i]] = spots[i]
	assert_eq(lanes_used.size(), 2, "both lanes carry")


func test_two_lanes_take_two_things_at_once_and_close_up_each_on_its_own() -> void:
	var belt: Belt = Belt.new()
	belt.build = Pit.Build.UP
	belt.right = 300.0
	var pile: Array = [1, 2, 3, 4, 5]
	belt.advance(0.0, 30.0, false, pile, 2)
	assert_eq(belt.things(), [1, 2], "one into each lane")
	assert_eq(belt.lanes_used(), PackedByteArray([0, 1]))
	for i: int in 400:
		belt.advance(2.0, 30.0, false, pile, 2)
	assert_eq(belt.spots(), PackedFloat32Array([0.0, 30.0, 60.0, 0.0, 30.0]), "closed up per lane")
	assert_eq(belt.advance(2.0, 30.0, true, pile, 2), [1, 2], "both fronts come off")


func test_the_junk_pipe_sucks_from_every_lift_stop_up_to_the_home_pile() -> void:
	_set_tree(PIPE_TREE)
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + _rules.lift_build_seconds)
	_run(2.0 * _rules.stop_build_seconds)
	assert_true(_lifts.reaches(2), "the lift stops at level 2")
	assert_eq(_belts.pipe_level(), 2, "the pipe starts at the deepest stop")
	assert_gt(
		BeltLane.length_of(_belts.pipe_path(2)),
		BeltLane.length_of(_belts.pipe_path(1)),
		"level 1 feeds in higher up"
	)
	var path: PackedVector2Array = _belts.pipe_path()
	assert_eq(path[0], Vector2(_lifts.drop_x(), _pit.level_y(2) - MOUNTAIN.cell), "at the stop")
	assert_lt(path[path.size() - 2].y, _pit.level_y(0), "over the lift frames")
	assert_gt(path[path.size() - 1].x, _belts.home_x(), "its mouth over the home pile")
	# The lift stands still: whatever goes up, goes up the pipe.
	_lifts.drop(1, range(100, 110))
	_lifts.drop(2, range(200, 210))
	var seconds: float = 0.0
	var came: Array = []
	while _belts.pumped < 20 and seconds < 30.0:
		_belts.tick(STEP)
		seconds += STEP
		for thing: Variant in _belts.home_pile:
			if not came.has(thing):
				came.append(thing)
	assert_eq(_belts.pumped, 20, "everything came up the pipe")
	assert_eq(_lifts.waiting_at(1) + _lifts.waiting_at(2), 0, "both stops are empty")
	assert_has(came, 100, "from level 1")
	assert_has(came, 200, "from level 2")
	assert_gte(seconds, 20.0 / _belts.pipe_rate() - STEP, "never more than its rate")


func test_the_junk_pipe_only_sucks_while_a_home_belt_runs() -> void:
	var no_belt_home: Dictionary = PIPE_TREE.duplicate()
	no_belt_home.erase("belt")
	_set_tree(no_belt_home)
	_run(_rules.lift_build_seconds + 2.0 * _rules.stop_build_seconds)
	assert_false(_belts.home_running())
	assert_eq(_belts.pipe_level(), 2)
	_lifts.drop(2, range(10))
	for i: int in 40:
		_belts.tick(STEP)
	assert_eq(_lifts.waiting_at(2), 10, "nothing went up")
	assert_eq(_belts.piped.size(), 0)


func test_no_pipe_until_the_tree_has_it() -> void:
	_set_tree({"level_1": 1, "level_2": 1, "lift": 1, "belt": 1})
	_run(_rules.lift_build_seconds + 2.0 * _rules.stop_build_seconds)
	assert_eq(_belts.pipe_level(), -1)
	assert_true(_belts.pipe_path().is_empty())


func test_the_pipe_and_both_lanes_are_saved() -> void:
	_set_tree(
		{
			"level_1": 1,
			"level_2": 1,
			"lift": 1,
			"belt": 1,
			"wide_belts": 1,
			"level_belts": 1,
			"junk_pipe": 1
		}
	)
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + _rules.lift_build_seconds)
	_run(2.0 * _rules.stop_build_seconds)
	_belts.drop_home(range(60))
	_lifts.drop(1, range(100, 105))
	_lifts.drop(2, range(200, 205))
	for i: int in 8:
		_belts.tick(STEP)
	assert_gt(_belts.piped.size(), 0, "something is in the pipe")
	assert_has(Array(_belts.home_belt(0).lanes_used()), 1, "something in the second lane")
	var to_id: Callable = func(thing: Variant) -> int: return thing
	var saved: Dictionary = _belts.to_save(to_id)
	var loaded: Belts = Belts.new(_pit, _lifts, _grid, PRESS_X)
	loaded.load_save(saved, func(id: int) -> Variant: return id)
	assert_eq(loaded.piped, _belts.piped, "what is in the pipe")
	assert_eq(loaded.piped_at, _belts.piped_at, "and how far up")
	assert_eq(loaded.piped_from, _belts.piped_from, "and where it came in")
	assert_eq(loaded.home_belt(0).lanes_used(), _belts.home_belt(0).lanes_used(), "the lanes")
	assert_eq(loaded.to_save(to_id), saved)
	# A save from before #118: belts without lanes, no pipe.
	var old: Dictionary = saved.duplicate(true)
	old.erase("pipe")
	old.erase("pipe_at")
	old.erase("pipe_from")
	for entry: Array in old["belts"]:
		entry.resize(10)
	var again: Belts = Belts.new(_pit, _lifts, _grid, PRESS_X)
	again.load_save(old, func(id: int) -> Variant: return id)
	assert_eq(again.all.size(), _belts.all.size(), "the belts load")
	assert_eq(again.home_belt(0).things(), _belts.home_belt(0).things(), "with what lies on them")
	assert_eq(Array(again.home_belt(0).lanes_used()).filter(_is_one), [], "all in the first lane")
	assert_eq(again.piped.size(), 0, "no pipe")


func _is(node: SkillNode, id: StringName) -> bool:
	return node.id == id


func _is_one(value: int) -> bool:
	return value == 1


func _set_tree(levels: Dictionary) -> void:
	GearKit.give(_gear, levels)


func _run(seconds: float) -> void:
	for i: int in ceili(seconds / STEP - 0.001):
		_lifts.tick(STEP)
		_belts.tick(STEP)


func test_a_save_from_before_the_crank_belt_counts_it_as_bought() -> void:
	_set_tree({"level_1": 1, "lift": 1, "belt": 2})
	assert_true(_gear.machines.owns(&"crank"), "the belt home stood: so did its crank")
	assert_eq(GearKit.level(_gear, &"belt"), 2)
	_set_tree({"level_1": 1, "lift": 1})
	assert_false(_gear.machines.owns(&"crank"), "no belt, no crank")


## What the pipe sucks in at the bottom of a deep pit comes out in order, after the time the way takes
## (spec 08 §5: thousands are on their way at once, moved as one stream per stop).
func test_things_go_up_the_pipe_in_order_and_in_time() -> void:
	for i: int in 3:
		_belts.suck_in(i, 1, 90.0 - 30.0 * i)
	_belts.suck_in(9, 2, 0.0)
	assert_eq(_belts.piped.size(), 4)
	var way: float = BeltLane.length_of(_belts.pipe_path(1))
	if way <= 0.0:
		fail_test("no pipe path")
		return
	var seconds: float = (way - 75.0) / _rules.pipe_speed
	_belts.tick(seconds)
	assert_eq(_belts.home_pile, [0], "only the first is up")
	_belts.tick(60.0 / _rules.pipe_speed)
	assert_eq(_belts.home_pile, [0, 1, 2], "then the two behind it")
	assert_eq(_belts.piped, [9], "the one from further down is still on its way")
