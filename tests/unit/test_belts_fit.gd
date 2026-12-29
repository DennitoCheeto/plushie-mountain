extends GutTest
## Spec 08d choice 1A (#241): a belt always runs at the speed its level gives, and only a change of it
## is eased in. It takes things on as many lanes as what comes to it needs (spec 08c §5).

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05
const PRESS_X: float = -1000.0
## The home belts are at least this full when plenty comes.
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


func test_it_runs_at_its_speed_however_little_comes() -> void:
	var belt: Belt = _belts.home_belt(0)
	_feed(2.0, 60.0, null)
	assert_almost_eq(belt.speed, _belts.speed(), 0.001, "as fast as its level, not slower")
	assert_eq(belt.wide, 1, "narrow")
	_feed(90.0, 60.0, null)
	assert_almost_eq(belt.speed, _belts.speed(), 0.001, "and never faster")
	assert_gte(belt.wide, 2, "more comes: it gets wider")
	var meter: PlayMeter = PlayMeter.new(_belts, _belts.lifts)
	_feed(90.0, 30.0, meter)
	assert_gt(meter.belt_fill(), FULL_ENOUGH, "full")


func test_a_new_belt_level_speeds_it_up_gently() -> void:
	var belt: Belt = _belts.home_belt(0)
	var before: float = _belts.speed()
	_belts.tick(STEP)
	var saved: Dictionary = _gear.machines.to_save()
	saved["bought"].append("rollers_1")
	_gear.machines.load_save(saved)
	var after: float = _belts.speed()
	assert_gt(after, before * 1.2, "a level is something you see")
	var most_step: float = 0.0
	var last: float = belt.speed
	for i: int in roundi(10.0 / STEP):
		_belts.tick(STEP)
		most_step = maxf(most_step, belt.speed - last)
		assert_lte(belt.speed, after + 0.001)
		last = belt.speed
	assert_almost_eq(belt.speed, after, 0.001, "it gets there")
	assert_lte(most_step, _rules.belt_ease * STEP + 0.001, "never with a jump")


func test_a_heap_takes_all_lanes_but_no_more_speed() -> void:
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
