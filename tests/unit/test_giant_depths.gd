extends GutTest
## Spec 08 §5 (#150), choice 4A: 12 depths. The first 6 stay as they were, then 6 giant ones follow, each
## about 7 times as tall, and the last one's floor is the bottom of the pit. Ladders and lifts work over
## the uneven steps.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const PIT: PitRules = preload("res://data/pit_rules.tres")
const STEP: float = 0.05
const BEAR: int = 900

var _gear: Upgrades
var _pit: Pit
var _lifts: Lifts


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	_pit = Pit.new(PIT, MOUNTAIN, _gear)
	_lifts = Lifts.new(_pit)


func test_twelve_depths_the_first_six_as_before_and_the_last_one_at_the_bottom() -> void:
	assert_eq(_gear.machines.machine(&"shaft").steps.size(), 12)
	_open(12)
	assert_eq(_pit.levels(), 13, "the ground and 12 depths")
	for level: int in 7:
		assert_eq(_pit.level_row(level), -12 * level, "depth %d" % level)
	for level: int in range(7, 13):
		var taller: float = _pit.spacing(level) / _pit.spacing(1)
		assert_between(taller, 6.5, 7.5, "depth %d is about 7 times as tall" % level)
	assert_eq(_pit.level_row(12), -MOUNTAIN.pit_rows, "its floor is the pit's bottom")
	assert_true(_pit.depths.is_bottom(12))
	assert_false(_pit.depths.is_bottom(11))


func test_every_place_in_the_pit_belongs_to_the_right_depth() -> void:
	_open(12)
	for level: int in range(0, 13):
		var y: float = _pit.level_y(level)
		assert_almost_eq(_pit.depths.y_of(level), y, 0.01)
		assert_almost_eq(_pit.depths.levels_down(y), float(level), 0.0001)
		assert_eq(_pit.level_at(y + 20.0), level, "on the floor of %d" % level)
		assert_eq(_pit.level_under(y), level)
		if level == 0:
			continue
		assert_eq(_pit.level_under(y - MOUNTAIN.cell * 0.5), level, "its bottom row")
		var under_above: float = _pit.level_y(level - 1) + MOUNTAIN.cell * 0.5
		assert_eq(_pit.level_under(under_above), level, "its top row")
		var half: float = (_pit.level_y(level - 1) + y) / 2.0
		assert_almost_eq(_pit.depths.y_of(level - 0.5), half, 0.01)
		assert_almost_eq(_pit.depths.levels_down(half), level - 0.5, 0.0001)


func test_a_longer_ladder_holds_more_raccoons() -> void:
	_open(6)
	assert_eq(_pit.climbers_each(), PIT.ladder_climbers, "as before")
	_open(12)
	assert_gt(_pit.climbers_each(), PIT.ladder_climbers * 7)
	_pit.tick(STEP)
	for who: int in _pit.climbers_each():
		assert_false(is_nan(_pit.enter(who)), "room for number %d" % who)
	assert_true(is_nan(_pit.enter(1000)), "then it is full")


func test_the_lift_goes_at_its_speed_through_small_and_giant_depths() -> void:
	_lift_to(8)
	var lift: Lift = _lifts.all[0]
	_lifts.drop(8, [1])
	_lifts.tick(STEP)
	assert_eq(lift.target, 8)
	var before: float = _lifts.floor_y(lift)
	var way: float = 0.0
	while lift.at < 8.0 and way < 100_000.0:
		_lifts.tick(STEP)
		var moved: float = _lifts.floor_y(lift) - before
		if lift.at < 8.0:
			assert_almost_eq(moved, _lifts.speed() * STEP, 0.1, "at %.2f" % lift.at)
		way += moved
		before += moved
	assert_almost_eq(_lifts.floor_y(lift), _pit.level_y(8), 0.01)
	assert_eq(lift.load, [1])
	for i: int in 2000:
		_lifts.tick(STEP)
	assert_eq(_lifts.take_unloaded(), [[1, 0]], "and up it comes")


func test_raccoons_share_a_platform_and_a_bear_fills_it() -> void:
	_lift_to(7)
	var lift: Lift = _lifts.all[0]
	var many: int = PIT.raccoons_a_rider + 3
	for who: int in many:
		_lifts.call_lift(who, 0, 7, true)
	_lifts.call_lift(BEAR, 0, 7)
	_lifts.tick(STEP)
	assert_eq(lift.riders.size(), PIT.raccoons_a_rider, "a platform full of raccoons")
	assert_null(_lifts.lift_of(BEAR), "no room for the bear")
	var ridden: Dictionary[int, bool] = {}
	for i: int in 8000:
		_lifts.tick(STEP)
		for who: int in range(many) + [BEAR]:
			if _lifts.got_off(who) == 7:
				ridden[who] = true
		if lift.riders.has(BEAR):
			assert_eq(lift.riders.size(), 1, "the bear rides alone")
	assert_eq(ridden.size(), many + 1, "all of them got down")


func test_who_does_not_want_to_ride_any_more_is_not_taken_along() -> void:
	_lift_to(7)
	_lifts.call_lift(5, 7, 0, true)
	_lifts.cancel(5)
	for i: int in 400:
		_lifts.tick(STEP)
	assert_false(_lifts.took(5))
	assert_eq(_lifts.all[0].at, 0.0, "the lift never left")


func test_nobody_is_sent_on_a_long_way_for_a_small_lack() -> void:
	var now: PackedInt32Array = [12, 10]
	var wanted: PackedInt32Array = [11, 11]
	assert_eq(Pit.moves(now, wanted, 5).size(), 1)
	assert_eq(Pit.moves(now, wanted, 5, PIT.spread_slack).size(), 0, "one of 11 is missing")
	now = [18, 4]
	assert_gt(Pit.moves(now, wanted, 9, PIT.spread_slack).size(), 3, "most of them are missing")
	now = [1, 0]
	wanted = [0, 1]
	assert_eq(Pit.moves(now, wanted, 2, PIT.spread_slack).size(), 1, "the only one is missing")
	assert_eq(_pit.depths.slack(7), 0.0, "the near depths always get their share")
	assert_eq(_pit.depths.slack(8), PIT.spread_slack, "not so with a giant one open")


## The balance model digs the whole mountain with them: the crew never runs out of things to dig before
## the next depth can be bought.
func test_the_depths_come_before_the_open_ones_are_dug_out() -> void:
	var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(SHOP, TREE))
	var bought: Array[Dictionary] = model.play(6.0 * 3600.0, 0.5, true)
	var last: float = 0.0
	for each: Dictionary in bought:
		if each["name"] == "depth_12":
			last = each["at"]
	assert_gt(last, 0.0, "the last depth is bought")
	assert_eq(model.reachable(), model.total(), "then all of it can be reached")
	assert_gt(model.reach_end_at, last, "there was always something left to dig")
	assert_almost_eq(model.reach_end_at, model.empty_at, 60.0, "and the mountain is empty")


func _open(depths: int) -> void:
	var names: Array[String] = []
	for level: int in range(1, depths + 1):
		names.append("depth_%d" % level)
	_gear.machines.load_save({"bought": names})


func _lift_to(depths: int) -> void:
	_open(depths)
	var saved: Dictionary = _gear.machines.to_save()
	saved["bought"].append("lift_1")
	_gear.machines.load_save(saved)
	while not _lifts.reaches(depths):
		_lifts.tick(1.0)
