extends GutTest
## Spec 08b §4, §7 (#183): belts get loaded, the start, the road. A load set down beside a depth belt goes
## onto its band right there (A6); where a depth belt reaches its face, part of what is knocked loose falls
## straight onto it (A4); a full lift goes up before it fetches riders (A6); the first hires are cheaper
## (A7); the paved road makes raccoons faster on it (A9). And the balance model knows all of it.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05
const PRESS_X: float = -1000.0
const GAP: float = 18.0
## The hire prices before #183, for comparison.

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


func test_a_thing_is_set_down_between_others_only_where_there_is_a_gap() -> void:
	var lane: BeltLane = BeltLane.new()
	lane.put(&"a", 100.0)
	lane.put(&"b", 200.0)
	assert_true(lane.has_room(150.0, GAP), "in the middle of a wide gap")
	assert_false(lane.has_room(110.0, GAP), "too close behind the first")
	assert_false(lane.has_room(190.0, GAP), "too close before the second")
	assert_false(lane.has_room(-5.0, GAP), "never past the left end")
	lane.set_down(&"c", 150.0)
	assert_eq(lane.things(), [&"a", &"c", &"b"], "in order along the belt")
	assert_eq(lane.spots(), PackedFloat32Array([100.0, 150.0, 200.0]))
	var off: Array = []
	lane.move(160.0, GAP, true, off)
	assert_eq(off, [&"a", &"c"], "it rides along with the others")


func test_nothing_is_set_down_among_things_closed_up_before_a_full_outlet() -> void:
	var lane: BeltLane = BeltLane.new()
	for i: int in 3:
		lane.put(i, 10.0 + i * 100.0)
	var off: Array = []
	for i: int in 40:
		lane.move(20.0, GAP, false, off)
	assert_eq(off, [], "the outlet takes nothing")
	assert_false(lane.has_room(GAP * 0.5, GAP), "the closed-up ones lie there")
	assert_true(lane.has_room(GAP * 3.0 + 1.0, GAP), "behind them there is room")


func test_a_load_set_down_beside_a_depth_belt_lies_on_its_band_near_there() -> void:
	var belt: Belt = _depth_belt()
	var x: float = belt.left + belt.length() * 0.5
	assert_eq(_belts.loader.beside(1, x), belt, "beside the belt")
	assert_null(_belts.loader.beside(1, belt.right + 10.0), "past its start")
	assert_eq(
		_belts.loader.beside(1, belt.right + 10.0, _rules.belt_face_gap), belt, "near its start"
	)
	_belts.loader.set_down(belt, range(5), x)
	assert_eq(belt.count(), 5, "all of it on the band")
	assert_eq(belt.pile.size(), 0, "none on the heap at its start")
	for at: float in belt.spots():
		assert_almost_eq(
			belt.left + at, x, BeltLoader.SET_DOWN_REACH + 0.01, "near where it was set down"
		)
	_belts.loader.set_down(belt, range(5, 205), x)
	assert_eq(belt.count() + belt.pile.size(), 205, "what has no room there goes to its start")
	assert_gt(belt.pile.size(), 0)


func test_where_a_depth_belt_reaches_its_face_a_share_of_what_comes_loose_falls_onto_it() -> void:
	var belt: Belt = _depth_belt()
	assert_true(_belts.loader.reaches_face(1))
	var x: float = belt.right - 40.0
	var caught: int = 0
	for i: int in 100:
		caught += int(_belts.loader.catch(1, x, i))
	assert_eq(caught, roundi(100 * _rules.belt_catch), "the share that falls on the band")
	assert_eq(belt.count() + belt.pile.size(), caught, "they are on the belt")
	assert_eq(_belts.loader.caught, caught)
	assert_false(_belts.loader.catch(2, x, -1), "no belt on that level")
	assert_false(_belts.loader.catch(1, belt.left - 50.0, -1), "not over its band")


func test_nothing_falls_onto_a_depth_belt_that_does_not_reach_its_face() -> void:
	var belt: Belt = _depth_belt()
	_dig(1, 12 + roundi((_rules.belt_extend_at + 400.0) / MOUNTAIN.cell))
	assert_false(_belts.loader.reaches_face(1), "the face moved on")
	var caught: int = 0
	for i: int in 20:
		caught += int(_belts.loader.catch(1, belt.right - 10.0, i))
	assert_eq(caught, 0)


