extends GutTest
## Spec 04 §6: the skill tree. Five branches out of the camp; buying a node opens its neighbours;
## every level is a real step; the data itself is checked too.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const RICH: int = 10_000_000
## No small upgrades: every level changes its factor by at least this much.
const SMALLEST_STEP: float = 1.25
## The digging and carrying upgrades take smaller steps, so that the game still lasts about three hours
## with full belts (spec 08c §7, decided by the PO 2026-12-27).
const SMALLER_STEP: float = 1.08
const SMALLER: Array[StringName] = [
	&"harder_hits", &"chunk_hits", &"jackhammers", &"drill", &"baskets", &"pile_pickers"
]

var _tree: SkillTree
var _stock: Stock


func before_each() -> void:
	_tree = SkillTree.new(TREE)
	_stock = Stock.new()
	_stock.diamonds = RICH


func test_the_data_is_sound() -> void:
	var ids: Dictionary[StringName, bool] = {}
	var areas: Array = TREE.areas.map(func(area: TreeArea) -> StringName: return area.id)
	for node: SkillNode in TREE.nodes:
		assert_false(ids.has(node.id), "two nodes are called " + node.id)
		ids[node.id] = true
		assert_true(node.branch == SkillNode.START or node.branch in areas, node.id)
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
				var least: float = SMALLER_STEP if node.id in SMALLER else SMALLEST_STEP
				assert_gte(step, least - 0.001, "%s: %s after %s" % [node.id, value, last])
			else:
				assert_gt(value, last, node.id)
			last = value


func test_factors_multiply_and_bonuses_add_up() -> void:
	assert_eq(_tree.factor(&"walk"), 1.0)
	assert_eq(_tree.factor(&"carry"), 1.0)
	_tree.buy(&"quick_feet", _stock)
	_tree.buy(&"quick_feet", _stock)
	assert_eq(_tree.factor(&"walk"), _tree.node(&"quick_feet").values[1])
	_tree.buy(&"baskets", _stock)
	assert_eq(_tree.factor(&"carry"), _tree.node(&"baskets").values[0])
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


func test_a_building_works_only_once_it_stands() -> void:
	assert_true(_tree.buy(&"tents", _stock))
	assert_eq(_tree.level(&"tents"), 1, "bought")
	assert_eq(_tree.built(&"tents"), 0, "but still being put up")
	assert_eq(_tree.bonus(&"room"), 0.0)
	assert_true(_tree.is_open(&"press"), "its neighbours open at once")
	var seconds: float = _tree.node(&"tents").build_seconds
	assert_between(seconds, 10.0, 30.0, "spec 04 §3: 10-30 seconds")
	var finished: Array[StringName] = []
	_tree.finished.connect(func(id: StringName) -> void: finished.append(id))
	_tree.tick(seconds / 2.0)
	assert_almost_eq(_tree.progress(&"tents")[0], 0.5, 0.001)
	assert_almost_eq(_tree.seconds_left(&"tents"), seconds / 2.0, 0.001)
	_tree.tick(seconds / 2.0)
	assert_eq(finished, [&"tents"] as Array[StringName])
	assert_eq(_tree.built(&"tents"), 1)
	assert_eq(_tree.bonus(&"room"), _tree.node(&"tents").values[0])
	assert_false(_tree.is_building())


func test_the_workshop_opens_the_next_tier_in_every_branch_once_it_stands() -> void:
	for id: StringName in [&"tents", &"press", &"big_mallet", &"harder_hits", &"quick_feet"]:
		assert_true(_tree.buy(id, _stock), id)
	for id: StringName in [&"baskets", &"helmets", &"bounce_back", &"cheap_hires"]:
		assert_true(_tree.buy(id, _stock), id)
	for id: StringName in [&"strong_fist", &"shockwave"]:
		assert_true(_tree.buy(id, _stock), id)
	var era_two: Array[StringName] = []
	for id: StringName in _tree.ids():
		if _tree.node(id).era == 2:
			era_two.append(id)
			assert_false(_tree.is_open(id), id + " is closed in era 1")
	assert_true(_tree.buy(&"workshop", _stock))
	assert_true(_tree.node(&"workshop").is_building())
	_tree.tick(_tree.node(&"workshop").build_seconds - 1.0)
	assert_eq(_tree.era(), 1, "not before it stands")
	_tree.tick(1.0)
	assert_eq(_tree.era(), 2)
	var branches: Dictionary[StringName, bool] = {}
	for id: StringName in era_two:
		if _tree.is_open(id):
			branches[_tree.node(id).branch] = true
	assert_eq(branches.size(), 5, "a new tier opened in every branch: %s" % [branches.keys()])


