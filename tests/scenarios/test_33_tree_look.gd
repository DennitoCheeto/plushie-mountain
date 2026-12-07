extends GutTest
## Spec 06 §8 (#94): the tree's icons and milestone nodes. Every node shows a pixel icon of what it
## gives; eras, levels, ladders, the lift and belts are milestone nodes, twice as big, gold framed,
## with a picture of what they open, and hovering one lists everything it opens; a node that can be
## bought right now pulses; a locked silhouette still says which era opens it.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	# GUT's own output panel covers the right of the screen and would catch the mouse there.
	_gut_layer(false)
	await wait_physics_frames(2)


func after_each() -> void:
	_gut_layer(true)


func test_every_node_shows_a_pixel_icon_of_what_it_gives() -> void:
	var map: TreeMap = await _open_tree()
	var icons: Dictionary[int, StringName] = {}
	for id: StringName in _main.upgrades.tree.ids():
		var look: TreeMap.NodeLook = map.look_of(id)
		assert_gte(look.icon, 0, "%s shows an icon" % id)
		if look.big:
			continue
		var effect: StringName = _main.upgrades.tree.node(id).effect
		# Nodes that do different things look different.
		if icons.has(look.icon):
			assert_eq(_main.upgrades.tree.node(icons[look.icon]).effect, effect, id)
		icons[look.icon] = id


func test_big_unlocks_are_twice_as_big_gold_framed_milestones_with_a_picture() -> void:
	var map: TreeMap = await _open_tree()
	for id: StringName in [&"workshop", &"factory", &"level_1", &"ladders", &"lift", &"belt"]:
		var look: TreeMap.NodeLook = map.look_of(id)
		assert_true(look.big, "%s is a milestone" % id)
		assert_eq(look.sheet, PixelArt.MILESTONES, "%s shows a picture of what it opens" % id)
		assert_gte(map.radius_of(id), map.radius_of(&"tents") * 2.0, "%s is twice as big" % id)
	assert_eq(PixelArt.MILESTONE_NAMES[map.look_of(&"workshop").icon], "bear", "the garage: a bear")
	assert_eq(
		PixelArt.MILESTONE_NAMES[map.look_of(&"factory").icon], "golem", "the factory: a golem"
	)
	assert_false(map.look_of(&"big_mallet").big, "an ordinary node stays small")
	# A milestone is as easy to hit as it is big.
	map.look_at_node(&"workshop")
	var edge: Vector2 = map.spot_of(&"workshop") + Vector2(map.radius_of(&"tents") * 1.8, 0)
	assert_eq(map.node_at(edge), &"workshop")


func test_hovering_a_milestone_lists_everything_it_opens() -> void:
	var map: TreeMap = await _open_tree()
	await _hover(map, &"workshop")
	assert_eq(map.listed(), &"workshop", "the list shows for the garage")
	var list: String = "\n".join(map.opens_list(&"workshop"))
	assert_string_contains(list, "Opens bears, carts, the lift and belts")
	for id: StringName in [&"bunk_huts", &"pickaxe", &"lift", &"belt", &"factory"]:
		assert_string_contains(list, _main.upgrades.tree.node(id).title)
	await _hover(map, &"level_1")
	list = "\n".join(map.opens_list(&"level_1"))
	assert_string_contains(list, "Level 2")
	assert_string_contains(list, "More ladders")
	await _hover(map, &"big_mallet")
	assert_eq(map.listed(), &"", "an ordinary node has no list")


func test_a_node_that_can_be_bought_now_pulses_and_others_do_not() -> void:
	var map: TreeMap = await _open_tree()
	var price: int = _main.upgrades.tree.price(&"tents")
	_give(price - _main.stock.diamonds - 1)
	assert_false(map.look_of(&"tents").pulsing, "one diamond short: still")
	_give(1)
	assert_true(map.look_of(&"tents").pulsing, "enough diamonds: it pulses")
	assert_false(map.look_of(&"harder_hits").pulsing, "not open yet: still")
	assert_false(map.look_of(&"pickaxe").pulsing, "a later era: still")


func test_locked_nodes_are_silhouettes_that_say_which_era_opens_them() -> void:
	var map: TreeMap = await _open_tree()
	var pickaxe: TreeMap.NodeLook = map.look_of(&"pickaxe")
	assert_true(pickaxe.silhouette, "the pickaxe is a silhouette")
	assert_eq(pickaxe.under, "era 2")
	var factory: TreeMap.NodeLook = map.look_of(&"factory")
	assert_true(factory.silhouette)
	assert_eq(factory.under, "era 2")
	assert_eq(map.look_of(&"drill").under, "era 3")
	assert_false(map.look_of(&"tents").silhouette, "an open node shows its icon in colour")
	_main.upgrades.tree.load_save({"workshop": 1, "big_mallet": 1, "harder_hits": 1})
	assert_false(map.look_of(&"pickaxe").silhouette, "the garage stands: the pickaxe shows")
	assert_ne(map.look_of(&"pickaxe").under, "era 2")


func _open_tree() -> TreeMap:
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(2)
	return _main.menus.tree_map


func _give(diamonds: int) -> void:
	_main.stock.diamonds += diamonds
	_main.menus.refresh()


func _hover(map: TreeMap, id: StringName) -> void:
	map.look_at_node(id)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = map.get_global_rect().position + map.spot_of(id)
	move.global_position = move.position
	get_viewport().push_input(move, true)
	await wait_process_frames(1)


func _gut_layer(shown: bool) -> void:
	var layer: CanvasLayer = get_tree().root.get_node_or_null(^"GutRunner/GutLayer")
	if layer != null:
		layer.visible = shown
