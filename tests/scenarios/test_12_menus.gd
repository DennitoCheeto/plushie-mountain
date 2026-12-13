extends GutTest
## Spec 04 (#48): the Crew, Skill tree and Vehicles menus open with their buttons and keys while the
## game keeps running; the skill tree has five branches, buying a node opens its neighbours, locked
## nodes show their price; every node and every level visibly changes the game; a price that cannot
## be paid yet says how long until it can.

const RICH: int = 10_000_000
const SHORT_ROAD_HOME: float = 90.0

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	# GUT's own output panel covers the right of the screen and would catch the mouse there.
	_gut_layer(false)
	await wait_physics_frames(2)


func after_each() -> void:
	_gut_layer(true)


func test_the_shop_panel_is_gone_and_three_buttons_wait_in_the_top_right_corner() -> void:
	assert_eq(_main.find_children("", "ShopPanel", true, false).size(), 0)
	var bar: Dictionary[Menus.Page, Button] = _main.menus.bar_buttons
	assert_eq(bar.size(), 3)
	for page: Menus.Page in bar:
		var button: Button = bar[page]
		assert_true(button.is_visible_in_tree())
		assert_lt(button.get_global_rect().end.y, Main.SCREEN.y * 0.1, "along the top")
		assert_gt(button.get_global_rect().position.x, Main.SCREEN.x * 0.5, "on the right")
		assert_not_null(button.icon, "with an icon")
	assert_string_contains(bar[Menus.Page.CREW].text, "Crew")
	assert_string_contains(bar[Menus.Page.TREE].text, "Tree")
	assert_string_contains(bar[Menus.Page.VEHICLES].text, "Vehicles")
	assert_false(_main.menus.window.visible, "no menu is open at the start")


func test_the_buttons_open_and_close_their_menus() -> void:
	for page: Menus.Page in [Menus.Page.CREW, Menus.Page.TREE, Menus.Page.VEHICLES]:
		await _click_control(_main.menus.bar_buttons[page])
		assert_eq(_main.menus.page, page)
		assert_true(_main.menus.window.visible)
		assert_true(_main.menus.pages[page].is_visible_in_tree())
		assert_eq(_main.menus.title_label.text, Menus.TITLES[page])
	await _click_control(_main.menus.bar_buttons[Menus.Page.VEHICLES])
	assert_false(_main.menus.window.visible, "a second click closes it")
	await _click_control(_main.menus.bar_buttons[Menus.Page.CREW])
	await wait_process_frames(2)
	await _click_control(_main.menus.close_button)
	assert_false(_main.menus.is_open())


func test_the_keys_open_and_close_the_menus_and_esc_closes_without_quitting() -> void:
	_key(KEY_C)
	assert_eq(_main.menus.page, Menus.Page.CREW)
	_key(KEY_T)
	assert_eq(_main.menus.page, Menus.Page.TREE, "another key switches")
	_key(KEY_T)
	assert_false(_main.menus.is_open())
	_key(KEY_V)
	assert_eq(_main.menus.page, Menus.Page.VEHICLES)
	_key(KEY_ESCAPE)
	assert_false(_main.menus.is_open())
	assert_true(_main.is_inside_tree(), "Esc only closed the menu")


func test_the_game_keeps_running_behind_a_menu() -> void:
	_key(KEY_T)
	var removed: int = _main.mountain.grid.removed_count
	var dug: Callable = func() -> bool: return _main.mountain.grid.removed_count > removed + 4
	assert_true(await wait_until(dug, 30.0), "the smasher stopped while the menu was open")
	var arrived: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(arrived, 90.0), "the hauler stopped while the menu was open")
	assert_true(_main.menus.is_open())


func test_a_click_on_a_menu_does_not_reach_the_mountain() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_key(KEY_C)
	await wait_process_frames(2)
	var on_card: Vector2 = _main.menus.crew_cards[&"golem"].get_global_rect().get_center()
	await _move_to(on_card)
	var under: Control = get_viewport().gui_get_hovered_control()
	assert_not_null(under, "nothing of the menu under the mouse")
	assert_true(_main.menus.window.is_ancestor_of(under), "the menu window catches the mouse")
	# A control that passes the click on hands it to its parent, up to one that keeps it.
	var keeper: Control = under
	while keeper.mouse_filter == Control.MOUSE_FILTER_PASS and keeper != _main.menus.window:
		keeper = keeper.get_parent_control()
	assert_eq(keeper.mouse_filter, Control.MOUSE_FILTER_STOP, "and keeps the click")
	await _press_at(on_card, true)
	assert_false(_main.hands.holding, "the click went to the menu")
	await _press_at(on_card, false)
	# Without the menu nothing of the interface is there: the mountain gets the click.
	_key(KEY_C)
	await _move_to(on_card + Vector2(1, 0))
	under = get_viewport().gui_get_hovered_control()
	assert_true(under == null or not _main.menus.is_ancestor_of(under))


