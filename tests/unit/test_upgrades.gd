extends GutTest
## Hires, room, vehicles and what the bought skill tree nodes do to the crew, without a scene.

const RICH: int = 10_000_000

var _rules: ShopRules
var _gear: Upgrades
var _stock: Stock


func before_each() -> void:
	_rules = load("res://data/shop_rules.tres").duplicate()
	_gear = Upgrades.new(_rules, Main.TREE)
	_stock = Stock.new()


func test_nothing_is_bought_at_the_start() -> void:
	for item: Upgrades.Item in Upgrades.Item.values():
		assert_eq(_gear.level(item), 0)
	assert_eq(_gear.gremlins(), _rules.start_gremlins)
	assert_eq(_gear.room(), _rules.start_room)
	assert_eq(
		_gear.price(Upgrades.Item.SMASHER), roundi(_rules.smasher_price * _rules.start_hire_share)
	)
	assert_eq(_gear.tool_level(), 0)
	assert_eq(_gear.helmet_level(), 0)
	assert_eq(_gear.fist_radius(), _rules.hand_radius, "bare hands reach a little")
	assert_eq(_gear.fist_most(), _rules.fist_most[0])


func test_without_enough_diamonds_nothing_changes() -> void:
	_stock.diamonds = _gear.price(Upgrades.Item.HAULER) - 1
	assert_false(_gear.can_buy(Upgrades.Item.HAULER, _stock.diamonds))
	assert_false(_gear.buy(Upgrades.Item.HAULER, _stock))
	assert_eq(_gear.level(Upgrades.Item.HAULER), 0)
	assert_eq(_stock.diamonds, _gear.price(Upgrades.Item.HAULER) - 1)


func test_each_hire_costs_more_than_the_last() -> void:
	_stock.diamonds = RICH
	var last: int = 0
	for i: int in 4:
		var price: int = _gear.price(Upgrades.Item.SMASHER)
		assert_gt(price, last)
		last = price
		assert_true(_gear.buy(Upgrades.Item.SMASHER, _stock))
	assert_eq(_gear.gremlins(), _rules.start_gremlins + 4)


func test_the_crew_stops_growing_when_the_tents_are_full_and_more_tents_make_room() -> void:
	_stock.diamonds = RICH
	while _gear.buy(Upgrades.Item.HAULER, _stock):
		pass
	assert_eq(_gear.gremlins(), _rules.start_room)
	assert_true(_gear.is_maxed(Upgrades.Item.SMASHER))
	assert_eq(_gear.price(Upgrades.Item.HAULER), -1)
	assert_true(_gear.buy_node(&"tents", _stock))
	assert_eq(_gear.room(), _rules.start_room, "the tent is still being put up")
	assert_eq(_gear.room(true), _rules.start_room + 4, "once it stands")
	assert_false(_gear.buy(Upgrades.Item.SMASHER, _stock))
	_gear.tree.tick(_gear.tree.node(&"tents").build_seconds)
	assert_eq(_gear.room(true), _gear.room())
	assert_gt(_gear.room(), _rules.start_room)
	assert_eq(_gear.tree.built(&"tents"), 1)
	assert_true(_gear.buy(Upgrades.Item.SMASHER, _stock))


func test_carts_wait_for_the_workshop() -> void:
	_stock.diamonds = RICH
	assert_eq(_gear.era_of(Upgrades.Item.CART), _rules.cart_era)
	assert_false(_gear.is_open(Upgrades.Item.CART))
	assert_false(_gear.buy(Upgrades.Item.CART, _stock))
	assert_eq(_gear.level(Upgrades.Item.CART), 0)


