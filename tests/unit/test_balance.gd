extends GutTest
## Spec 04 §9 and spec 06 §6, the balance check: a player who always buys the cheapest next thing
## plays through the numbers in the data files. The next purchase is never more than about 3
## minutes away, no single limit (digging, hauling, the lift, the belt) holds the crew back for
## more than about 10 minutes in a row, late hires cost about 20-60 seconds of income, and the
## ramp of spec 06 §6 is met: the shaft at 5 minutes, the lift and the belt at 15-20, three or
## four levels at 45, many levels with belts along them at 90.

## The longest wait for the next purchase, in seconds.
const LONGEST_WAIT: float = 180.0
## The longest one stage may stay the single bottleneck, in seconds.
const LONGEST_BOTTLENECK: float = 10.0 * 60.0
## Era 1 is meant to take about 15 minutes (spec 04 §10).
const ERA_ONE_SOONEST: float = 8.0 * 60.0
const ERA_ONE_LATEST: float = 20.0 * 60.0
## Era 2, from the workshop to the factory, takes about 30 minutes (spec 04 §10: 15 to 45 minutes).
const ERA_TWO_SOONEST: float = 15.0 * 60.0
const ERA_TWO_LATEST: float = 40.0 * 60.0
## Era 3 is bought out, crew of 200 included, 45 to 90 minutes after the factory (spec 04 §10).
const ERA_THREE_SOONEST: float = 20.0 * 60.0
const ERA_THREE_LATEST: float = 90.0 * 60.0
## Late hires: the last this many cost between these many seconds of income.
const LATE_HIRES: int = 20
const HIRE_SECONDS_LEAST: float = 20.0
const HIRE_SECONDS_MOST: float = 60.0
const HIRES: Array[String] = ["SMASHER", "HAULER", "BIG", "GOLEM"]
const LONG_PLAY: float = 180.0 * 60.0
## Late, at most this many tree nodes cost 30 seconds of income or less at once (spec 07 §7).
const LATE_HEAP: int = 3
## Late, the crew knocks loose at least this share even next to a busy fist (spec 07 §5).
const CREW_SHARE: float = 0.75
## "Late": era 3, from about 45 minutes on (spec 04 §10).
const LATE_MINUTES: float = 45.0

## One whole play, shared by the tests that only read it.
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


func test_the_next_purchase_is_never_more_than_three_minutes_away() -> void:
	var longest: Dictionary = _bought[0]
	for each: Dictionary in _bought:
		var line: Array = [each["at"], each["wait"], each["name"], each["price"], each["income"]]
		line.append_array([each["limit"], ", ".join(each["cheap"])])
		gut.p("%5.0f s  wait %4.0f s  %-14s %6d  (%.2f diamonds/s, limit %s) cheap: %s" % line)
		if each["wait"] > longest["wait"]:
			longest = each
	assert_lte(
		longest["wait"],
		LONGEST_WAIT,
		"waited %.0f s for %s at %.0f s" % [longest["wait"], longest["name"], longest["at"]]
	)


func test_no_single_bottleneck_holds_for_more_than_ten_minutes() -> void:
	for each: Dictionary in _model.bottlenecks:
		var stage: String = "shared" if each["stage"] < 0 else Balance.Stage.keys()[each["stage"]]
		gut.p("%5.0f-%5.0f s  %s" % [each["from"], each["to"], stage])
	assert_false(_model.bottlenecks.is_empty(), "the belt home was never built")
	var longest: Dictionary = _model.longest_bottleneck()
	assert_false(longest.is_empty(), "no stage was ever the bottleneck alone")
	assert_lte(
		longest["to"] - longest["from"],
		LONGEST_BOTTLENECK,
		(
			"%s held the crew back from %.0f s to %.0f s"
			% [Balance.Stage.keys()[longest["stage"]], longest["from"], longest["to"]]
		)
	)