func test_buildings_go_up_side_by_side_and_quick_builders_are_quicker() -> void:
	_tree.load_save({"workshop": 1, "bunk_huts": 1, "sorting_table": 1})
	assert_eq(_tree.era(), 2)
	assert_true(_tree.buy(&"tents", _stock))
	assert_true(_tree.buy(&"tents", _stock))
	assert_eq(_tree.unbuilt(&"tents"), 2)
	_tree.tick(_tree.node(&"tents").build_seconds)
	assert_eq(_tree.built(&"tents"), 2, "both went up at the same time")
	assert_true(_tree.buy(&"quick_builders", _stock))
	assert_true(_tree.buy(&"tents", _stock))
	var quick: float = _tree.node(&"quick_builders").values[0]
	assert_almost_eq(_tree.seconds_left(&"tents"), _tree.node(&"tents").build_seconds * quick, 0.01)
	_tree.tick(_tree.node(&"tents").build_seconds * quick)
	assert_eq(_tree.built(&"tents"), 3)


func test_saved_jobs_are_checked() -> void:
	_tree.buy(&"tents", _stock)
	_tree.tick(2.0)
	var loaded: SkillTree = SkillTree.new(TREE)
	loaded.load_save(_tree.to_save())
	loaded.load_jobs(
		_tree.jobs_to_save() + [["no_such_node", 3.0], ["press", 1.0], ["tents", 1.0], 7]
	)
	assert_eq(loaded.unbuilt(&"tents"), 1, "no more jobs than bought levels")
	assert_eq_deep(loaded.jobs_to_save(), _tree.jobs_to_save())


## #65: what the tree works out is kept (every gremlin asks every frame), so it must be worked out
## again whenever a level is bought, a building stands, or levels and jobs are loaded.
func test_what_the_tree_works_out_follows_every_change() -> void:
	assert_eq(_tree.factor(&"walk"), 1.0)
	assert_eq(_tree.levels_of(&"walk"), 0)
	_tree.buy(&"quick_feet", _stock)
	assert_eq(_tree.factor(&"walk"), _tree.node(&"quick_feet").values[0], "bought")
	assert_eq(_tree.levels_of(&"walk"), 1, "bought")
	_tree.buy(&"tents", _stock)
	assert_eq(_tree.bonus(&"room"), 0.0)
	_tree.tick(_tree.node(&"tents").build_seconds)
	assert_eq(_tree.bonus(&"room"), _tree.node(&"tents").values[0], "the building stands")
	var saved: Dictionary = _tree.to_save()
	var loaded: SkillTree = SkillTree.new(TREE)
	assert_eq(loaded.bonus(&"room"), 0.0)
	loaded.load_save(saved)
	assert_eq(loaded.bonus(&"room"), _tree.bonus(&"room"), "levels loaded")
	loaded.load_jobs([["tents", 1.0]])
	assert_eq(loaded.bonus(&"room"), 0.0, "loaded as still being put up")
	loaded.set_level(&"quick_feet", 0)
	assert_eq(loaded.factor(&"walk"), 1.0, "a level set directly")


## Spec 06 §8: every node has a picture; big steps have a picture of what they open.
func test_every_node_has_an_icon_and_every_big_step_a_picture_of_what_it_opens() -> void:
	for node: SkillNode in TREE.nodes:
		var names: PackedStringArray = (
			PixelArt.MILESTONE_NAMES if node.is_milestone() else PixelArt.TREE_ICON_NAMES
		)
		assert_has(names, String(node.icon), node.id + " has a picture")


## Spec 06 §8: the eras are milestone nodes (bears, golems and vehicles come with them); the small
## steps on the way are not.
func test_eras_are_milestones() -> void:
	for node: SkillNode in TREE.nodes:
		if node.effect == &"era":
			assert_true(node.is_milestone(), node.id + " is a milestone")
			assert_false(node.era_name.is_empty(), node.id + " names its era")
	for id: StringName in [&"workshop", &"factory", &"drill"]:
		assert_true(_tree.node(id).is_milestone(), id)
	for id: StringName in [&"big_mallet", &"quick_feet", &"tents"]:
		assert_false(_tree.node(id).is_milestone(), id)


## Spec 08 §5 (#148): the shaft, the lift, the belts and the pipe are levelled in the Machines menu.
func test_the_machines_are_not_in_the_tree_any_more() -> void:
	for id: StringName in Machines.OLD_NODES:
		assert_null(_tree.node(id), id)


func test_a_node_opens_its_neighbours_and_an_era_every_node_of_the_next_era() -> void:
	var after_hits: Array[StringName] = _tree.opened_by(&"harder_hits")
	assert_has(after_hits, &"mega_hit")
	assert_has(after_hits, &"pickaxe")
	assert_does_not_have(after_hits, &"chunk_hits")
	var after_garage: Array[StringName] = _tree.opened_by(&"workshop")
	for node: SkillNode in TREE.nodes:
		if node.era == 2:
			assert_has(after_garage, node.id, "the garage opens " + node.id)
		elif not &"workshop" in node.needs:
			assert_does_not_have(after_garage, node.id)
	assert_eq(
		_tree.opened_by(&"power_naps"), [] as Array[StringName], "the last node opens nothing"
	)