func test_carts_carry_more() -> void:
	# Spec 08 §4 (#145): a wheelbarrow from the start, which the carts replace.
	assert_eq(_gear.carry(3), 3 + _rules.cart_extra_carry[0])
	for level: int in _rules.cart_prices.size():
		_gear.load_save({"CART": level + 1})
		assert_eq(_gear.carry(3), 3 + _rules.cart_extra_carry[level + 1])
	# Racks (#152) are for the smashers who help out: haulers have their cart.
	var racks: Array[float] = _gear.tree.node(&"back_racks").values
	var hauler: int = _gear.carry(3)
	for level: int in racks.size():
		GearKit.give(_gear, {"back_racks": level + 1})
		assert_eq(_gear.carry(3, 0.5), roundi(hauler * 0.5 + racks[level]))
		assert_eq(_gear.carry(3), hauler)


## Spec 08 §4 (#145): hits and loads grow by shares, so late upgrades count as much as early ones.
func test_hits_and_loads_grow_by_shares() -> void:
	for start: Dictionary in [{}, {"CART": 2}]:
		_gear.load_save(start)
		var plain: int = _gear.carry(30)
		GearKit.give(_gear, {"baskets": 1})
		var baskets: float = _gear.tree.node(&"baskets").values[0]
		assert_almost_eq(float(_gear.carry(30)), plain * baskets, 0.51)
	GearKit.give(_gear, {"harder_hits": 1})
	var harder: float = _gear.tree.node(&"harder_hits").values[0]
	assert_almost_eq(_gear.things_per_hit(2.0), 2.0 * harder, 0.0001)


## Spec 07 §5 (#116): the pile at a face holds more once haulers carry more.
func test_carrying_more_raises_the_pile_limit() -> void:
	var crew: CrewRules = Main.CREW
	var bare: int = Smasher.pile_limit_of(crew, _gear)
	assert_eq(bare, crew.pile_limit, "the data's number at the start")
	_gear.load_save({"CART": 1})
	var more: int = (_rules.cart_extra_carry[1] - _rules.cart_extra_carry[0]) * crew.pile_per_carry
	assert_eq(Smasher.pile_limit_of(crew, _gear), bare + more, "a cart adds to it")
	var hauler: int = _gear.carry(crew.carry)
	assert_eq(_gear.carry(crew.carry, 0.5), roundi(hauler * 0.5), "half for a smasher")


## Spec 08 §4 (#145): however many levels are open and however much haulers carry, all the piles
## together hold far less than is pressed unpaid for carrying (`MountainRules.most_loose`).
func test_all_piles_together_stay_well_under_what_may_lie_around() -> void:
	var tree: Dictionary = {"workshop": 1, "factory": 1}
	for id: String in ["baskets", "quick_feet"]:
		tree[id] = 3
	for id: String in ["lanterns", "pile_pickers", "paved_road", "back_racks"]:
		tree[id] = 2
	for level: int in range(0, 7):
		if level > 0:
			tree["level_%d" % level] = 1
		_gear.load_save({"CART": 2})
		GearKit.give(_gear, tree)
		assert_eq(Pit.levels_of(_gear), level + 1)
		var all: int = Smasher.pile_limit_of(Main.CREW, _gear) * Pit.levels_of(_gear)
		assert_lte(all, roundi(Main.RULES.most_loose * 0.7), "%d levels" % level)


## Spec 08 §4 (#145): a hit's 1.3 things are now one, now two, 1.3 on average.
func test_a_share_of_a_thing_comes_loose_now_and_then() -> void:
	seed(145)
	var sum: int = 0
	for i: int in 4000:
		var count: int = Smasher.roll(1.3)
		assert_between(count, 1, 2)
		sum += count
	assert_almost_eq(sum / 4000.0, 1.3, 0.04)
	assert_eq(Smasher.roll(2.0), 2)


