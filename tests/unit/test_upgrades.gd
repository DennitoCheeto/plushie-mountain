extends GutTest
## Prices, levels and what each purchase does, without a scene.

var _rules: ShopRules
var _gear: Upgrades
var _stock: Stock


func before_each() -> void:
	_rules = load("res://data/shop_rules.tres").duplicate()
	_gear = Upgrades.new(_rules)
	_stock = Stock.new()


func test_nothing_is_bought_at_the_start() -> void:
	for item: Upgrades.Item in Upgrades.Item.values():
		assert_eq(_gear.level(item), 0)
	assert_eq(_gear.gremlins(), _rules.start_gremlins)
	assert_eq(_gear.price(Upgrades.Item.SMASHER), _rules.smasher_price)
	assert_eq(_gear.price(Upgrades.Item.HELMET), _rules.helmet_prices[0])


func test_too_few_diamonds_buy_nothing() -> void:
	_stock.diamonds = _gear.price(Upgrades.Item.HAULER) - 1
	assert_false(_gear.can_buy(Upgrades.Item.HAULER, _stock.diamonds))
	assert_false(_gear.buy(Upgrades.Item.HAULER, _stock))
	assert_eq(_gear.level(Upgrades.Item.HAULER), 0)
	assert_eq(_stock.diamonds, _gear.price(Upgrades.Item.HAULER) - 1)


func test_buying_pays_raises_the_level_and_says_so() -> void:
	watch_signals(_gear)
	_stock.deliver(500, 500)
	var price: int = _gear.price(Upgrades.Item.TOOL)
	assert_true(_gear.buy(Upgrades.Item.TOOL, _stock))
	assert_eq(_gear.level(Upgrades.Item.TOOL), 1)
	assert_eq(_stock.diamonds, 500 - price)
	assert_eq(_stock.arrived, 500, "spending must not touch what arrived")
	assert_signal_emitted_with_parameters(_gear, "bought", [Upgrades.Item.TOOL])
	assert_eq(_gear.price(Upgrades.Item.TOOL), _rules.tool_prices[1])


func test_each_hire_costs_more_than_the_last() -> void:
	_stock.diamonds = 1000000
	var last: int = 0
	for i: int in 5:
		var price: int = _gear.price(Upgrades.Item.SMASHER)
		assert_gt(price, last)
		last = price
		_gear.buy(Upgrades.Item.SMASHER, _stock)
	assert_eq(_gear.gremlins(), _rules.start_gremlins + 5)


func test_the_crew_stops_at_the_most_gremlins() -> void:
	_rules.max_gremlins = 5
	_stock.diamonds = 1000000
	assert_true(_gear.buy(Upgrades.Item.SMASHER, _stock))
	assert_true(_gear.buy(Upgrades.Item.HAULER, _stock))
	assert_true(_gear.buy(Upgrades.Item.HAULER, _stock))
	assert_eq(_gear.gremlins(), 5)
	assert_true(_gear.is_maxed(Upgrades.Item.SMASHER))
	assert_true(_gear.is_maxed(Upgrades.Item.HAULER))
	assert_eq(_gear.price(Upgrades.Item.HAULER), -1)
	assert_false(_gear.buy(Upgrades.Item.SMASHER, _stock))
	assert_false(_gear.is_maxed(Upgrades.Item.HELMET))


func test_levels_run_out() -> void:
	_stock.diamonds = 1000000
	for i: int in _rules.cart_prices.size():
		assert_true(_gear.buy(Upgrades.Item.CART, _stock))
	assert_true(_gear.is_maxed(Upgrades.Item.CART))
	var left: int = _stock.diamonds
	assert_false(_gear.buy(Upgrades.Item.CART, _stock))
	assert_eq(_stock.diamonds, left)
	assert_eq(_gear.level(Upgrades.Item.CART), _rules.cart_prices.size())


func test_every_helmet_makes_bonks_rarer_and_shorter() -> void:
	_stock.diamonds = 1000000
	var chance: float = _gear.bonk_factor()
	var daze: float = _gear.daze_factor()
	assert_eq(chance, 1.0)
	assert_eq(daze, 1.0)
	for i: int in _rules.helmet_prices.size():
		_gear.buy(Upgrades.Item.HELMET, _stock)
		assert_lt(_gear.bonk_factor(), chance)
		assert_lt(_gear.daze_factor(), daze)
		chance = _gear.bonk_factor()
		daze = _gear.daze_factor()


func test_every_tool_swings_faster_and_never_hits_less() -> void:
	_stock.diamonds = 1000000
	var pace: float = _gear.tool_time_factor()
	var things: int = _gear.things_per_hit(2)
	assert_eq(things, 2)
	for i: int in _rules.tool_prices.size():
		_gear.buy(Upgrades.Item.TOOL, _stock)
		assert_lt(_gear.tool_time_factor(), pace)
		assert_gte(_gear.things_per_hit(2), things)
		pace = _gear.tool_time_factor()
		things = _gear.things_per_hit(2)
	assert_gt(things, 2, "the best tool hits more than bare hands")


func test_carts_carry_more() -> void:
	_stock.diamonds = 1000000
	assert_eq(_gear.carry(3), 3)
	_gear.buy(Upgrades.Item.CART, _stock)
	var first: int = _gear.carry(3)
	assert_gt(first, 3)
	_gear.buy(Upgrades.Item.CART, _stock)
	assert_gt(_gear.carry(3), first)


func test_the_fist_pulls_faster_in_a_growing_circle() -> void:
	_stock.diamonds = 1000000
	assert_eq(_gear.fist_radius(), 0.0)
	assert_eq(_gear.pull_factor(), 1.0)
	var radius: float = 0.0
	var pull: float = 1.0
	for i: int in _rules.fist_prices.size():
		_gear.buy(Upgrades.Item.FIST, _stock)
		assert_gt(_gear.fist_radius(), radius)
		assert_lt(_gear.pull_factor(), pull)
		radius = _gear.fist_radius()
		pull = _gear.pull_factor()


func test_saved_levels_come_back() -> void:
	_stock.diamonds = 100_000_000
	for item: Upgrades.Item in [Upgrades.Item.SMASHER, Upgrades.Item.SMASHER, Upgrades.Item.TOOL]:
		assert_true(_gear.buy(item, _stock))
	var loaded: Upgrades = Upgrades.new(_rules)
	loaded.load_save(_gear.to_save())
	for item: Upgrades.Item in Upgrades.Item.values():
		assert_eq(loaded.level(item), _gear.level(item))
	assert_eq(loaded.level(Upgrades.Item.SMASHER), 2)


func test_saved_levels_never_go_past_the_last_one_or_a_full_crew() -> void:
	_gear.load_save({"TOOL": 99, "SMASHER": 9999, "HAULER": 9999, "NO_SUCH_THING": 3, "FIST": -4})
	assert_eq(_gear.level(Upgrades.Item.TOOL), _rules.tool_prices.size())
	assert_eq(_gear.gremlins(), _rules.max_gremlins)
	assert_eq(_gear.level(Upgrades.Item.FIST), 0)
