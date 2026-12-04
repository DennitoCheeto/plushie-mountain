extends GutTest
## Spec 04 §9, the balance check: a player who always buys the cheapest next thing plays through the
## numbers in the data files. The next purchase is never more than about 3 minutes away, the
## workshop (era 2) stands after about 15 minutes, the factory (era 3) about half an hour later, and
## era 3 can be bought out, up to a crew of 200, in a sensible time.

## The longest wait for the next purchase, in seconds.
const LONGEST_WAIT: float = 180.0
## Era 1 is meant to take about 15 minutes (spec 04 §10).
const ERA_ONE_SOONEST: float = 8.0 * 60.0
const ERA_ONE_LATEST: float = 20.0 * 60.0
## Era 2, from the workshop to the factory, takes about 30 minutes (spec 04 §10: 15 to 45 minutes).
const ERA_TWO_SOONEST: float = 15.0 * 60.0
const ERA_TWO_LATEST: float = 40.0 * 60.0
## Era 3 is bought out, crew of 200 included, about 45 minutes after the factory (§10: 45 to 90).
const ERA_THREE_SOONEST: float = 20.0 * 60.0
const ERA_THREE_LATEST: float = 70.0 * 60.0
const LONG_PLAY: float = 180.0 * 60.0


func _model() -> Balance:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	return Balance.new(Main.CREW, Main.RULES, Main.CAMP, gear)


func test_the_next_purchase_is_never_more_than_three_minutes_away() -> void:
	var model: Balance = _model()
	var bought: Array[Dictionary] = model.play(LONG_PLAY)
	var longest: Dictionary = bought[0]
	for each: Dictionary in bought:
		gut.p(
			(
				"%5.0f s  wait %4.0f s  %-12s %6d  (%.2f diamonds/s)"
				% [each["at"], each["wait"], each["name"], each["price"], each["income"]]
			)
		)
		if each["wait"] > longest["wait"]:
			longest = each
	assert_lte(
		longest["wait"],
		LONGEST_WAIT,
		"waited %.0f s for %s at %.0f s" % [longest["wait"], longest["name"], longest["at"]]
	)


func test_the_workshop_stands_after_about_fifteen_minutes() -> void:
	var model: Balance = _model()
	model.play(60.0 * 60.0)
	assert_has(model.finished_at, "workshop", "the workshop was never built")
	var done: float = model.finished_at.get("workshop", 0.0)
	assert_between(done, ERA_ONE_SOONEST, ERA_ONE_LATEST, "era 1 took %.0f s" % done)


func test_the_factory_stands_about_half_an_hour_after_the_workshop() -> void:
	var model: Balance = _model()
	model.play(LONG_PLAY)
	assert_has(model.finished_at, "factory", "the factory was never built")
	var era_two: float = (
		model.finished_at.get("factory", 0.0) - model.finished_at.get("workshop", 0.0)
	)
	assert_between(era_two, ERA_TWO_SOONEST, ERA_TWO_LATEST, "era 2 took %.0f s" % era_two)


func test_everything_of_era_three_can_be_bought_up_to_a_crew_of_200() -> void:
	var model: Balance = _model()
	var bought: Array[Dictionary] = model.play(LONG_PLAY)
	assert_true(model.next_purchases().is_empty(), "something was never bought")
	assert_eq(model.gear.tree.era(), 3)
	var done: float = bought[-1]["at"]
	var era_three: float = done - model.finished_at.get("factory", 0.0)
	assert_between(era_three, ERA_THREE_SOONEST, ERA_THREE_LATEST, "era 3 took %.0f s" % era_three)
	assert_eq(model.gear.gremlins(), model.gear.rules.max_gremlins, "the crew is full")
	assert_gt(model.gear.level(Upgrades.Item.BIG), 0, "big gremlins were hired")
	assert_gt(model.gear.level(Upgrades.Item.GOLEM), 0, "golems were hired")
	assert_eq(model.gear.level(Upgrades.Item.TRUCK), Main.SHOP.truck_most, "a full convoy")
	assert_eq(model.gear.level(Upgrades.Item.DIGGER), Main.SHOP.digger_most, "every digger")
	assert_eq(model.gear.level(Upgrades.Item.CATAPULT), Main.SHOP.catapult_most, "every catapult")


func test_buildings_only_work_once_they_stand() -> void:
	var model: Balance = _model()
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000
	var room: int = model.gear.room()
	assert_true(model.gear.buy_node(&"tents", stock))
	assert_eq(model.gear.room(), room, "the tent is still being put up")
	model.play(model.gear.tree.node(&"tents").build_seconds + 1.0)
	assert_gt(model.gear.room(), room)
	assert_has(model.finished_at, "tents")


func test_the_model_grows_with_what_is_bought() -> void:
	var model: Balance = _model()
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000
	var income: float = model.income()
	assert_gt(income, 0.0)
	assert_true(model.gear.buy(Upgrades.Item.HAULER, stock))
	assert_gt(model.income(), income, "a hauler brings more home")
	income = model.income()
	assert_true(model.gear.buy_node(&"quick_feet", stock))
	assert_gt(model.income(), income, "quick feet bring more home")


func test_trucks_and_diggers_bring_much_more_home() -> void:
	var model: Balance = _model()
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
	var model: Balance = _model()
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