func test_the_tree_opens_neighbours_and_locked_nodes_show_their_price() -> void:
	var map: TreeMap = await _open_tree()
	var tree: SkillTree = _main.upgrades.tree
	assert_eq(tree.seen(&"harder_hits"), SkillTree.Seen.SILHOUETTE)
	assert_gt(tree.price(&"harder_hits"), 0, "a locked node has its price")
	await _hover(map, &"harder_hits")
	assert_string_contains(
		map.box_text(&"harder_hits"), "%s diamonds" % Short.number(tree.price(&"harder_hits"))
	)
	assert_string_contains(map.box_text(&"harder_hits"), "first buy Big mallets")
	_give(RICH)
	await _click_node(map, &"harder_hits")
	assert_eq(tree.level(&"harder_hits"), 0, "a locked node cannot be bought")
	await _click_node(map, &"big_mallet")
	assert_eq(tree.seen(&"big_mallet"), SkillTree.Seen.BOUGHT)
	assert_eq(tree.seen(&"harder_hits"), SkillTree.Seen.OPEN, "its neighbour opened")
	await _click_node(map, &"harder_hits")
	assert_eq(tree.level(&"harder_hits"), 1)


func test_dragging_moves_the_tree_map() -> void:
	var map: TreeMap = await _open_tree()
	var start: Vector2 = map.offset
	var from: Vector2 = map.get_global_rect().position + Vector2(40, 40)
	await _press_at(from, true)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = from + Vector2(-150, 60)
	move.global_position = move.position
	move.relative = Vector2(-150, 60)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(move, true)
	await wait_process_frames(1)
	await _press_at(from + Vector2(-150, 60), false)
	assert_eq(map.offset, start + Vector2(-150, 60))


func test_an_unaffordable_price_says_how_long_until_it_can_be_paid() -> void:
	# Two diamonds a second for the last 10 seconds: 19 more take about 10 s.
	for second: int in 10:
		_main.income.add(2)
		_main.income.tick(1.0)
	var price: int = _main.upgrades.price(Upgrades.Item.HAULER)
	_main.stock.diamonds = price - 19
	_key(KEY_C)
	await wait_process_frames(1)
	var card: Card = _main.menus.crew_cards[&"hauler"]
	assert_true(card.buy_button.disabled)
	assert_eq(card.wait_label.text, "Affordable in 10 s")
	_key(KEY_T)
	await _hover(_main.menus.tree_map, &"tents")
	var missing: int = _main.upgrades.tree.price(&"tents") - _main.stock.diamonds
	assert_string_contains(_main.menus.tree_map.box_text(&"tents"), _main.income.wait_text(missing))


func test_a_red_badge_says_how_much_can_be_bought() -> void:
	_main.menus.refresh()
	var badges: Dictionary[Menus.Page, Label] = _main.menus.bar_badges
	assert_false(badges[Menus.Page.TREE].visible, "nothing to buy, no badge")
	_give(RICH)
	assert_true(badges[Menus.Page.TREE].is_visible_in_tree())
	assert_eq(badges[Menus.Page.TREE].text, "5")
	assert_eq(badges[Menus.Page.CREW].text, "2")
	assert_false(badges[Menus.Page.VEHICLES].visible)
	var button: Rect2 = _main.menus.bar_buttons[Menus.Page.CREW].get_global_rect()
	var badge: Rect2 = badges[Menus.Page.CREW].get_global_rect()
	assert_gt(badge.end.x, button.end.x, "it sticks out of the top right corner")
	assert_lt(badge.position.y, button.position.y)


func test_kinds_and_vehicles_of_later_eras_are_dark_silhouettes() -> void:
	_key(KEY_C)
	await wait_process_frames(1)
	assert_true(_main.menus.crew_cards[&"smasher"].picture.lit)
	for kind: StringName in [&"big_gremlin", &"golem"]:
		var card: Card = _main.menus.crew_cards[kind]
		assert_false(card.picture.lit, kind)
		assert_false(card.buy_button.visible, kind)
	assert_eq(_main.menus.crew_cards[&"big_gremlin"].wait_label.text, "Opens in era 2: Garage")
	assert_eq(_main.menus.crew_cards[&"golem"].wait_label.text, "Opens in era 3: Factory")
	_key(KEY_V)
	await wait_process_frames(1)
	for kind: StringName in _main.menus.vehicle_cards:
		assert_false(_main.menus.vehicle_cards[kind].picture.lit, kind)


