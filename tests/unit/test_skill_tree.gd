extends GutTest
## Spec 04 §6: the skill tree. Five branches out of the camp; buying a node opens its neighbours;
## every level is a real step; the data itself is checked too.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const RICH: int = 10_000_000
## No small upgrades: every level changes its factor by at least this much.
const SMALLEST_STEP: float = 1.25

var _tree: SkillTree
var _stock: Stock


func before_each() -> void:
	_tree = SkillTree.new(TREE)
	_stock = Stock.new()
	_stock.diamonds = RICH


func test_the_data_is_sound() -> void:
	var ids: Dictionary[StringName, bool] = {}
	for node: SkillNode in TREE.nodes:
		assert_false(ids.has(node.id), "two nodes are called " + node.id)
		ids[node.id] = true
		assert_has(SkillNode.BRANCHES, node.branch, node.id)
		assert_true(node.effect in SkillNode.FACTORS or node.effect in SkillNode.BONUSES, node.id)
		assert_eq(node.values.size(), node.levels(), node.id + ": a value for every level")
		assert_false(node.title.is_empty(), node.id)
		assert_false(node.hint.is_empty(), node.id)
		for need: StringName in node.needs:
			assert_not_null(_tree.node(need), node.id + " needs a node that does not exist")
		if node.branch != &"start":
			assert_gt(node.levels(), 0, node.id + " can be bought")
			assert_lte(node.levels(), 5, node.id + ": up to 5 levels")
			assert_false(node.needs.is_empty(), node.id + " hangs on the tree")


func test_five_branches_go_out_from_the_camp() -> void:
	var branches: Dictionary[StringName, bool] = {}
	for id: StringName in _tree.ids():
		var node: SkillNode = _tree.node(id)
		if node.needs.has(&"camp"):
			branches[node.branch] = true
	assert_eq_deep(branches.keys(), [&"base", &"smash", &"haul", &"crew", &"you"])
	assert_eq(_tree.node(&"camp").spot, Vector2.ZERO, "the camp is in the middle")


func test_at_the_start_only_the_camps_neighbours_are_open() -> void:
	assert_true(_tree.is_bought(&"camp"))
	for id: StringName in _tree.ids():
		var node: SkillNode = _tree.node(id)
		if node.branch == &"start":
			continue
		assert_false(_tree.is_bought(id))
		assert_eq(_tree.is_open(id), node.needs.has(&"camp"), id)
		var seen: SkillTree.Seen = (
			SkillTree.Seen.OPEN if node.needs.has(&"camp") else SkillTree.Seen.SILHOUETTE
		)
		assert_eq(_tree.seen(id), seen, id)
		assert_eq(_tree.price(id), node.prices[0], id + " shows its price")


func test_buying_a_node_opens_its_neighbours() -> void:
	assert_false(_tree.is_open(&"harder_hits"))
	assert_false(_tree.buy(&"harder_hits", _stock), "not open yet")
	assert_true(_tree.buy(&"big_mallet", _stock))
	assert_eq(_tree.seen(&"big_mallet"), SkillTree.Seen.BOUGHT)
	assert_true(_tree.is_open(&"harder_hits"))
	assert_false(_tree.is_open(&"mega_hit"), "only the next one")


func test_a_level_costs_its_price_and_the_last_level_is_the_end() -> void:
	var node: SkillNode = _tree.node(&"helmets")
	for level: int in node.levels():
		var before: int = _stock.diamonds
		assert_eq(_tree.price(&"helmets"), node.prices[level])
		assert_true(_tree.buy(&"helmets", _stock))
		assert_eq(_stock.diamonds, before - node.prices[level])
		assert_eq(_tree.level(&"helmets"), level + 1)
	assert_true(_tree.is_maxed(&"helmets"))
	assert_eq(_tree.price(&"helmets"), -1)
	assert_false(_tree.buy(&"helmets", _stock))


func test_without_enough_diamonds_nothing_changes() -> void:
	_stock.diamonds = _tree.price(&"quick_feet") - 1
	assert_false(_tree.buy(&"quick_feet", _stock))
	assert_eq(_tree.level(&"quick_feet"), 0)
	assert_eq(_stock.diamonds, _tree.price(&"quick_feet") - 1)


func test_every_level_is_a_real_step() -> void:
	for node: SkillNode in TREE.nodes:
		var last: float = 1.0 if node.is_factor() else 0.0
		for value: float in node.values:
			if node.is_factor():
				var step: float = value / last if value > last else last / value
				assert_gte(step, SMALLEST_STEP - 0.001, "%s: %s after %s" % [node.id, value, last])
			else:
				assert_gt(value, last, node.id)
			last = value


func test_factors_multiply_and_bonuses_add_up() -> void:
	assert_eq(_tree.factor(&"walk"), 1.0)
	assert_eq(_tree.bonus(&"carry"), 0.0)
	_tree.buy(&"quick_feet", _stock)
	_tree.buy(&"quick_feet", _stock)
	assert_eq(_tree.factor(&"walk"), _tree.node(&"quick_feet").values[1])
	_tree.buy(&"baskets", _stock)
	assert_eq(_tree.bonus(&"carry"), _tree.node(&"baskets").values[0])
	assert_eq(_tree.levels_of(&"walk"), 2)


func test_later_eras_stay_closed() -> void:
	var rules: TreeRules = TREE.duplicate(true)
	var workshop_node: SkillNode = SkillNode.new()
	workshop_node.id = &"pickaxe"
	workshop_node.branch = &"smash"
	workshop_node.era = 2
	workshop_node.needs = [&"camp"]
	workshop_node.prices = [1]
	workshop_node.values = [0.5]
	workshop_node.effect = &"tool"
	rules.nodes.append(workshop_node)
	var tree: SkillTree = SkillTree.new(rules)
	assert_eq(tree.era(), 1)
	assert_false(tree.is_open(&"pickaxe"))
	assert_false(tree.buy(&"pickaxe", _stock))


func test_saved_levels_come_back_and_unknown_nodes_are_skipped() -> void:
	_tree.buy(&"tents", _stock)
	_tree.buy(&"tents", _stock)
	_tree.buy(&"press", _stock)
	var loaded: SkillTree = SkillTree.new(TREE)
	var saved: Dictionary = _tree.to_save()
	saved["no_such_node"] = 3
	loaded.load_save(saved)
	assert_eq(loaded.level(&"tents"), 2)
	assert_eq(loaded.level(&"press"), 1)
	assert_eq_deep(loaded.to_save(), _tree.to_save())
