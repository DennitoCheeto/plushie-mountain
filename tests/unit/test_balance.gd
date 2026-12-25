extends GutTest
## Spec 04 §9 and spec 06 §6, the balance check: a player who always buys the cheapest next thing
## plays through the numbers in the data files, and the ramp of spec 06 §6 is met, stretched to the
## length of spec 08 §3 (6A): the shaft at 5 minutes, the lift and the belt at about 20, three or four
## levels at 45, belts along them and a crew of 55 or more at 90, the crew of 200 in the fourth
## hour. What a whole play has to keep to (waits, payoffs, hires, haulers per smasher) is in
## `test_balance_targets`.

## Era 1 is meant to take about 15 minutes (spec 04 §10), a little more since spec 08b.
const ERA_ONE_SOONEST: float = 8.0 * 60.0
const ERA_ONE_LATEST: float = 20.0 * 60.0
## Era 2, from the workshop to the factory, takes under an hour: every purchase pays off now, so
## it costs more (spec 08b §8, decided by the PO 2026-12-23).
const ERA_TWO_SOONEST: float = 15.0 * 60.0
const ERA_TWO_LATEST: float = 57.0 * 60.0
## Era 3 is bought out, crew of 200 included, 1.75 to 3.5 hours after the factory (spec 08 §3, 6A, and
## the game of about 3 hours of spec 08b §8).
const ERA_THREE_SOONEST: float = 105.0 * 60.0
const ERA_THREE_LATEST: float = 210.0 * 60.0
const LONG_PLAY: float = 300.0 * 60.0
## Late, at most this many tree nodes cost 30 seconds of income or less at once (spec 07 §7).
const LATE_HEAP: int = 3
## Digging may hold the crew back now and then (spec 06 §6), but at most this many minutes in all.
const DIG_MINUTES: int = 5

## One whole play, shared by the tests that only read it.
## Spec 08c changes how fast junk goes home (#212, #213, #214); prices and length are retuned in
## #215, which turns these pacing checks on again.
const RETUNING: bool = true
const RETUNING_WHY: String = "spec 08c: pacing is retuned in #215"

var _model: Balance
var _bought: Array[Dictionary] = []


func before_all() -> void:
	_model = _new_model()
	_bought = _model.play(LONG_PLAY)


func _new_model() -> Balance:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	return Balance.new(Main.CREW, Main.RULES, Main.CAMP, gear)


## When `name` was first bought, or -1.
func _bought_at(name: String) -> float:
	for each: Dictionary in _bought:
		if each["name"] == name:
			return each["at"]
	return -1.0


## The snapshot at about `minutes` into the play.
func _at(minutes: float) -> Dictionary:
	return _model.snapshots[mini(roundi(minutes), _model.snapshots.size() - 1)]


func test_the_shaft_starts_after_about_five_minutes() -> void:
	var level_one: float = _bought_at("depth_1")
	assert_between(level_one, 3.0 * 60.0, 8.0 * 60.0, "Depth 1 bought at %.0f s" % level_one)


func test_the_lift_and_the_belt_come_after_about_twenty_minutes() -> void:
	assert_lt(_model.finished_at.get("depth_1", INF), 15.0 * 60.0, "Level 1 is worked")
	for name: String in ["lift_1", "motor"]:
		var at: float = _bought_at(name)
		assert_between(at, 15.0 * 60.0, 26.0 * 60.0, "%s bought at %.0f s" % [name, at])


func test_three_or_four_levels_at_forty_five_minutes_with_short_walks() -> void:
	if RETUNING:
		pending(RETUNING_WHY)
		return
	var now: Dictionary = _at(45.0)
	assert_between(now["levels"] - 1, 3, 4, "levels below the ground")
	var most: float = preload("res://data/balance_targets.tres").walk_seconds
	assert_lt(now["to_belt"], most, "the belt keeps the walk short")
	# Around then and in the hour after, the lift and the belt grow by themselves (spec 08b §4): they
	# are never the limit there, the crew is (until spec 08, they took their turns: the fires).
	var limits: Dictionary = {}
	for minute: int in range(30, 106):
		limits[_at(minute)["limit"]] = true
	assert_does_not_have(limits, Balance.Stage.LIFT, "the lift was the limit")
	assert_does_not_have(limits, Balance.Stage.BELT, "the belt was the limit")
	assert_has(limits, Balance.Stage.HAUL, "carrying is")


func test_four_levels_with_belts_along_them_at_ninety_minutes() -> void:
	var now: Dictionary = _at(90.0)
	assert_gte(now["levels"] - 1, 4, "levels below the ground")
	assert_between(_bought_at("along"), 0.0, 90.0 * 60.0, "belts along the levels")
	assert_gte(now["crew"], 55, "a big crew")


