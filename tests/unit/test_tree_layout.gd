extends GutTest
## Spec 08 §6 (#151): the skill tree's map is worked out from the data. Areas lie beside the base and
## grow outwards, nothing overlaps however many nodes there are, and new eras and areas are only data.
## A node that just opened is new until the player looked at it, and that is saved.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const RICH: int = 10_000_000
const MANY: int = 40

var _stock: Stock


func before_each() -> void:
	_stock = Stock.new()
	_stock.diamonds = RICH


func test_five_areas_with_their_own_name_colour_and_sign() -> void:
	var titles: Array[String] = []
	var colours: Dictionary[Color, bool] = {}
	for area: TreeArea in TREE.areas:
		titles.append(area.title)
		colours[area.colour] = true
		assert_has(PixelArt.TREE_ICON_NAMES, String(area.icon), area.title)
		assert_true(PixelFont.can_write(area.title))
	titles.sort()
	assert_eq_deep(titles, ["Base", "Crew", "Hauling", "Smashing", "Your fist"] as Array[String])
	assert_eq(colours.size(), 5, "no two areas look the same")


func test_the_camp_is_at_zero_and_every_node_is_on_its_own_area() -> void:
	for rules: TreeRules in [TREE, FullTree.rules(MANY)]:
		var layout: TreeLayout = TreeLayout.new(rules)
		assert_eq(layout.spot(&"camp"), Vector2.ZERO)
		for node: SkillNode in rules.nodes:
			var area: TreeArea = layout.area_of(node)
			assert_not_null(area, node.id)
			assert_eq(layout.area_at(layout.spot(node.id)), area, node.id + " stands on its patch")


func test_patches_never_touch_however_many_nodes_there_are() -> void:
	for rules: TreeRules in [TREE, FullTree.rules(MANY)]:
		_patches_keep_apart(TreeLayout.new(rules))


func test_an_area_grows_outwards_away_from_the_base() -> void:
	var now: TreeLayout = TreeLayout.new(TREE)
	var later: TreeLayout = TreeLayout.new(FullTree.rules(MANY))
	for area: TreeArea in TREE.areas:
		var grown: Vector2 = later.patch(area.id).size - now.patch(area.id).size
		assert_gt(grown.y if area.side == 0 else grown.x, 0.0, area.title + " grew")
	for node: SkillNode in TREE.nodes:
		# In an era after another one, a node is never closer to the base than where its area begins.
		var side: int = TreeLayout.new(TREE).area_of(node).side
		if side != 0:
			assert_eq(signf(later.spot(node.id).x), float(side), node.id + " stays on its side")
	for side: StringName in [&"you", &"smash"]:
		var first: String = "test_%s_0" % side
		var last: String = "test_%s_25" % side
		assert_gt(
			absf(later.spot(StringName(last)).x),
			absf(later.spot(StringName(first)).x),
			"later nodes lie further out"
		)


func test_a_new_area_is_only_data() -> void:
	var rules: TreeRules = FullTree.rules(0)
	var space: TreeArea = TreeArea.new()
	space.id = &"space"
	space.title = "Space"
	space.icon = &"eye"
	space.colour = Color.WHITE
	space.side = 1
	rules.areas.append(space)
	FullTree.fill(rules, space, MANY)
	var layout: TreeLayout = TreeLayout.new(rules)
	assert_gt(layout.patch(&"space").get_area(), 0.0)
	assert_eq(layout.area_at(layout.spot(&"test_space_7")), space)
	_patches_keep_apart(layout)


