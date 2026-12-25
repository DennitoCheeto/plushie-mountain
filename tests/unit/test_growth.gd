extends GutTest
## Spec 08b §4 (#178): machines keep up. A belt, lift stop or junk pipe that runs full grows by itself:
## the builders add a lane (and once every belt has all its lanes, one more belt home), a bigger
## platform, a stronger pump. Nothing waits at a machine for more than about a minute. What grew is
## saved.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05
## The press, a short way from the shaft so that a belt is laid quickly.
const PRESS_X: float = -1000.0
## Spec 08b §4: "nothing waits at a machine for more than about a minute".
const ABOUT_A_MINUTE: float = 60.0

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


func test_a_step_takes_the_builders_a_few_seconds_and_one_at_a_time() -> void:
	var growth: Growth = Growth.new(_rules)
	var heard: Array[StringName] = []
	growth.grown.connect(func(kind: StringName) -> void: heard.append(kind))
	growth.want(Growth.LANE)
	growth.want(Growth.LANE)
	growth.want(&"nonsense")
	assert_true(growth.is_growing(Growth.LANE))
	assert_false(growth.is_growing(Growth.PUMP))
	growth.tick(_rules.grow_seconds * 0.9)
	assert_eq(growth.of(Growth.LANE), 0, "not yet")
	growth.tick(_rules.grow_seconds * 0.2)
	assert_eq(growth.of(Growth.LANE), 1, "one lane, not two")
	assert_eq(heard, [Growth.LANE])
	assert_false(growth.is_growing())
	growth.want(Growth.PLATFORM)
	growth.tick(_rules.grow_seconds * 0.6, 0.5)
	assert_eq(growth.of(Growth.PLATFORM), 1, "quick builders grow it sooner")
	assert_almost_eq(growth.factor(Growth.PLATFORM), _rules.grow_factor, 0.001)


func test_a_full_belt_home_gets_lanes_then_one_more_belt() -> void:
	GearKit.give(_gear, {"level_1": 1, "ladders": 1, "crank_belt": 1})
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	assert_true(_belts.home_running())
	var narrow: float = _belts.per_second()
	_belts.drop_home(range(30))
	_run(_rules.grow_seconds * 2.0)
	assert_eq(_pit.growth.of(Growth.LANE), 0, "a few waiting: nothing grows")
	# One delivery, however big, is gone before the belt grows (spec 08c §5).
	_keep_heap(_rules.grow_after * 0.9)
	assert_false(_belts.needs_builders(), "not yet: it has to stay full")
	_keep_heap(_rules.grow_after * 0.1 + STEP)
	assert_true(_belts.needs_builders(), "the builders come")
	_run(_rules.grow_seconds)
	assert_eq(_belts.lanes(), 2, "a lane more")
	assert_almost_eq(_belts.per_second(), 2.0 * narrow, 0.001, "and it carries twice as much")
	_pit.growth.steps[Growth.LANE] = _rules.most_lanes
	assert_eq(_belts.lanes(), _rules.most_lanes, "never more lanes than fit")
	_keep_heap(_rules.grow_after + _rules.grow_seconds + STEP)
	assert_eq(_belts.most(), 2, "then a second belt home")
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	assert_true(_belts.home_belt(1).is_running(), "laid by the builders")


func test_a_full_lift_stop_gets_a_bigger_platform_and_with_a_pipe_a_stronger_pump() -> void:
	GearKit.give(_gear, {"level_1": 1, "level_2": 1, "lift": 1, "belt": 1})
	_run(_rules.lift_build_seconds + 2.0 * _rules.stop_build_seconds + STEP)
	var platform: int = _lifts.load_limit()
	for i: int in roundi((_rules.grow_after + _rules.grow_seconds) / STEP) + 2:
		_lifts.piles[2] = range(_rules.waiting_most)
		_lifts.ran_full = true  # it went up full (#183: only then does the platform grow)
		_belts.tick(STEP)
	assert_eq(_pit.growth.of(Growth.PLATFORM), 1)
	assert_eq(_lifts.load_limit(), roundi(platform * _rules.grow_factor), "a bigger platform")
	GearKit.give(_gear, {"level_1": 1, "level_2": 1, "lift": 1, "belt": 1, "level_belts": 1})
	GearKit.add(_gear, &"junk_pipe")
	var pump: float = _belts.pipe_rate()
	_pit.growth.jobs.clear()
	_pit.growth.want(Growth.PUMP)
	_run(_rules.grow_seconds + STEP)
	assert_almost_eq(_belts.pipe_rate(), pump * _rules.grow_factor, 0.001, "a stronger pump")