func test_every_tree_effect_reaches_the_crew() -> void:
	_stock.diamonds = RICH
	var before: Dictionary = _effects()
	for id: StringName in [
		&"big_mallet",
		&"harder_hits",
		&"mega_hit",
		&"quick_feet",
		&"baskets",
		&"helmets",
		&"bounce_back",
		&"cheap_hires",
		&"press",
		&"strong_fist",
		&"quick_hands",
		&"shockwave",
	]:
		assert_true(_gear.tree.is_open(id) or _gear.buy_node(_gear.tree.node(id).needs[0], _stock))
		assert_true(_gear.buy_node(id, _stock), "could not buy " + id)
	var after: Dictionary = _effects()
	for key: String in before:
		assert_ne(after[key], before[key], key + " did not change")
	assert_lt(after["bonk"], before["bonk"])
	assert_lt(after["swing"], before["swing"])
	assert_gt(after["fist_most"], before["fist_most"])
	assert_gt(_gear.tree.levels_of(&"shockwave"), 0)


func test_a_shockwave_widens_the_punch() -> void:
	_stock.diamonds = RICH
	assert_true(_gear.buy_node(&"strong_fist", _stock))
	var radius: float = _gear.fist_radius()
	assert_true(_gear.buy_node(&"shockwave", _stock))
	assert_gt(_gear.fist_radius(), radius * 1.25)


## Every level that widens the circle also makes a punch take more (#146).
func test_every_wider_circle_takes_more() -> void:
	var wider: int = 0
	for node: SkillNode in Main.TREE.nodes:
		if node.effect in [&"fist", &"shockwave"]:
			wider += node.levels()
	assert_eq(_rules.fist_most.size(), wider + 1, "a number for every level, and bare hands")
	for i: int in wider:
		assert_gt(_rules.fist_most[i + 1], _rules.fist_most[i], "level %d" % (i + 1))


func test_cheaper_hires_lower_the_price() -> void:
	_stock.diamonds = RICH
	var price: int = _gear.price(Upgrades.Item.HAULER)
	assert_true(_gear.buy_node(&"helmets", _stock))
	assert_true(_gear.buy_node(&"cheap_hires", _stock))
	assert_lt(_gear.price(Upgrades.Item.HAULER), price)


func test_buying_says_so() -> void:
	watch_signals(_gear)
	_stock.diamonds = RICH
	_gear.buy(Upgrades.Item.HAULER, _stock)
	assert_signal_emit_count(_gear, "changed", 1)
	_gear.buy_node(&"quick_feet", _stock)
	assert_signal_emit_count(_gear, "changed", 2)


func test_saved_levels_come_back() -> void:
	_stock.diamonds = RICH
	assert_true(_gear.buy(Upgrades.Item.SMASHER, _stock))
	assert_true(_gear.buy(Upgrades.Item.SMASHER, _stock))
	assert_true(_gear.buy_node(&"big_mallet", _stock))
	assert_true(_gear.buy_node(&"harder_hits", _stock))
	var loaded: Upgrades = Upgrades.new(_rules, Main.TREE)
	loaded.load_save(_gear.to_save())
	assert_eq_deep(loaded.to_save(), _gear.to_save())
	assert_eq(loaded.level(Upgrades.Item.SMASHER), 2)
	assert_eq(loaded.tool_level(), 1)
	assert_eq(loaded.things_per_hit(2), _gear.things_per_hit(2))


func test_a_broken_save_is_clamped() -> void:
	_gear.load_save(
		{"SMASHER": 9999, "HAULER": 9999, "CART": 50, "NO_SUCH_THING": 3, "tree": {"press": 99}}
	)
	assert_eq(_gear.gremlins(), _rules.max_gremlins)
	assert_eq(_gear.level(Upgrades.Item.CART), _rules.cart_prices.size())
	assert_eq(_gear.tree.level(&"press"), _gear.tree.node(&"press").levels())


func test_a_save_from_before_the_tree_keeps_tools_helmets_and_fist() -> void:
	_gear.load_save({"SMASHER": 2, "HAULER": 1, "TOOL": 3, "HELMET": 2, "FIST": 1, "CART": 1})
	assert_eq(_gear.level(Upgrades.Item.SMASHER), 2)
	assert_eq(_gear.tool_level(), 1, "the big mallet; pickaxes come with the workshop")
	assert_eq(_gear.helmet_level(), 2)
	assert_eq(_gear.tree.level(&"strong_fist"), 1)
	assert_eq(_gear.level(Upgrades.Item.CART), 1, "bought carts stay")


