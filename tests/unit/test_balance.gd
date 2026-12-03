extends GutTest
## Spec 04 §9, the balance check: a player who always buys the cheapest next thing plays through the
## numbers in the data files. The next purchase is never more than about 3 minutes away, the
## workshop (era 2) stands after about 15 minutes, and era 2 can be bought out in a sensible time.

## The longest wait for the next purchase, in seconds.
const LONGEST_WAIT: float = 180.0
## Era 1 is meant to take about 15 minutes (spec 04 §10).
const ERA_ONE_SOONEST: float = 8.0 * 60.0
const ERA_ONE_LATEST: float = 20.0 * 60.0
## Era 2 (so far: until the factory comes, spec 04 §10) takes about 15 more minutes.
const ERA_TWO_SOONEST: float = 8.0 * 60.0
const ERA_TWO_LATEST: float = 25.0 * 60.0


func _model() -> Balance:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	return Balance.new(Main.CREW, Main.RULES, Main.CAMP, gear)


func test_the_next_purchase_is_never_more_than_three_minutes_away() -> void:
	var model: Balance = _model()
	var bought: Array[Dictionary] = model.play(60.0 * 60.0)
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


func test_everything_of_era_two_can_be_bought_after_it() -> void:
	var model: Balance = _model()
	var bought: Array[Dictionary] = model.play(90.0 * 60.0)
	assert_true(model.next_purchases().is_empty(), "something was never bought")
	assert_eq(model.gear.tree.era(), 2)
	var done: float = bought[-1]["at"]
	var era_two: float = done - model.finished_at.get("workshop", 0.0)
	assert_between(era_two, ERA_TWO_SOONEST, ERA_TWO_LATEST, "era 2 took %.0f s" % era_two)
	assert_eq(model.gear.gremlins(), model.gear.room(), "the crew is full")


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