func test_the_crew_nears_200_in_the_fourth_hour() -> void:
	var now: Dictionary = _at(210.0)
	assert_gte(now["crew"], 160, "the crew nears 200")
	assert_gte(now["levels"] - 1, 6, "levels below the ground")


func test_the_workshop_stands_after_about_fifteen_minutes() -> void:
	assert_has(_model.finished_at, "workshop", "the workshop was never built")
	var done: float = _model.finished_at.get("workshop", 0.0)
	assert_between(done, ERA_ONE_SOONEST, ERA_ONE_LATEST, "era 1 took %.0f s" % done)


func test_the_factory_stands_about_half_an_hour_after_the_workshop() -> void:
	assert_has(_model.finished_at, "factory", "the factory was never built")
	var era_two: float = (
		_model.finished_at.get("factory", 0.0) - _model.finished_at.get("workshop", 0.0)
	)
	assert_between(era_two, ERA_TWO_SOONEST, ERA_TWO_LATEST, "era 2 took %.0f s" % era_two)


func test_everything_of_era_three_can_be_bought_up_to_a_crew_of_200() -> void:
	if RETUNING:
		pending(RETUNING_WHY)
		return
	assert_true(_model.next_purchases().is_empty(), "something was never bought")
	assert_eq(_model.gear.tree.era(), 3)
	var done: float = _bought[-1]["at"]
	var era_three: float = done - _model.finished_at.get("factory", 0.0)
	assert_between(era_three, ERA_THREE_SOONEST, ERA_THREE_LATEST, "era 3 took %.0f s" % era_three)
	assert_eq(_model.gear.gremlins(), _model.gear.rules.max_gremlins, "the crew is full")
	assert_gt(_model.gear.level(Upgrades.Item.BIG), 0, "big gremlins were hired")
	assert_gt(_model.gear.level(Upgrades.Item.GOLEM), 0, "golems were hired")
	assert_eq(_model.gear.level(Upgrades.Item.TRUCK), Main.SHOP.truck_most, "a full convoy")
	assert_eq(_model.gear.level(Upgrades.Item.DIGGER), Main.SHOP.digger_most, "every digger")
	assert_eq(_model.gear.level(Upgrades.Item.CATAPULT), Main.SHOP.catapult_most, "every catapult")


func test_hires_cost_more_in_later_eras() -> void:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	var first: int = gear.price(Upgrades.Item.HAULER)
	GearKit.give(gear, {"workshop": 1})
	var second: int = gear.price(Upgrades.Item.HAULER)
	GearKit.give(gear, {"workshop": 1, "factory": 1})
	var third: int = gear.price(Upgrades.Item.HAULER)
	assert_gt(second, first, "era 2")
	assert_gt(third, second, "era 3")
	assert_almost_eq(
		float(third) / Main.SHOP.hauler_price,
		Main.SHOP.hire_era_factor(3),
		0.5,
		"the factor in the data"
	)


func test_buildings_only_work_once_they_stand() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000
	var room: int = model.gear.room()
	assert_true(model.gear.buy_node(&"tents", stock))
	assert_eq(model.gear.room(), room, "the tent is still being put up")
	model.play(model.gear.tree.node(&"tents").build_seconds + 1.0)
	assert_gt(model.gear.room(), room)
	assert_has(model.finished_at, "tents")


func test_the_model_grows_with_what_is_bought() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000
	var income: float = model.income()
	assert_gt(income, 0.0)
	assert_true(model.gear.buy(Upgrades.Item.HAULER, stock))
	assert_gt(model.income(), income, "a hauler brings more home")
	income = model.income()
	assert_true(model.gear.buy_node(&"quick_feet", stock))
	assert_gt(model.income(), income, "quick feet bring more home")


func test_the_faces_move_back_as_things_are_carried_away() -> void:
	var model: Balance = _new_model()
	assert_eq(model.face_back(), 0.0)
	var trip: float = model.trip_seconds()
	model.removed = 10_000.0
	var back: float = model.face_back()
	assert_gt(back, 0.0)
	assert_gt(model.trip_seconds(), trip, "a longer walk")
	GearKit.give(model.gear, {"level_1": 1, "level_2": 1})
	assert_lt(model.face_back(), back, "levels below give whole columns: the faces move back less")


func test_a_belt_home_shortens_the_walk_and_is_a_limit() -> void:
	var model: Balance = _new_model()
	GearKit.give(model.gear, {"workshop": 1, "level_1": 1})
	var walk: float = model.trip_seconds(0)
	assert_eq(model.belt_rate(), INF, "no belt yet")
	GearKit.give(model.gear, {"workshop": 1, "level_1": 1, "belt": 1})
	assert_lt(model.trip_seconds(0), walk * 0.5, "the belt starts by the shaft")
	assert_almost_eq(model.belt_rate(), model.belts.per_second(), 0.001)