func test_every_node_and_every_level_visibly_changes_the_game() -> void:
	_give(RICH)
	var tree: SkillTree = _main.upgrades.tree
	var bought: int = 0
	var next: Array[StringName] = tree.next_ids()
	while not next.is_empty():
		var id: StringName = next[0]
		var before: Dictionary = _seen()
		assert_true(_main.buy_node(id), "could not buy " + id)
		await wait_process_frames(1)
		var after: Dictionary = _seen()
		assert_ne(after, before, "%s level %d changed nothing" % [id, tree.level(id)])
		bought += 1
		next = tree.next_ids()
		if next.is_empty() and tree.is_building():
			# The workshop and the factory open the next tier once they stand.
			tree.tick(60.0)
			await wait_process_frames(1)
			next = tree.next_ids()
	assert_eq(tree.era(), 3)
	assert_gte(bought, 70, "about 30 purchases in era 1, 25 in era 2 and 20 in era 3")


## What the player can see of the crew, the base, the hands and the menus.
func _seen() -> Dictionary:
	var smasher: Smasher = _main.smasher
	var hauler: Hauler = _main.hauler
	return {
		"tool": smasher.tool_level(),
		"helmet": smasher.helmet(),
		"hit": _main.upgrades.things_per_hit(Main.CREW.things_per_hit),
		"mega": _main.upgrades.mega_chance(),
		"carry": hauler.capacity(),
		"walk": Main.CREW.walk_speed * _main.upgrades.walk_factor(),
		"bonk": _main.bonks.chance(),
		"stars": _main.bonks.daze_seconds(),
		"press": _main.camp.press_width(),
		"tents": _main.camp.tent_count(),
		"buildings": _main.camp.sites().size(),
		"lanterns": _main.camp.lantern_count(),
		"builders": _main.builders.size(),
		"build speed": _main.builders[0].speed(),
		"build work": _main.upgrades.tree.factor(&"build"),
		"press worth": _main.upgrades.press_factor(),
		"pull": _main.hands.pull_seconds(),
		"ring": _main.upgrades.fist_radius(),
		"stamina": _main.hands.stamina.full_seconds(),
		"rest": _main.hands.stamina.rest_seconds(),
		"hire": _main.upgrades.price(Upgrades.Item.SMASHER),
		"finds": _main.finds.seconds_between(),
		"big hit": _main.upgrades.big_things(Main.CREW.big_things_per_hit),
		"stomp": _main.upgrades.stomp_factor(),
		"levels": _main.pit.levels() + _main.upgrades.tree.bonus_coming(&"levels"),
		"ladders": _main.pit.most_ladders(),
		"climb": _main.pit.climb_speed(),
		"lifts": _main.lifts.most(),
		"lift load": _main.lifts.load_limit(),
		"lift speed": _main.lifts.speed(),
		"belts": _main.belts.most(),
		"belt speed": _main.belts.per_second(),
		"belts along levels": _main.belts.along_levels(),
		"belt reach": _main.belts.reach(),
		"pipe": _main.belts.pipe_rate(),
	}


func _open_tree() -> TreeMap:
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(2)
	return _main.menus.tree_map


func _give(diamonds: int) -> void:
	_main.stock.diamonds += diamonds
	_main.menus.refresh()


func _key(keycode: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	_main._unhandled_input(event)


func _gut_layer(shown: bool) -> void:
	var layer: CanvasLayer = get_tree().root.get_node_or_null(^"GutRunner/GutLayer")
	if layer != null:
		layer.visible = shown


func _move_to(at: Vector2) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)
	await wait_process_frames(1)


func _hover(map: TreeMap, id: StringName) -> void:
	# A menu that just opened is laid out in the next frame.
	await wait_process_frames(2)
	map.look_at_node(id)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = map.get_global_rect().position + map.spot_of(id)
	move.global_position = move.position
	get_viewport().push_input(move, true)
	await wait_process_frames(1)


func _click_node(map: TreeMap, id: StringName) -> void:
	map.look_at_node(id)
	await _click_at(map.get_global_rect().position + map.spot_of(id))


func _click_control(control: Control) -> void:
	await _click_at(control.get_global_rect().get_center())


func _click_at(at: Vector2) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)
	await _press_at(at, true)
	await _press_at(at, false)


func _press_at(at: Vector2, pressed: bool) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = pressed
	get_viewport().push_input(click, true)
	await wait_process_frames(1)
