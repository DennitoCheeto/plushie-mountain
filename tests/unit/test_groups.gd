extends GutTest
## Spec 08b §8 (#184): late in the game one purchase hires a group of raccoons, and every purchase is
## judged by its own job: machine levels also make junk pay more.

const RICH: int = 100_000_000

var _rules: ShopRules
var _gear: Upgrades
var _stock: Stock


func before_each() -> void:
	_rules = Main.SHOP.duplicate()
	_rules.start_room = 20
	_rules.max_gremlins = 30
	_rules.group_from_crew = 5
	_rules.group_size = 4
	_gear = Upgrades.new(_rules, Main.TREE)
	_stock = Stock.new()
	_stock.diamonds = RICH


func _hire(times: int, item: Upgrades.Item = Upgrades.Item.HAULER) -> void:
	for i: int in times:
		assert_true(_gear.buy(item, _stock))


func test_a_small_crew_hires_one_at_a_time() -> void:
	_hire(2)
	assert_eq(_gear.gremlins(), 4)
	assert_eq(_gear.buys(Upgrades.Item.HAULER), 1)


func test_a_big_crew_hires_a_group_for_what_each_costs_on_its_own() -> void:
	_hire(3)
	assert_eq(_gear.buys(Upgrades.Item.HAULER), 4)
	var each: int = 0
	for i: int in 4:
		each += _gear._hire_price(Upgrades.Item.HAULER, 3 + i)
	assert_eq(_gear.price(Upgrades.Item.HAULER), each)
	_stock.diamonds = each - 1
	assert_false(_gear.buy(Upgrades.Item.HAULER, _stock), "one diamond short of the group")
	assert_eq(_gear.level(Upgrades.Item.HAULER), 3)
	_stock.diamonds = each
	assert_true(_gear.buy(Upgrades.Item.HAULER, _stock))
	assert_eq(_stock.diamonds, 0)
	assert_eq(_gear.level(Upgrades.Item.HAULER), 7)


func test_no_small_rest_is_left_at_the_end_of_the_room() -> void:
	_hire(3)
	_hire(2)  # 13 of 20: room for 7, fewer than two groups of 4.
	assert_eq(_gear.gremlins(), 13)
	assert_eq(_gear.buys(Upgrades.Item.HAULER), 4, "half of what fits")
	_hire(1)
	assert_eq(_gear.buys(Upgrades.Item.HAULER), 3, "and the rest")
	_hire(1)
	assert_eq(_gear.gremlins(), 20)
	assert_eq(_gear.price(Upgrades.Item.HAULER), -1)


func test_sending_one_away_and_saving_count_every_raccoon_of_a_group() -> void:
	_hire(4)
	var had: int = _gear.level(Upgrades.Item.HAULER)
	var back: int = _gear.send_away(Upgrades.Item.HAULER, _stock)
	assert_eq(back, floori(_gear._hire_price(Upgrades.Item.HAULER, had - 1) * 0.5), "one goes")
	assert_eq(_gear.level(Upgrades.Item.HAULER), had - 1)
	var loaded: Upgrades = Upgrades.new(_rules, Main.TREE)
	loaded.load_save(_gear.to_save())
	assert_eq(loaded.level(Upgrades.Item.HAULER), had - 1)
	assert_eq(loaded.price(Upgrades.Item.HAULER), _gear.price(Upgrades.Item.HAULER))


func test_a_level_of_the_lift_or_a_belt_makes_junk_pay_more_but_the_shaft_does_not() -> void:
	var machines: Machines = _gear.machines
	var more: float = 1.0 + machines.rules.level_pays
	assert_gt(machines.rules.level_pays, 0.02, "enough to count as paying off")
	var bare: float = _gear.press_factor()
	assert_true(machines.level_up(&"shaft", _stock))
	assert_eq(_gear.press_factor(), bare, "the shaft opens a depth, no more")
	assert_true(machines.level_up(&"lift", _stock))
	assert_almost_eq(_gear.press_factor(), bare * more, 0.0001)
	assert_true(machines.level_up(&"lift", _stock))
	assert_almost_eq(_gear.press_factor(), bare * more * more, 0.0001)


## A purchase that brings no more junk home still counts when its own job gets better.
func test_a_purchase_is_judged_by_its_own_job() -> void:
	var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, _gear)
	var owned: Dictionary = {}
	for id: StringName in [&"helmets", &"strong_fist", &"cheap_hires", &"quick_builders"]:
		var before: Dictionary = model._yard()
		owned[String(id)] = 1
		GearKit.give(model.gear, owned)
		var found: Dictionary = model._payoff(before)
		assert_gt(found["gain"], 0.02, String(id))
	var nothing: Dictionary = model._payoff(model._yard())
	assert_eq(nothing["gain"], 0.0, "nothing bought, nothing gained")