func test_the_lift_carries_more_than_the_ladders_it_replaces() -> void:
	# Haulers only climb with a load once the lift is full: it must carry more than they did.
	var bought: float = _bought_at("lift_1")
	assert_gt(bought, 0.0, "the lift was bought")
	var before: Dictionary = _at(floorf(bought / Balance.SNAPSHOT_SECONDS))
	var after: Dictionary = _at(ceilf(bought / Balance.SNAPSHOT_SECONDS))
	assert_eq(before["levels"], after["levels"], "no new level in between")
	assert_gt(
		after["rates"][Balance.Stage.LIFT],
		before["rates"][Balance.Stage.LIFT] * 1.15,
		"the first lift is a step up from the ladders"
	)


func test_trucks_and_diggers_bring_much_more_home() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	GearKit.give(model.gear, {"workshop": 1, "factory": 1})
	var haul: float = model._haul_rate(1.0)
	assert_true(model.gear.buy(Upgrades.Item.TRUCK, stock))
	assert_gt(model._haul_rate(1.0), haul * 1.25, "a truck is a big step")
	haul = model._haul_rate(1.0)
	assert_true(model.gear.buy(Upgrades.Item.DIGGER, stock))
	assert_gt(model._haul_rate(1.0), haul * 1.25, "so is a digger")


func test_a_catapult_knocks_much_more_loose() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	GearKit.give(model.gear, {"workshop": 1, "factory": 1})
	var smash: float = model.smash_rate()
	assert_true(model.gear.buy(Upgrades.Item.CATAPULT, stock))
	assert_gt(model.smash_rate(), smash * 1.25, "a catapult is a big step")
	for level: int in Main.SHOP.catapult_level_prices.size():
		smash = model.smash_rate()
		assert_true(model.gear.buy(Upgrades.Item.CATAPULT_LEVEL, stock))
		assert_gt(model.smash_rate(), smash * 1.1, "level %d" % (level + 1))


## Spec 07 §5 (#116): at a full face smashers carry, a little slower than haulers; the model counts
## the smashers whose digging is not needed as carriers.
func test_smashers_whose_digging_is_not_needed_carry_too() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	var haul: float = model.haul_rate()
	assert_gt(haul, model._haul_rate(model.haulers()), "the smasher carries as well")
	var hired: int = 0
	for i: int in 5:
		hired += int(model.gear.buy(Upgrades.Item.SMASHER, stock))
	assert_gte(hired, 2, "room for a few more")
	assert_gt(model.haul_rate(), haul * 1.25, "more smashers, more carried")
	assert_lte(model.haul_rate(), model.smash_rate(), "never more than is dug")


## Spec 08 §4 (#147, #152): golems with nothing to dig pack the pile, which saves the haulers loading:
## more golems and a packing drill help, but never more than having nothing to load at all.
func test_golems_who_pack_help_the_haulers_up_to_a_point() -> void:
	var model: Balance = _new_model()
	GearKit.give(model.gear, {"workshop": 1, "factory": 1, "tents": 3})
	var bare: float = model._haul_rate(model.haulers())
	model.gear.load_save({"GOLEM": 1, "tree": GearKit.bought(model.gear)})
	var packing: float = model._packing(bare, bare * 10.0)
	assert_gt(packing, 0.0, "a golem to spare packs")
	assert_gt(model._with_bundles(bare, packing), bare)
	var most: float = model._with_bundles(bare, INF)
	var trip: float = model._mean_trip()
	assert_almost_eq(most, bare * trip / (trip - model._load_seconds()), 0.01, "nothing to load")
	assert_almost_eq(model._with_bundles(bare, 1000.0), most, 0.01)
	GearKit.give(model.gear, {"workshop": 1, "factory": 1, "tents": 3, "golem_drill": 1})
	assert_gt(model._packing(bare, bare * 10.0), packing, "a drill packs faster")


## Spec 07 §6 (#118): a hand-cranked belt in era 1, wider belts carry twice as much, and the junk
## pipe carries up the shaft with the lifts.
func test_belts_come_early_wider_belts_double_and_the_pipe_helps_the_lift() -> void:
	var model: Balance = _new_model()
	GearKit.give(model.gear, {"level_1": 1, "ladders": 1})
	var walk: float = model.trip_seconds(0)
	GearKit.give(model.gear, {"level_1": 1, "ladders": 1, "crank_belt": 1})
	assert_lt(model.trip_seconds(0), walk * 0.5, "the crank belt starts by the shaft")
	var cranked: float = model.belt_rate()
	GearKit.give(model.gear, {"workshop": 1, "level_1": 1, "lift": 1, "belt": 1})
	assert_gt(model.belt_rate(), cranked * 1.6, "the motor makes it much faster")
	var narrow: float = model.belt_rate()
	GearKit.give(model.gear, {"workshop": 1, "level_1": 1, "lift": 1, "belt": 1, "wide_belts": 1})
	assert_almost_eq(model.belt_rate(), narrow * 2.0, 0.001, "two lanes")
	var tree: Dictionary = {"workshop": 1, "factory": 1, "level_1": 1, "level_2": 1, "lift": 1}
	GearKit.give(model.gear, tree)
	var lifted: float = model.rates()[Balance.Stage.LIFT]
	tree["junk_pipe"] = 1
	GearKit.give(model.gear, tree)
	assert_gt(model.rates()[Balance.Stage.LIFT], lifted * 1.25, "the pipe carries up too")
	assert_true(_bought_at("pipe_1") > 0.0, "the pipe is bought in the play")
	assert_lt(_bought_at("crank"), _model.finished_at.get("workshop", INF), "era 1")