## A6, found in the running game: the stops stayed full because a lift loads at one stop a trip, so the
## platform grew and grew (it was never full) until its load overflowed, and the lift took nothing more:
## every depth belt behind it stood still. Now a lift picks up at the stops on its way up.
func test_a_lift_picks_up_at_the_stops_on_its_way_up() -> void:
	GearKit.give(_gear, {"level_1": 1, "level_2": 1, "level_3": 1, "lift": 1})
	_run_lifts(_rules.lift_build_seconds + STEP)
	var each: int = floori(_lifts.load_limit() / 4.0)
	for level: int in [1, 2, 3]:
		_lifts.drop(level, range(each))
	var tipped: int = 0
	var trips: int = 0
	for i: int in roundi(60.0 / STEP):
		_lifts.tick(STEP)
		var out: int = _lifts.take_unloaded().size()
		tipped += out
		trips += int(out > 0)
		if tipped >= 3 * each:
			break
	assert_eq(tipped, 3 * each, "all of it reached the top")
	assert_eq(trips, 1, "in one trip")
	assert_false(_lifts.ran_full, "the platform had room to spare")


func test_the_platform_grows_only_when_the_lift_goes_up_full_and_never_overflows() -> void:
	GearKit.give(_gear, {"level_1": 1, "level_2": 1, "lift": 1, "crank_belt": 1, "belt": 1})
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + _rules.lift_build_seconds + STEP)
	_lifts.drop(1, range(_rules.waiting_most))
	_lifts.drop(2, range(_rules.waiting_most))
	_lifts.ran_full = false
	_belts._grow_where_full(_rules.grow_after)
	assert_false(
		_pit.growth.is_growing(Growth.PLATFORM), "the trips are the limit, not the platform"
	)
	_lifts.ran_full = true
	_belts._grow_where_full(_rules.grow_after)
	assert_true(_pit.growth.is_growing(Growth.PLATFORM), "a full platform grows")
	_pit.growth.steps[Growth.PLATFORM] = 200
	assert_eq(_lifts.load_limit(), roundi(Lifts.MOST_LOAD), "however often it grew")
	assert_gt(_lifts.per_second(), 0.0)


func test_the_model_knows_what_falls_onto_the_belts() -> void:
	var model: Balance = _late_model(_rules)
	var none: PitRules = _rules.duplicate()
	none.belt_catch = 0.0
	var without: Balance = _late_model(none)
	assert_gt(model.caught_share(), 0.0, "the depth belts reach their faces")
	assert_eq(without.caught_share(), 0.0)
	assert_gt(model.haul_rate(), without.haul_rate() * 1.01, "less to carry, more brought")


func test_the_first_hires_cost_less_and_later_ones_as_much_as_before() -> void:
	assert_gt(SHOP.start_hires, 0)
	assert_lt(SHOP.start_hire_share, 1.0)
	var full: Upgrades = Upgrades.new(_no_discount(), TREE)
	for item: Upgrades.Item in [Upgrades.Item.SMASHER, Upgrades.Item.HAULER]:
		for at: int in SHOP.start_hires + 3:
			var now: int = _gear._hire_price(item, at)
			var before: int = full._hire_price(item, at)
			if at < SHOP.start_hires:
				assert_almost_eq(
					float(now), before * SHOP.start_hire_share, 1.0, "hire %d is cheap" % at
				)
			else:
				assert_eq(now, before, "hire %d costs as much as before" % at)
	GearKit.give(_gear, {"workshop": 1})
	GearKit.give(full, {"workshop": 1})
	assert_eq(
		_gear._hire_price(Upgrades.Item.HAULER, 0),
		full._hire_price(Upgrades.Item.HAULER, 0),
		"not in era 2"
	)


func test_the_first_minutes_earn_about_a_third_more_than_without_the_start_discount() -> void:
	var now: float = _earned(SHOP, 5.0)
	var before: float = _earned(_no_discount(), 5.0)
	gut.p("earned in 5 minutes: %.0f, without the start discount %.0f" % [now, before])
	assert_between(now / before, 1.25, 1.6, "about a third more")