func test_a_new_era_is_only_data() -> void:
	var tree: SkillTree = SkillTree.new(FullTree.rules(MANY))
	assert_eq(TREE.eras(), 3)
	assert_eq(tree.rules.eras(), 4)
	assert_eq(tree.rules.era_name(1), "Camp")
	assert_eq(tree.rules.era_name(2), "Garage")
	assert_eq(tree.rules.era_name(3), "Factory")
	assert_eq(tree.rules.era_name(4), FullTree.ERA_FOUR_NAME)
	assert_eq(tree.rules.era_name(5), "", "there is none yet")
	tree.load_save({"workshop": 1, "factory": 1, "furnace": 1})
	assert_eq(tree.era(), 3)
	assert_true(tree.buy(FullTree.ERA_FOUR, _stock))
	tree.tick(1000.0)
	assert_eq(tree.era(), 4)
	assert_true(tree.is_open(&"test_base_0"))
	var said: PackedStringArray = ForemanTalk.lines(ForemanTalk.era_moment(4), tree)
	assert_eq(said[0], "The machine age stands! Era 4 begins.")
	assert_eq(NodeText.value(tree.node(FullTree.ERA_FOUR), 1), "era 4: Machine age")


func test_what_a_purchase_opens_is_new_until_it_is_looked_at() -> void:
	var tree: SkillTree = SkillTree.new(TREE)
	watch_signals(tree)
	assert_true(tree.fresh.is_empty(), "nothing is new at the start")
	assert_true(tree.buy(&"helmets", _stock))
	assert_eq_deep(tree.fresh.keys(), [&"bounce_back", &"cheap_hires"] as Array[StringName])
	assert_signal_emit_count(tree, "opened", 2)
	tree.look_at(&"bounce_back")
	assert_eq_deep(tree.fresh.keys(), [&"cheap_hires"] as Array[StringName])
	assert_true(tree.buy(&"cheap_hires", _stock))
	assert_true(tree.fresh.is_empty(), "bought: it was looked at")
	assert_true(tree.buy(&"helmets", _stock))
	assert_signal_emit_count(tree, "opened", 2, "a second level opens nothing")


func test_a_new_era_makes_its_nodes_new_once_its_building_stands() -> void:
	var tree: SkillTree = SkillTree.new(TREE)
	tree.load_save({"press": 1, "tents": 1, "harder_hits": 1, "big_mallet": 1})
	assert_true(tree.fresh.is_empty(), "a loaded game opens nothing")
	assert_true(tree.buy(&"workshop", _stock))
	assert_false(tree.fresh.has(&"pickaxe"), "not before the garage stands")
	tree.tick(1000.0)
	assert_true(tree.fresh.has(&"pickaxe"))
	assert_true(tree.fresh.has(&"bunk_huts"))
	assert_false(tree.fresh.has(&"lanterns"), "its neighbour is not bought")


func test_what_is_new_survives_saving_and_an_old_save_has_nothing_new() -> void:
	var gear: Upgrades = Upgrades.new(Main.SHOP, TREE)
	assert_true(gear.buy_node(&"helmets", _stock))
	gear.tree.look_at(&"bounce_back")
	var saved: Dictionary = gear.to_save()
	var again: Upgrades = Upgrades.new(Main.SHOP, TREE)
	again.load_save(saved)
	assert_eq_deep(again.tree.fresh, gear.tree.fresh)
	assert_eq_deep(again.to_save(), saved)
	saved.erase("tree_new")
	again.load_save(saved)
	assert_true(again.tree.fresh.is_empty(), "a save from before the marks")
	saved["tree_new"] = PackedStringArray(["no_such_node", "helmets", "drill", "cheap_hires"])
	again.load_save(saved)
	assert_eq_deep(again.tree.fresh.keys(), [&"cheap_hires"] as Array[StringName])


func _patches_keep_apart(layout: TreeLayout) -> void:
	var areas: Array[TreeArea] = layout.rules.areas
	for i: int in areas.size():
		for j: int in i:
			var here: Rect2 = layout.patch(areas[i].id)
			var there: Rect2 = layout.patch(areas[j].id)
			assert_false(
				here.grow(1.0).intersects(there),
				"%s runs into %s" % [areas[i].title, areas[j].title]
			)