## Spec 07 §7 (#119): late in the game (from the workshop on) no more than about 3 tree nodes come
## within reach within 30 seconds of each other: at most 3 cost 30 seconds of income or less.
func test_the_tree_never_comes_in_heaps_late() -> void:
	if RETUNING:
		pending(RETUNING_WHY)
		return
	var workshop: float = _model.finished_at.get("workshop", INF)
	var worst: Dictionary = {}
	for each: Dictionary in _bought:
		if each["at"] < workshop:
			continue
		if worst.is_empty() or each["cheap"].size() > worst["cheap"].size():
			worst = each
	assert_false(worst.is_empty(), "the workshop was built")
	assert_lte(
		worst["cheap"].size(),
		LATE_HEAP,
		(
			"%s cost under %.0f s of income after %s at %.0f s"
			% [", ".join(worst["cheap"]), Balance.PACE_SECONDS, worst["name"], worst["at"]]
		)
	)


## Spec 07 §5 (#119): the model never punches, so it plays without the fist and still meets the ramp
## (the tests above): the crew digs enough on its own. How much it does next to a busy fist is the
## target `crew` (spec 08 §5).
func test_the_crew_does_the_work_without_the_fist() -> void:
	if RETUNING:
		pending(RETUNING_WHY)
		return
	var digging: int = 0
	for each: Dictionary in _model.snapshots:
		var line: Array = [each["at"] / 60.0, each["share"] * 100.0, each["cheap"]]
		line.append(each["rates"][Balance.Stage.DIG])
		gut.p("%3.0f min  crew %3.0f %%  cheap nodes %d  dig %.0f/s" % line)
		digging += int(each["limit"] == Balance.Stage.DIG)
	assert_lte(digging, DIG_MINUTES, "minutes in which digging held the crew back")


## Spec 08 §4 (#145): what the belt or the lift cannot take is carried past it on foot, so more
## haulers always bring more home, only less than a faster belt would.
func test_a_full_belt_still_lets_more_haulers_bring_more_home() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	var tree: Dictionary = {"tents": 3, "baskets": 3, "quick_feet": 3, "crank_belt": 1}
	tree.merge({"level_1": 1, "harder_hits": 3, "workshop": 1, "bunk_huts": 5, "lift": 1})
	GearKit.give(model.gear, tree)
	model.busy_fist = true
	for i: int in 8:
		assert_true(model.gear.buy(Upgrades.Item.SMASHER, stock))
	while model.bottleneck() != Balance.Stage.BELT:
		if not model.gear.buy(Upgrades.Item.HAULER, stock):
			break
	assert_eq(model.bottleneck(), Balance.Stage.BELT, "the hand-cranked belt is full")
	var before: float = model.rates()[Balance.Stage.BELT]
	var hauled: float = model.haul_rate()
	assert_true(model.gear.buy(Upgrades.Item.HAULER, stock))
	var more: float = model.rates()[Balance.Stage.BELT] - before
	assert_gt(more, 0.0, "a bit more comes home")
	assert_lt(more, model.haul_rate() - hauled, "less than it picks up: the way is longer")


## Spec 08b §5 (#181): a busy fist grabs when carrying is the limit, once a belt can take what it throws.
func test_a_busy_fist_helps_carry_once_there_is_a_belt() -> void:
	var model: Balance = _new_model()
	GearKit.give(model.gear, {"workshop": 1, "level_1": 1})
	model.busy_fist = true
	assert_eq(model._grab_rate(), 0.0, "nowhere to throw it")
	GearKit.give(model.gear, {"workshop": 1, "level_1": 1, "belt": 1})
	assert_gt(model._grab_rate(), 0.0)
	assert_lt(model._grab_rate(), model._fist_rate(), "slower than punching")
	var helped: float = model.haul_rate()
	model.busy_fist = false
	assert_gt(helped, model.haul_rate())
	assert_eq(model._grab_rate(), 0.0)