func _no_discount() -> ShopRules:
	var old: ShopRules = SHOP.duplicate()
	old.start_hires = 0
	return old


func test_the_paved_road_makes_raccoons_faster_on_it_and_loads_as_big_as_before() -> void:
	assert_eq(_gear.factor(&"road"), 1.0, "a dirt road")
	var fast: Dictionary = {
		"workshop": 1, "factory": 1, "quick_feet": 3, "lanterns": 2, "pile_pickers": 1
	}
	GearKit.give(_gear, fast)
	var load: float = _gear._load_factor()
	fast["paved_road"] = 2
	GearKit.give(_gear, fast)
	var values: Array[float] = (
		TREE.nodes.filter(func(each: SkillNode) -> bool: return each.id == &"paved_road")[0].values
	)
	assert_almost_eq(_gear.factor(&"road"), values[1], 0.0001, "faster on the road")
	assert_almost_eq(_gear._load_factor(), load * values[1], 0.0001, "and bigger loads, as before")
	assert_eq(
		NodeText.value(
			TREE.nodes.filter(func(each: SkillNode) -> bool: return each.id == &"paved_road")[0], 1
		),
		"on the road raccoons walk x1.25 as fast"
	)


func test_the_model_walks_the_road_home_faster_once_it_is_paved() -> void:
	var slow: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(SHOP, TREE))
	var gear: Upgrades = Upgrades.new(SHOP, TREE)
	GearKit.give(gear, {"workshop": 1, "factory": 1, "pile_pickers": 1, "paved_road": 1})
	var paved: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, gear)
	var walk: float = slow.trip_seconds(0) - slow._load_seconds()
	var walk_paved: float = paved.trip_seconds(0) - paved._load_seconds()
	assert_almost_eq(walk_paved, walk / gear.factor(&"road"), 0.01)


## Diamonds the model earns in the first `minutes` with these hire prices.
func _earned(shop: ShopRules, minutes: float) -> float:
	var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(shop, TREE))
	model.play(minutes * 60.0, 0.25, false)
	var sum: float = 0.0
	for each: Dictionary in model.snapshots:
		sum += each["income"] * 60.0
	return sum


## A model late in the game: belts along the depths that reach their faces.
func _late_model(rules: PitRules) -> Balance:
	var gear: Upgrades = Upgrades.new(SHOP, TREE)
	var bought: Dictionary = {"workshop": 1, "factory": 1, "level_1": 1, "level_2": 1, "lift": 1}
	bought.merge({"crank_belt": 1, "belt": 1, "level_belts": 1})
	GearKit.give(gear, bought)
	for i: int in 20:
		gear.buy(Upgrades.Item.SMASHER, _rich())
	return Balance.new(Main.CREW, Main.RULES, Main.CAMP, gear, rules)


func _rich() -> Stock:
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000_000_000
	return stock


## Level 1 open, a lift, a home belt and a running belt along level 1 to a little before its face.
func _depth_belt() -> Belt:
	GearKit.give(_gear, {"level_1": 1, "lift": 1, "belt": 1, "level_belts": 1})
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + _rules.lift_build_seconds + STEP)
	_dig(1, 12)
	for i: int in ceili(10.0 / STEP):
		_belts.note(1)
		_lifts.tick(STEP)
		_belts.tick(STEP)
	var belt: Belt = _belts.level_belt(1)
	assert_not_null(belt)
	assert_true(belt.is_running())
	return belt


## Empties the first `columns` columns of a level from its floor row up.
func _dig(level: int, columns: int) -> int:
	var row: int = _pit.level_row(level)
	for column: int in columns:
		while _grid.is_solid(Vector2i(column, row)):
			_grid.remove(Vector2i(column, row), true)
	return _grid.face(row)


func _run(seconds: float) -> void:
	for i: int in ceili(seconds / STEP - 0.001):
		_lifts.tick(STEP)
		_belts.tick(STEP)


func _run_lifts(seconds: float) -> void:
	for i: int in ceili(seconds / STEP - 0.001):
		_lifts.tick(STEP)