func _effects() -> Dictionary:
	return {
		"bonk": _gear.bonk_factor(),
		"daze": _gear.daze_factor(),
		"swing": _gear.tool_time_factor(),
		"tool": _gear.tool_level(),
		"helmet": _gear.helmet_level(),
		"hit": _gear.things_per_hit(2),
		"mega": _gear.mega_chance(),
		"carry": _gear.carry(3),
		"walk": _gear.walk_factor(),
		"press": _gear.press_factor(),
		"press_level": _gear.tree.built(&"press"),
		"pull": _gear.pull_factor(),
		"fist": _gear.fist_radius(),
		"fist_most": _gear.fist_most(),
		"hire": _gear.price(Upgrades.Item.SMASHER),
	}


func test_the_workshop_opens_carts_and_brings_more_builders_once_it_stands() -> void:
	_stock.diamonds = RICH
	for id: StringName in [&"tents", &"press", &"workshop"]:
		assert_true(_gear.buy_node(id, _stock), id)
	assert_eq(_rules.builders_in(_gear.tree.era()), _rules.builders[0])
	assert_eq(_gear.tree.era(), 1, "still being built")
	assert_false(_gear.is_open(Upgrades.Item.CART))
	_gear.tree.tick(_gear.tree.node(&"workshop").build_seconds)
	assert_eq(_gear.tree.era(), 2)
	assert_eq(_rules.builders_in(_gear.tree.era()), _rules.builders[1])
	assert_true(_gear.buy(Upgrades.Item.CART, _stock))


func test_buildings_being_built_are_saved_with_their_progress() -> void:
	_stock.diamonds = RICH
	assert_true(_gear.buy_node(&"tents", _stock))
	assert_true(_gear.buy_node(&"tents", _stock))
	_gear.tree.tick(3.0)
	var loaded: Upgrades = Upgrades.new(_rules, _gear.tree.rules)
	loaded.load_save(_gear.to_save())
	assert_eq(loaded.tree.level(&"tents"), 2)
	assert_eq(loaded.tree.unbuilt(&"tents"), 2)
	assert_eq_deep(loaded.tree.progress(&"tents"), _gear.tree.progress(&"tents"))
	assert_eq_deep(loaded.to_save(), _gear.to_save())
	var old: Dictionary = _gear.to_save()
	old.erase("building")
	loaded.load_save(old)
	assert_eq(loaded.tree.built(&"tents"), 2, "a save from before building stands at once")


func test_big_gremlins_and_golems_wait_for_their_eras_and_take_room() -> void:
	_stock.diamonds = RICH
	for item: Upgrades.Item in [Upgrades.Item.BIG, Upgrades.Item.GOLEM]:
		assert_true(Upgrades.is_hire(item))
		assert_false(_gear.is_open(item))
		assert_false(_gear.buy(item, _stock))
	assert_eq(_gear.era_of(Upgrades.Item.BIG), _rules.big_gremlin_era)
	assert_eq(_gear.era_of(Upgrades.Item.GOLEM), _rules.golem_era)
	GearKit.give(_gear, {"workshop": 1})
	assert_true(_gear.buy(Upgrades.Item.BIG, _stock), "the workshop opens big gremlins")
	assert_false(_gear.buy(Upgrades.Item.GOLEM, _stock), "golems wait for the factory")
	GearKit.give(_gear, {"workshop": 1, "factory": 1})
	assert_true(_gear.buy(Upgrades.Item.GOLEM, _stock))
	assert_eq(_gear.gremlins(), _rules.start_gremlins + 2, "each takes room")
	while _gear.buy(Upgrades.Item.GOLEM, _stock):
		pass
	assert_eq(_gear.gremlins(), _gear.room(), "until the base is full")
	assert_true(_gear.is_maxed(Upgrades.Item.BIG))


