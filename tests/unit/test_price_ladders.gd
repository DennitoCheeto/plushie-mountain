extends GutTest
## Spec 08d §4, §5 (#242): every upgrade has its own price ladder, the next level 2 to 5 times the
## last, and a smasher costs at most 3 haulers at the same count.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MACHINES: MachineRules = preload("res://data/machines.tres")
## Three figures count, so a factor may be off by a hair.
const LEAST: float = 1.99
const MOST: float = 5.01


func test_every_tree_node_has_its_own_ladder() -> void:
	for node: SkillNode in TREE.nodes:
		_assert_ladder(String(node.id), node.prices)


func test_every_machine_has_its_own_ladder() -> void:
	for machine: Machine in MACHINES.machines:
		var prices: Array[int] = []
		for step: MachineStep in machine.steps:
			prices.append(step.price)
		_assert_ladder(String(machine.id), prices)


func test_every_vehicle_upgrade_has_its_own_ladder() -> void:
	_assert_ladder("cart", SHOP.cart_prices)
	_assert_ladder("truck levels", SHOP.truck_level_prices)
	_assert_ladder("digger levels", SHOP.digger_level_prices)
	_assert_ladder("catapult levels", SHOP.catapult_level_prices)


func test_further_vehicles_and_big_hires_cost_at_most_five_times_the_last() -> void:
	var curves: Dictionary[String, Array] = {
		"big gremlin": [SHOP.big_gremlin_price] + Array(SHOP.big_gremlin_curve),
		"golem": [SHOP.golem_price] + Array(SHOP.golem_curve),
		"truck": [SHOP.truck_price] + Array(SHOP.truck_curve),
		"digger": [SHOP.digger_price] + Array(SHOP.digger_curve),
		"catapult": [SHOP.catapult_price] + Array(SHOP.catapult_curve),
	}
	for what: String in curves:
		var prices: Array = curves[what]
		for i: int in range(1, prices.size()):
			var factor: float = float(prices[i]) / prices[i - 1]
			assert_between(factor, 0.99, MOST, "%s %d: %s" % [what, i + 1, prices])


func test_a_smasher_costs_at_most_three_haulers_at_the_same_count() -> void:
	var smashers: Array[int] = [SHOP.smasher_price]
	smashers.append_array(SHOP.smasher_curve)
	var haulers: Array[int] = [SHOP.hauler_price]
	haulers.append_array(SHOP.hauler_curve)
	assert_eq(smashers.size(), haulers.size())
	for i: int in mini(smashers.size(), haulers.size()):
		assert_lte(smashers[i], 3 * haulers[i], "the %d. of each" % (i + 1))


func test_hire_prices_never_jump() -> void:
	var haulers: Array[int] = [SHOP.hauler_price]
	haulers.append_array(SHOP.hauler_curve)
	# The first few are tiny numbers, where one diamond more is a big step.
	for i: int in range(6, haulers.size()):
		assert_lte(haulers[i], haulers[i - 1] * 1.25, "the %d. hauler" % (i + 1))
		assert_gte(haulers[i], haulers[i - 1], "the %d. hauler" % (i + 1))


func _assert_ladder(what: String, prices: Array) -> void:
	for i: int in range(1, prices.size()):
		var factor: float = float(prices[i]) / prices[i - 1]
		assert_between(factor, LEAST, MOST, "%s level %d: %s" % [what, i + 1, prices])