func test_late_hires_cost_twenty_to_sixty_seconds_of_income() -> void:
	var hires: Array[Dictionary] = []
	for each: Dictionary in _bought:
		if each["name"] in HIRES:
			hires.append(each)
	for each: Dictionary in hires.slice(-LATE_HIRES):
		var seconds: float = each["price"] / each["income"]
		assert_between(
			seconds,
			HIRE_SECONDS_LEAST,
			HIRE_SECONDS_MOST,
			(
				"%s at %.0f s cost %d (%.1f s of income)"
				% [each["name"], each["at"], each["price"], seconds]
			)
		)


func test_the_shaft_starts_after_about_five_minutes() -> void:
	var level_one: float = _bought_at("level_1")
	assert_between(level_one, 3.0 * 60.0, 8.0 * 60.0, "Level 1 bought at %.0f s" % level_one)


func test_the_lift_and_the_belt_come_after_fifteen_to_twenty_minutes() -> void:
	assert_lt(_model.finished_at.get("level_1", INF), 15.0 * 60.0, "Level 1 is worked")
	for name: String in ["lift", "belt"]:
		var at: float = _bought_at(name)
		assert_between(at, 15.0 * 60.0, 22.0 * 60.0, "%s bought at %.0f s" % [name, at])


func test_three_or_four_levels_at_forty_five_minutes_with_short_walks() -> void:
	var now: Dictionary = _at(45.0)
	assert_between(now["levels"] - 1, 3, 4, "levels below the ground")
	assert_lt(now["walk"], _at(0.0)["walk"] / 3.0, "the belt keeps the walk short")
	# Around then the lift and the belt take their turns as the limit, not only the haulers.
	var limits: Dictionary = {}
	for minute: int in range(30, 61):
		limits[_at(minute)["limit"]] = true
	assert_has(limits, Balance.Stage.LIFT, "the lift was the limit")
	assert_has(limits, Balance.Stage.BELT, "the belt was the limit")