func test_big_gremlins_and_golems_cost_more_each_time() -> void:
	_stock.diamonds = RICH
	GearKit.give(_gear, {"workshop": 1, "factory": 1, "tents": 3})
	for item: Upgrades.Item in [Upgrades.Item.BIG, Upgrades.Item.GOLEM]:
		var first: int = _gear.price(item)
		assert_true(_gear.buy(item, _stock))
		assert_gt(_gear.price(item), first)
	assert_eq(_gear.level(Upgrades.Item.BIG), 1)
	assert_eq(_gear.level(Upgrades.Item.GOLEM), 1)


func test_big_gremlins_and_golems_are_saved_by_name() -> void:
	_stock.diamonds = RICH
	GearKit.give(_gear, {"workshop": 1, "factory": 1, "tents": 3})
	assert_true(_gear.buy(Upgrades.Item.BIG, _stock))
	assert_true(_gear.buy(Upgrades.Item.GOLEM, _stock))
	assert_true(_gear.buy(Upgrades.Item.GOLEM, _stock))
	var saved: Dictionary = _gear.to_save()
	assert_eq(saved["BIG"], 1)
	assert_eq(saved["GOLEM"], 2)
	var loaded: Upgrades = Upgrades.new(_rules, Main.TREE)
	loaded.load_save(saved)
	assert_eq(loaded.level(Upgrades.Item.BIG), 1)
	assert_eq(loaded.level(Upgrades.Item.GOLEM), 2)
	assert_eq(loaded.gremlins(), _gear.gremlins())


func test_heavy_hitters_make_bigger_chunks() -> void:
	var bare: int = Main.CREW.big_things_per_hit
	assert_eq(_gear.big_things(bare), bare)
	GearKit.give(_gear, {"heavy_hitters": 1})
	assert_gt(_gear.big_things(bare), bare)


func test_trucks_and_diggers_wait_for_the_factory_and_levels_for_a_vehicle() -> void:
	_stock.diamonds = RICH
	for item: Upgrades.Item in Upgrades.VEHICLE_LEVELS.keys() + [Upgrades.Item.TRUCK]:
		assert_false(Upgrades.is_hire(item))
	GearKit.give(_gear, {"workshop": 1})
	assert_false(_gear.buy(Upgrades.Item.TRUCK, _stock), "trucks wait for the factory")
	GearKit.give(_gear, {"workshop": 1, "factory": 1})
	assert_true(_gear.is_open(Upgrades.Item.DIGGER), "a digger works without a truck (spec 07 §6)")
	assert_false(_gear.is_open(Upgrades.Item.TRUCK_LEVEL), "levels need a truck")
	var crew: int = _gear.gremlins()
	assert_true(_gear.buy(Upgrades.Item.TRUCK, _stock))
	assert_eq(_gear.gremlins(), crew, "a truck takes no room at the base")
	assert_true(_gear.buy(Upgrades.Item.DIGGER, _stock))
	assert_true(_gear.buy(Upgrades.Item.TRUCK_LEVEL, _stock))
	assert_true(_gear.buy(Upgrades.Item.DIGGER_LEVEL, _stock))


func test_each_truck_costs_more_up_to_a_full_convoy() -> void:
	_stock.diamonds = RICH * 100
	GearKit.give(_gear, {"workshop": 1, "factory": 1})
	var last: int = 0
	for i: int in _rules.truck_most:
		assert_gt(_gear.price(Upgrades.Item.TRUCK), last)
		last = _gear.price(Upgrades.Item.TRUCK)
		assert_true(_gear.buy(Upgrades.Item.TRUCK, _stock))
	assert_true(_gear.is_maxed(Upgrades.Item.TRUCK))
	assert_eq(_gear.price(Upgrades.Item.TRUCK), -1)


