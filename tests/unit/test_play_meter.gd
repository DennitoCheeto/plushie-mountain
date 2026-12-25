extends GutTest
## Spec 08c §10 (#211): what the bot measures in the running game.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const PIT_RULES: PitRules = preload("res://data/pit_rules.tres")
const PRESS_X: float = -1000.0

var _gear: Upgrades
var _belts: Belts
var _meter: PlayMeter


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	var pit: Pit = Pit.new(PIT_RULES, MOUNTAIN, _gear)
	var lifts: Lifts = Lifts.new(pit)
	_belts = Belts.new(pit, lifts, MountainGrid.new(MOUNTAIN), PRESS_X)
	_meter = PlayMeter.new(_belts, lifts)
	GearKit.give(_gear, {"level_1": 1, "lift": 1, "belt": 1})
	while not _belts.home_running():
		_belts.tick(0.5)


func test_how_full_the_home_belts_are() -> void:
	_meter.tick(1.0, [])
	assert_almost_eq(_meter.belt_fill(), 0.0, 0.001, "an empty belt")
	_belts.drop_home(range(100_000))
	for i: int in 2000:
		_belts.tick(0.05)
	var before: float = _meter.belt_fill()
	_meter.tick(3.0, [])
	assert_gt(_meter.belt_fill(), before + 0.6, "packed for three of four seconds")


func test_junk_waiting_long_at_a_machine_is_noted() -> void:
	var much: int = ceili(_belts.home_per_second() * PlayMeter.HELD_AFTER) + 1
	_belts.drop_home(range(much))
	_meter.tick(4.0, [])
	assert_almost_eq(_meter.longest_held, 4.0, 0.001)
	_belts.home_pile.clear()
	_meter.tick(1.0, [])
	_belts.drop_home(range(much))
	_meter.tick(3.0, [])
	assert_almost_eq(_meter.longest_held, 4.0, 0.001, "a break starts it again")


func test_without_a_motor_the_belts_are_not_judged() -> void:
	var gear: Upgrades = Upgrades.new(SHOP, TREE)
	var pit: Pit = Pit.new(PIT_RULES, MOUNTAIN, gear)
	var lifts: Lifts = Lifts.new(pit)
	var meter: PlayMeter = PlayMeter.new(Belts.new(pit, lifts, null, PRESS_X), lifts)
	meter.tick(1.0, [])
	assert_eq(meter.belt_fill(), -1.0)