func test_many_levels_with_belts_along_them_at_ninety_minutes() -> void:
	var now: Dictionary = _at(90.0)
	assert_gte(now["levels"] - 1, 5, "levels below the ground")
	assert_between(_bought_at("level_belts"), 0.0, 90.0 * 60.0, "belts along the levels")
	assert_gte(now["crew"], 160, "the crew nears 200")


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
	gear.tree.load_save({"workshop": 1})
	var second: int = gear.price(Upgrades.Item.HAULER)
	gear.tree.load_save({"workshop": 1, "factory": 1})
	var third: int = gear.price(Upgrades.Item.HAULER)
	assert_gt(second, first, "era 2")
	assert_gt(third, second, "era 3")
	assert_almost_eq(
		float(third) / first, Main.SHOP.hire_era_factor(3), 0.5, "the factor in the data"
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
	model.gear.tree.load_save({"level_1": 1, "level_2": 1})
	assert_lt(model.face_back(), back, "levels below give whole columns: the faces move back less")


func test_a_belt_home_shortens_the_walk_and_is_a_limit() -> void:
	var model: Balance = _new_model()
	model.gear.tree.load_save({"workshop": 1, "level_1": 1})
	var walk: float = model.trip_seconds(0)
	assert_eq(model.belt_rate(), INF, "no belt yet")
	model.gear.tree.load_save({"workshop": 1, "level_1": 1, "belt": 1})
	assert_lt(model.trip_seconds(0), walk * 0.5, "the belt starts by the shaft")
	assert_almost_eq(model.belt_rate(), model.belts.per_second(), 0.001)


func test_the_lift_carries_more_than_the_ladders_it_replaces() -> void:
	# Haulers below stop climbing once a lift stands: it must carry more than they did.
	var bought: float = _bought_at("lift")
	assert_gt(bought, 0.0, "the lift was bought")
	var before: Dictionary = _at(floorf(bought / Balance.SNAPSHOT_SECONDS))
	var after: Dictionary = _at(ceilf(bought / Balance.SNAPSHOT_SECONDS))
	assert_eq(before["levels"], after["levels"], "no new level in between")
	assert_gt(
		after["rates"][Balance.Stage.LIFT],
		before["rates"][Balance.Stage.LIFT] * 1.25,
		"the first lift is a big step up from the ladders"
	)


func test_a_bottleneck_shared_by_two_stages_is_no_single_one() -> void:
	var model: Balance = _new_model()
	model.gear.tree.load_save({"workshop": 1, "level_1": 1, "belt": 1, "lift": 1})
	var all: Dictionary[Balance.Stage, float] = model.rates()
	var slowest: Balance.Stage = model.bottleneck()
	var next: float = INF
	for stage: Balance.Stage in all:
		assert_gte(all[stage], all[slowest])
		if stage != slowest:
			next = minf(next, all[stage])
	var alone: bool = next >= all[slowest] * (1.0 + Balance.SHARED_MARGIN)
	assert_eq(model.single_bottleneck(), slowest if alone else -1)


func test_trucks_and_diggers_bring_much_more_home() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	model.gear.tree.load_save({"workshop": 1, "factory": 1})
	var haul: float = model.haul_rate()
	assert_true(model.gear.buy(Upgrades.Item.TRUCK, stock))
	assert_gt(model.haul_rate(), haul * 1.25, "a truck is a big step")
	haul = model.haul_rate()
	assert_true(model.gear.buy(Upgrades.Item.DIGGER, stock))
	assert_gt(model.haul_rate(), haul * 1.25, "so is a digger")


func test_a_catapult_knocks_much_more_loose() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	model.gear.tree.load_save({"workshop": 1, "factory": 1})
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


## Spec 07 §6 (#118): a hand-cranked belt in era 1, wider belts carry twice as much, and the junk
## pipe carries up the shaft with the lifts.
func test_belts_come_early_wider_belts_double_and_the_pipe_helps_the_lift() -> void:
	var model: Balance = _new_model()
	model.gear.tree.load_save({"level_1": 1, "ladders": 1})
	var walk: float = model.trip_seconds(0)
	model.gear.tree.load_save({"level_1": 1, "ladders": 1, "crank_belt": 1})
	assert_lt(model.trip_seconds(0), walk * 0.5, "the crank belt starts by the shaft")
	var cranked: float = model.belt_rate()
	model.gear.tree.load_save({"workshop": 1, "level_1": 1, "lift": 1, "belt": 1})
	assert_gt(model.belt_rate(), cranked * 2.0, "the motor makes it much faster")
	var narrow: float = model.belt_rate()
	model.gear.tree.load_save({"workshop": 1, "level_1": 1, "lift": 1, "belt": 1, "wide_belts": 1})
	assert_almost_eq(model.belt_rate(), narrow * 2.0, 0.001, "two lanes")
	var tree: Dictionary = {"workshop": 1, "factory": 1, "level_1": 1, "level_2": 1, "lift": 1}
	model.gear.tree.load_save(tree)
	var lifted: float = model.rates()[Balance.Stage.LIFT]
	tree["junk_pipe"] = 1
	model.gear.tree.load_save(tree)
	assert_gt(model.rates()[Balance.Stage.LIFT], lifted * 1.25, "the pipe carries up too")
	assert_true(_bought_at("junk_pipe") > 0.0, "the pipe is bought in the play")
	assert_lt(_bought_at("crank_belt"), _model.finished_at.get("workshop", INF), "era 1")


## Spec 07 §7 (#119): late in the game (from the workshop on) no more than about 3 tree nodes come
## within reach within 30 seconds of each other: at most 3 cost 30 seconds of income or less.
func test_the_tree_never_comes_in_heaps_late() -> void:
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
## (the tests above). The crew alone digs enough: digging is never the limit. Late, if the player
## punched all the time as well, the crew would still knock loose at least three quarters.
func test_the_crew_does_the_work_without_the_fist() -> void:
	for each: Dictionary in _model.snapshots:
		var line: Array = [each["at"] / 60.0, each["share"] * 100.0, each["cheap"]]
		line.append(each["rates"][Balance.Stage.DIG])
		gut.p("%3.0f min  crew %3.0f %%  cheap nodes %d  dig %.0f/s" % line)
		assert_ne(
			each["limit"], Balance.Stage.DIG, "digging held the crew back at %.0f s" % each["at"]
		)
	var late: float = LATE_MINUTES * 60.0
	for each: Dictionary in _model.snapshots:
		if each["at"] >= late:
			assert_gte(
				each["share"], CREW_SHARE, "the crew's share at %.0f min" % (each["at"] / 60.0)
			)