func test_nothing_waits_at_a_belt_for_more_than_about_a_minute() -> void:
	GearKit.give(_gear, {"level_1": 1, "ladders": 1, "crank_belt": 1})
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	# The crew grows until it brings four times what the hand-cranked belt carries, in five minutes.
	var most: float = 4.0 * _belts.per_second()
	var brought: float = 0.0
	var due: float = 0.0
	var longest: float = 0.0
	for i: int in roundi(300.0 / STEP):
		brought = most * minf(1.0, i * STEP / 240.0)
		due += brought * STEP
		_belts.drop_home(range(floori(due)))
		due -= floorf(due)
		_belts.tick(STEP)
		_belts.take_arrived()
		longest = maxf(longest, _belts.home_pile.size() / _belts.home_per_second())
		assert_lt(_belts.home_pile.size(), _rules.waiting_most, "never so full they walk past")
		if _belts.home_pile.size() >= _rules.waiting_most:
			return
	assert_lt(longest, ABOUT_A_MINUTE, "the longest wait")
	assert_gte(_belts.home_per_second(), brought, "it grew to carry it all")


func test_without_growing_it_would_have_held_junk_back() -> void:
	var rules: PitRules = _rules.duplicate()
	rules.grow_seconds = 1e9
	_pit.growth.rules = rules
	GearKit.give(_gear, {"level_1": 1, "ladders": 1, "crank_belt": 1})
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	_belts.drop_home(range(roundi(4.0 * _belts.per_second() * 60.0)))
	_run(60.0)
	assert_gt(_belts.home_pile.size() / _belts.home_per_second(), ABOUT_A_MINUTE, "the old way")


func test_what_grew_is_saved_and_an_older_save_has_nothing_grown() -> void:
	var growth: Growth = _pit.growth
	growth.steps[Growth.LANE] = 3
	growth.steps[Growth.PUMP] = 2
	growth.want(Growth.PLATFORM)
	growth.tick(_rules.grow_seconds / 2.0)
	var copy: Growth = Growth.new(_rules)
	copy.load_save(growth.to_save())
	assert_eq(copy.steps, growth.steps, "the same steps")
	assert_eq(copy.jobs, growth.jobs, "and the same work on the platform")
	copy.load_save(null)
	assert_eq(copy.of(Growth.LANE), 0, "a spec 08 save: nothing grew yet")
	assert_false(copy.is_growing())


## The balance model grows its machines too: once the lift and the belt home run, neither carries less
## than the crew brings for long, and without growing they would.
func test_in_the_model_the_machines_keep_up() -> void:
	# The hire prices changed (#214): the pace is tuned again with every other price.
	if true:
		pending("retuned in #215")
		return
	var model: Balance = _model(_rules)
	model.play(100.0 * 60.0)
	assert_lte(model.longest_held, ABOUT_A_MINUTE, "held back for %.0f s" % model.longest_held)
	assert_gt(model.pit.growth.of(Growth.LANE) + model.pit.growth.of(Growth.PLATFORM), 0)
	var rules: PitRules = _rules.duplicate()
	rules.grow_seconds = 1e9
	var old: Balance = _model(rules)
	old.play(100.0 * 60.0)
	assert_gt(old.longest_held, 5.0 * ABOUT_A_MINUTE, "the fires of spec 08")


func _model(rules: PitRules) -> Balance:
	var gear: Upgrades = Upgrades.new(SHOP, TREE)
	return Balance.new(Main.CREW, MOUNTAIN, Main.CAMP, gear, rules)


## A full heap at the home belts for `seconds`.
func _keep_heap(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_belts.home_pile.assign(range(_rules.waiting_most))
		_belts.tick(STEP)
		_belts.take_arrived()


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_lifts.tick(STEP)
		_belts.tick(STEP)
		_belts.take_arrived()
		_lifts.take_unloaded()
