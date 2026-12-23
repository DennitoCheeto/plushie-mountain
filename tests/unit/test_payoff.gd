extends GutTest
## Spec 08b §3 (#180): what a purchase brought, in words (`Payoff`), and the income line (`Income.line`).

const RICH: int = 100_000_000

var _gear: Upgrades
var _stock: Stock
var _payoff: Payoff


func before_each() -> void:
	_gear = Upgrades.new(Main.SHOP, Main.TREE, Main.FINDS)
	_stock = Stock.new()
	_stock.diamonds = RICH
	_payoff = Payoff.new(Balance.new(Main.CREW, Main.RULES, Main.CAMP, _gear))


func test_a_hauler_brings_more_home_as_the_balance_model_says() -> void:
	var before: float = _payoff.model.flow()
	assert_true(_gear.buy(Upgrades.Item.HAULER, _stock))
	var brought: float = _payoff.model.flow() - before
	assert_gt(brought, Payoff.LEAST)
	var gain: Payoff.Gain = _payoff.gain("")
	assert_eq(gain.kind, Payoff.Kind.HOME)
	assert_almost_eq(gain.amount, brought, 0.0001)
	assert_eq(gain.text(), Payoff.amount_words(brought) + " a second home")


func test_each_purchase_is_measured_against_the_one_before() -> void:
	_gear.buy(Upgrades.Item.HAULER, _stock)
	_payoff.gain("")
	assert_eq(_payoff.gain("nothing new").text(), "nothing new", "the hauler counts only once")


func test_a_crew_held_back_by_a_belt_still_counts_because_the_belt_grows() -> void:
	GearKit.give(_gear, {"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1})
	var model: Balance = _payoff.model
	while model.rates()[Balance.Stage.BELT] > model.rates()[Balance.Stage.HAUL]:
		var saved: Dictionary = _gear.to_save()
		saved["HAULER"] += 10
		saved["SMASHER"] += 20
		_gear.load_save(saved)
		if _gear.gremlins() >= Main.SHOP.max_gremlins:
			break
	_payoff.look()
	var rates: Dictionary[Balance.Stage, float] = model.rates()
	var crew: float = minf(rates[Balance.Stage.DIG], rates[Balance.Stage.HAUL])
	var saved: Dictionary = _gear.to_save()
	saved["HAULER"] += 5
	_gear.load_save(saved)
	rates = model.rates()
	var more: float = minf(rates[Balance.Stage.DIG], rates[Balance.Stage.HAUL]) - crew
	var gain: Payoff.Gain = _payoff.gain("")
	assert_eq(gain.kind, Payoff.Kind.HOME)
	assert_almost_eq(gain.amount, more, 0.001)


func test_the_press_pays_diamonds_and_the_fist_punches() -> void:
	GearKit.give(_gear, {"camp": 1})
	_gear.load_save(_gear.to_save().merged({"HAULER": 10, "SMASHER": 10}, true))
	_payoff.look()
	GearKit.give(_gear, {"camp": 1, "press": 1})
	assert_eq(_payoff.gain("").kind, Payoff.Kind.DIAMONDS)
	GearKit.give(_gear, {"camp": 1, "press": 1, "strong_fist": 1})
	var fist: Payoff.Gain = _payoff.gain("")
	assert_eq(fist.kind, Payoff.Kind.FIST)
	assert_string_ends_with(fist.text(), "a second with your fist")


func test_what_opens_something_says_what() -> void:
	GearKit.give(_gear, {"big_mallet": 1, "level_1": 1})
	assert_eq(_payoff.gain("").text(), "Depth 1 is open")
	var room: int = _gear.room()
	GearKit.give(_gear, {"big_mallet": 1, "level_1": 1, "tents": 1})
	assert_eq(_payoff.gain("").text(), "Room for %d more" % (_gear.room() - room))
	GearKit.give(_gear, {"big_mallet": 1, "level_1": 1, "tents": 1, "workshop": 1})
	assert_eq(_payoff.gain("").text(), "Era 2")


func test_every_purchase_of_a_whole_game_says_something_that_can_be_written() -> void:
	# The balance model's player buys everything there is, cheapest first.
	var items: Array[String] = []
	var say: Callable = func(name: String) -> void:
		var text: String = _payoff.gain("does").text()
		if text.is_empty() or text.contains("+0 ") or text.contains("-"):
			items.append(name + ": " + text)
		for letter: String in text:
			if not PixelFont.can_write(letter):
				items.append("%s: %s" % [name, text])
	_gear.item_bought.connect(func(item: Upgrades.Item) -> void: say.call(str(item)))
	_gear.tree.bought.connect(func(id: StringName) -> void: say.call(String(id)))
	_gear.machines.leveled.connect(func(id: StringName) -> void: say.call(String(id)))
	var bought: int = 0
	for round: int in 2000:
		_stock.diamonds = RICH
		_gear.tree.tick(1000.0)
		_gear.machines.tick(1000.0)
		_payoff.look()
		var next: Dictionary[String, int] = _payoff.model.next_purchases()
		if next.is_empty():
			break
		_payoff.model._buy(_payoff.model._cheapest_of(next), _stock)
		bought += 1
	assert_gt(bought, 200)  # Late hires come in groups (spec 08b §8), so fewer purchases.
	assert_eq(items, [] as Array[String])


func test_amounts_are_short() -> void:
	assert_eq(Payoff.amount_words(0.06), "+0.1")
	assert_eq(Payoff.amount_words(0.34), "+0.3")
	assert_eq(Payoff.amount_words(2.0), "+2")
	assert_eq(Payoff.amount_words(9.97), "+10")
	assert_eq(Payoff.amount_words(14.2), "+14")


func test_two_in_a_row_add_up() -> void:
	var first: Payoff.Gain = Payoff.Gain.new(Payoff.Kind.HOME, 2.0)
	first.join(Payoff.Gain.new(Payoff.Kind.HOME, 1.5))
	assert_eq(first.text(), "+3.5 a second home")
	first.join(Payoff.Gain.new(Payoff.Kind.WORDS, 0.0, "Era 2"))
	assert_eq(first.text(), "Era 2")


func test_the_income_line_gets_a_point_every_ten_seconds_and_forgets_the_oldest() -> void:
	var income: Income = Income.new()
	for second: int in Income.POINT_SECONDS:
		income.add(3)
		income.tick(1.0)
	assert_eq(income.line(), PackedFloat32Array([3.0]))
	# However long the frames are.
	for step: int in 4:
		income.add(Income.POINT_SECONDS * 2)
		income.tick(Income.POINT_SECONDS / 2.0)
	assert_eq(income.line(), PackedFloat32Array([3.0, 4.0, 4.0]))
	for second: int in Income.POINTS * Income.POINT_SECONDS:
		income.tick(1.0)
	assert_eq(income.line().size(), Income.POINTS)
	assert_eq(income.line()[0], 0.0, "the first ones are gone")