func test_every_vehicle_level_makes_them_better() -> void:
	_stock.diamonds = RICH * 100
	GearKit.give(_gear, {"workshop": 1, "factory": 1})
	assert_true(_gear.buy(Upgrades.Item.TRUCK, _stock))
	assert_true(_gear.buy(Upgrades.Item.DIGGER, _stock))
	assert_eq(
		_rules.level_name(&"truck", _gear.level(Upgrades.Item.TRUCK_LEVEL)),
		_rules.truck_level_names[0]
	)
	for level: int in _rules.truck_level_prices.size():
		var trip: float = (
			_rules.truck_bed(_gear.level(Upgrades.Item.TRUCK_LEVEL))
			* _rules.truck_speed(_gear.level(Upgrades.Item.TRUCK_LEVEL))
		)
		assert_true(_gear.buy(Upgrades.Item.TRUCK_LEVEL, _stock))
		assert_gte(
			(
				_rules.truck_bed(_gear.level(Upgrades.Item.TRUCK_LEVEL))
				* _rules.truck_speed(_gear.level(Upgrades.Item.TRUCK_LEVEL))
			),
			trip * 1.25,
			"no small upgrades"
		)
	assert_eq(_rules.level_name(&"truck", _gear.level(Upgrades.Item.TRUCK_LEVEL)), "")
	for level: int in _rules.digger_level_prices.size():
		var bucket: int = _rules.digger_bucket(_gear.level(Upgrades.Item.DIGGER_LEVEL))
		assert_true(_gear.buy(Upgrades.Item.DIGGER_LEVEL, _stock))
		assert_gte(
			_rules.digger_bucket(_gear.level(Upgrades.Item.DIGGER_LEVEL)),
			bucket * 1.25,
			"no small upgrades"
		)
	assert_true(_gear.is_maxed(Upgrades.Item.DIGGER_LEVEL))


func test_vehicles_are_saved_by_name_and_clamped() -> void:
	_gear.load_save({"TRUCK": 99, "TRUCK_LEVEL": 2, "DIGGER": 99, "DIGGER_LEVEL": 99})
	assert_eq(_gear.level(Upgrades.Item.TRUCK), _rules.truck_most)
	assert_eq(_gear.level(Upgrades.Item.TRUCK_LEVEL), 2)
	assert_eq(_gear.level(Upgrades.Item.DIGGER), _rules.digger_most)
	assert_eq(_gear.level(Upgrades.Item.DIGGER_LEVEL), _rules.digger_level_prices.size())
	assert_eq(_gear.to_save()["TRUCK"], _rules.truck_most)


func test_catapults_wait_for_the_factory_cost_more_each_and_level_up() -> void:
	_stock.diamonds = RICH * 100
	assert_false(_gear.buy(Upgrades.Item.CATAPULT, _stock), "not before the factory")
	GearKit.give(_gear, {"workshop": 1, "factory": 1})
	assert_false(_gear.is_open(Upgrades.Item.CATAPULT_LEVEL), "levels need a catapult")
	var last: int = 0
	for i: int in _rules.catapult_most:
		assert_gt(_gear.price(Upgrades.Item.CATAPULT), last)
		last = _gear.price(Upgrades.Item.CATAPULT)
		assert_true(_gear.buy(Upgrades.Item.CATAPULT, _stock))
	assert_true(_gear.is_maxed(Upgrades.Item.CATAPULT))
	var first: Dictionary = _rules.catapult_at(0)
	assert_eq(_rules.level_name(&"catapult", 0), _rules.catapult_level_names[0])
	assert_true(_gear.buy(Upgrades.Item.CATAPULT_LEVEL, _stock))
	var longer: Dictionary = _rules.catapult_at(1)
	assert_gte(longer["things"], first["things"] * 1.25, "a longer arm blasts a bigger crater")
	assert_true(_gear.buy(Upgrades.Item.CATAPULT_LEVEL, _stock))
	assert_lte(_rules.catapult_at(2)["reload"], longer["reload"] / 1.25, "a spring reloads faster")
	assert_true(_gear.is_maxed(Upgrades.Item.CATAPULT_LEVEL))
