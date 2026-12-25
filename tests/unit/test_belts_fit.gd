extends GutTest
## Spec 08c §5 (#213): a belt fits the crew. It runs as fast and as wide as what comes to it needs, so
## that it looks full, and a heap at its start makes it run flat out until the heap is gone.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05
const PRESS_X: float = -1000.0
## Spec 08c §10: the home belts are at least this full on average.
const FULL_ENOUGH: float = 0.7

var _belts: Belts
var _gear: Upgrades
var _rules: PitRules = preload("res://data/pit_rules.tres")


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	var pit: Pit = Pit.new(_rules, MOUNTAIN, _gear)
	_belts = Belts.new(pit, Lifts.new(pit), MountainGrid.new(MOUNTAIN), PRESS_X)
	GearKit.give(_gear, {"level_1": 1, "lift": 1, "belt": 1, "wide_belts": 1})
	while not _belts.home_running():
		_belts.tick(STEP)


func test_it_runs_as_fast_as_what_comes_needs_and_looks_full() -> void:
	var belt: Belt = _belts.home_belt(0)
	var meter: PlayMeter = PlayMeter.new(_belts, _belts.lifts)
	_feed(8.0, 90.0, null)
	assert_lt(belt.speed, _belts.speed() * 0.6, "little comes: it runs slowly")
	assert_eq(belt.wide, 1, "and narrow")
	_feed(8.0, 90.0, meter)
	assert_gt(meter.belt_fill(), FULL_ENOUGH, "full, not a thing here and there")
	_feed(30.0, 90.0, null)
	assert_gte(belt.wide, 2, "more comes: it gets wider")
	assert_lt(_belts.home_pile.size(), 30.0 * 6.0, "and it keeps up")
	meter = PlayMeter.new(_belts, _belts.lifts)
	_feed(30.0, 60.0, meter)
	assert_gt(meter.belt_fill(), FULL_ENOUGH, "still full")


func test_a_heap_makes_it_run_flat_out_until_it_is_gone() -> void:
	var belt: Belt = _belts.home_belt(0)
	_belts.drop_home(range(2000))
	_belts.tick(STEP)
	assert_almost_eq(belt.speed, _belts.speed(), 0.001)
	assert_eq(belt.wide, _belts.lanes())


func test_one_delivery_does_not_make_it_grow() -> void:
	_belts.drop_home(range(200))
	for i: int in roundi(60.0 / STEP):
		_belts.tick(STEP)
	assert_eq(_belts.pit.growth.of(Growth.LANE), 0)
	assert_false(_belts.pit.growth.is_growing())


## `rate` things a second come to the home belts for `seconds`.
func _feed(rate: float, seconds: float, meter: PlayMeter) -> void:
	var due: float = 0.0
	for i: int in roundi(seconds / STEP):
		due += rate * STEP
		if due >= 1.0:
			_belts.drop_home(range(floori(due)))
			due -= floorf(due)
		_belts.tick(STEP)
		_belts.take_arrived()
		if meter != null:
			meter.tick(STEP, [])
