extends GutTest
## Spec 08 §6 (#151): the skill tree as one map with named areas. Every node shows its name and price at
## every zoom and nothing overlaps, also with 40 nodes in every area; an area's sign stays in view and
## its button jumps there; buying a node draws the lines to what it opens, which pops up, marked NEW
## until looked at; the Foreman explains the tree once and again with "?"; hints name their place.

const RICH: int = 10_000_000
const MANY: int = 40
## The room the map has in the game's window.
const MAP_SIZE: Vector2 = Vector2(1888, 978)

var _main: Main
var _map: TreeMap


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	# GUT's own output panel covers the right of the screen and would catch the mouse there.
	_gut_layer(false)
	await wait_physics_frames(2)


func after_each() -> void:
	_gut_layer(true)


func test_it_opens_on_the_whole_tree_with_every_name_and_price() -> void:
	await _open_tree()
	assert_eq(_map.zoom, _map.furthest())
	var view: Rect2 = Rect2(Vector2.ZERO, _map.size)
	for area: TreeArea in _map.layout.rules.areas:
		assert_true(view.encloses(_map.patch_of(area.id)), area.title + " is all on the screen")
	for id: StringName in _main.upgrades.tree.ids():
		var look: TreeMap.NodeLook = _map.look_of(id)
		assert_eq(" ".join(look.name_rows), _main.upgrades.tree.node(id).title)
		if id != &"camp":
			assert_eq(look.price, Short.number(_main.upgrades.tree.price(id)), id)
	_main.upgrades.tree.set_level(&"big_mallet", 1)
	assert_eq(_map.look_of(&"big_mallet").price, "all bought")


func test_nothing_overlaps_at_any_zoom_today_and_with_forty_nodes_in_every_area() -> void:
	await _open_tree()
	for map: TreeMap in [_map, _full_map()]:
		assert_lt(map.furthest(), 1.0, "the furthest zoom shows more than the usual one")
		for zoom: float in TreeMap.ZOOMS:
			map.zoom = zoom
			var crowded: String = _first_overlap(map)
			if zoom < map.furthest():
				assert_ne(crowded, "", "one stop further out would not fit")
			else:
				assert_eq(crowded, "", "at zoom %.2f" % zoom)


func test_a_nodes_words_stay_in_the_room_that_is_kept_for_them() -> void:
	await _open_tree()
	var tree: SkillTree = _main.upgrades.tree
	var levels: Dictionary = {}
	# In every era, with everything open and unpaid, once with and once without an income.
	for era: int in 3:
		for id: StringName in tree.ids():
			if tree.node(id).effect != &"era":
				levels[String(id)] = tree.node(id).levels() - 1
		tree.load_save(levels)
		for id: StringName in tree.ids():
			var look: TreeMap.NodeLook = _map.look_of(id)
			var wide: float = TreeDrawing.width_of(look.price)
			wide += TreeMap.GEM_ROOM if look.costs else 0.0
			assert_lte(wide, _map.room_of(id, _map.furthest()).size.x, id + ": " + look.price)
			wide = TreeDrawing.width_of(look.under)
			assert_lte(wide, _map.room_of(id, TreeMap.UNDER_ZOOM).size.x, id + ": " + look.under)
		_main.income.add(50)
		levels[["workshop", "factory", "press"][era]] = 1


func test_an_areas_sign_stays_in_view_while_you_are_in_it() -> void:
	await _open_tree()
	for map: TreeMap in [_map, _full_map()]:
		var view: Rect2 = Rect2(Vector2.ZERO, map.size)
		for zoom: float in TreeMap.ZOOMS.slice(1):
			map.zoom = zoom
			for node: SkillNode in map.layout.rules.nodes:
				map.look_at_node(node.id)
				var area: TreeArea = map.layout.area_of(node)
				var at: String = "%s at zoom %.2f, at %s" % [area.title, zoom, node.id]
				var board: Rect2 = map.sign_rect(area.id)
				assert_true(view.encloses(board) and board.has_area(), "in view: " + at)
				assert_true(map.patch_of(area.id).encloses(board), "on its patch: " + at)


func test_a_button_for_every_area_jumps_to_it() -> void:
	await _open_tree()
	var view: Rect2 = Rect2(Vector2.ZERO, _map.size)
	assert_eq(_main.menus.area_buttons.size(), 5)
	for area: StringName in _main.menus.area_buttons:
		var button: Button = _main.menus.area_buttons[area]
		assert_eq(button.text, _map.layout.area(area).title)
		# Today's tree fits on the screen, so the buttons are hidden (spec 08b §7): what they do.
		button.pressed.emit()
		await wait_process_frames(1)
		assert_true(view.encloses(_map.patch_of(area)), button.text + " is all on the screen")
		# The base is as high as the screen already; the others come closer.
		if area != &"base":
			assert_gt(_map.zoom, _map.furthest(), "and closer than before")
	var full: TreeMap = _full_map()
	for area: TreeArea in full.layout.rules.areas:
		full.look_at_area(area.id)
		var middle: Vector2 = full.patch_of(area.id).get_center()
		assert_almost_eq(middle.distance_to(full.size / 2.0), 0.0, 1.0, area.title)


func test_the_buttons_and_the_first_row_are_free_and_the_game_is_behind() -> void:
	await _open_tree()
	var parts: Array[Control] = [
		_main.menus.title_label, _main.menus.close_button, _main.menus.help_button
	]
	for button: Button in _main.menus.area_buttons.values():
		if button.visible:
			parts.append(button)
	parts.append_array(_main.menus.bar_buttons.values())
	var screen: Rect2 = Rect2(Vector2.ZERO, Main.SCREEN)
	for i: int in parts.size():
		assert_true(screen.encloses(parts[i].get_global_rect()), "on the screen")
		for j: int in range(1, i):
			var apart: bool = not parts[i].get_global_rect().intersects(parts[j].get_global_rect())
			assert_true(apart, "two buttons overlap")
	# The settings, the "Next" line and the flow bar are under it: a click there reaches the tree.
	for under: Control in [_main.settings, _main.guide.next_line, _main.guide.flow_bar]:
		assert_lt(under.get_index(), _main.menus.get_index())
	var window: Rect2 = _main.menus.window.get_global_rect()
	assert_eq(window, screen)
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	assert_eq(_main.menus.window.get_global_rect(), Menus.WINDOW, "the others are a window")
	assert_lt(_main.menus.get_index(), _main.guide.flow_bar.get_index(), "under the flow bar again")


func test_a_bought_node_draws_its_lines_and_what_it_opens_pops_up_as_new() -> void:
	await _open_tree()
	watch_signals(_map)
	watch_signals(_main.sounds)
	_main.stock.diamonds = RICH
	_main.menus.refresh()
	assert_false(_main.menus.new_tag.visible, "nothing is new at the start")
	await _click_at(_map.get_global_rect().position + _map.spot_of(&"helmets"))
	assert_true(_map.opening.has(&"bounce_back"), "its line is being drawn")
	assert_true(_map.look_of(&"bounce_back").silhouette, "and it is not there yet")
	assert_signal_not_emitted(_map, "popped")
	await wait_seconds(TreeMap.LINE_SECONDS + TreeMap.POP_SECONDS + TreeMap.STAGGER_SECONDS + 0.2)
	assert_true(_map.opening.is_empty())
	assert_signal_emit_count(_map, "popped", 2)
	assert_signal_emitted_with_parameters(_main.sounds, "played", [Sounds.POP])
	for id: StringName in [&"bounce_back", &"cheap_hires"]:
		assert_true(_map.look_of(id).fresh, "%s is marked NEW" % id)
		assert_false(_map.look_of(id).silhouette)
	assert_true(_main.menus.new_tag.visible)
	assert_eq(_main.menus.new_tag.text, "2 NEW")
	await _move_to(_map.get_global_rect().position + _map.spot_of(&"bounce_back"))
	assert_false(_map.look_of(&"bounce_back").fresh, "the player looked at it")
	assert_eq(_main.menus.new_tag.text, "1 NEW")
	await _move_to(_map.get_global_rect().position + _map.spot_of(&"cheap_hires"))
	assert_false(_main.menus.new_tag.visible, "nothing left to look at")


func test_what_opens_while_the_tree_is_closed_waits_for_the_player() -> void:
	_main.upgrades.tree.load_save({"tents": 1, "press": 1, "big_mallet": 1, "harder_hits": 1})
	_main.stock.diamonds = RICH
	assert_true(_main.buy_node(&"workshop"))
	_main.upgrades.tree.tick(1000.0)
	await wait_seconds(1.0)
	_main.menus.refresh()
	assert_true(_main.menus.new_tag.is_visible_in_tree(), "the button says so meanwhile")
	var fresh: int = _main.upgrades.tree.fresh.size()
	assert_gt(fresh, 2)
	assert_eq(_main.menus.new_tag.text, "%d NEW" % fresh)
	assert_eq(_main.menus.tree_map.opening.size(), fresh, "still to be seen")
	watch_signals(_main.menus.tree_map)
	await _open_tree()
	await wait_seconds(2.5)
	assert_signal_emit_count(_map, "popped", fresh)


func test_the_foreman_explains_the_tree_once_and_again_with_the_button() -> void:
	var foreman: Mascot = _main.menus.tree_foreman
	_main.menus.open(Menus.Page.TREE)
	assert_true(await wait_until(func() -> bool: return foreman.bubble.visible, 5.0))
	var lines: PackedStringArray = ForemanTalk.lines(ForemanTalk.TREE)
	assert_eq(lines.size(), 3)
	var all: String = " ".join(lines)
	for word: String in ["area", "gold frame", "zoom", "drag"]:
		assert_string_contains(all, word)
	for line: String in lines:
		assert_eq(foreman.line_label.text, line)
		await _click_at(foreman.bubble.get_global_rect().get_center())
	assert_false(foreman.bubble.visible, "three lines, then he goes")
	assert_true(_main.mascot.talk.has_said(ForemanTalk.TREE), "the game saves that he said it")
	assert_true(await wait_until(func() -> bool: return foreman.state == Mascot.State.AWAY, 5.0))
	_main.menus.close()
	_main.menus.open(Menus.Page.TREE)
	await wait_seconds(1.0)
	assert_eq(foreman.state, Mascot.State.AWAY, "only the first time")
	await _click_at(_main.menus.help_button.get_global_rect().get_center())
	assert_true(await wait_until(func() -> bool: return foreman.bubble.visible, 5.0), "again")
	assert_eq(foreman.line_label.text, lines[0])


func test_a_foreman_who_is_switched_off_stays_away_but_the_button_still_works() -> void:
	_main.mascot.set_on(false)
	var foreman: Mascot = _main.menus.tree_foreman
	_main.menus.open(Menus.Page.TREE)
	await wait_seconds(1.0)
	assert_eq(foreman.state, Mascot.State.AWAY)
	await _click_at(_main.menus.help_button.get_global_rect().get_center())
	assert_eq(foreman.state, Mascot.State.COMING)


func test_every_hint_names_its_menu_and_its_card_as_they_are_written_there() -> void:
	var guide: Guide = _main.guide
	var fixes: Array[Guide.Fix] = []
	for problem: Hints.Problem in Hints.Problem.values():
		if problem != Hints.Problem.NONE:
			fixes.append(guide.fix_of(problem))
	for link: Flow.Link in [Flow.Link.DIG, Flow.Link.CARRY, Flow.Link.LIFT, Flow.Link.BELT]:
		fixes.append(guide.flow_fix(link))
	for fix: Guide.Fix in fixes:
		var card: String = ""
		if fix.page == Menus.Page.CREW:
			card = _main.menus.crew_cards[fix.key].name_label.text
		else:
			card = _main.menus.machines_page.cards[fix.key].name_label.text
		assert_string_contains(fix.text, "%s > %s" % [Menus.TITLES[fix.page], card])
	assert_eq(NextStep.title(_main.upgrades, &"workshop"), "Skill tree > The garage")
	assert_string_contains(_main.menus.bar_buttons[Menus.Page.TREE].text, "Skill tree")


## Dragging only moves what is drawn (#151: 90 fps with the tree open became as fast as without).
func test_dragging_and_zooming_draw_nothing_again() -> void:
	await _open_tree()
	_main.menus.set_process(false)
	_main.set_process(false)
	var drawn: Array[int] = [0]
	# The patches with their nodes, and the words: every canvas in the first and the third layer.
	for layer: int in [0, 2]:
		for canvas: Node2D in _map.get_child(layer).get_children():
			canvas.draw.connect(func() -> void: drawn[0] += 1)
	for i: int in 10:
		_map.offset += Vector2(7, 3)
		await wait_process_frames(1)
	assert_eq(drawn[0], 0, "dragged")
	_map.zoom_by(1, _map.size / 2.0)
	await wait_process_frames(2)
	assert_lte(drawn[0], _main.upgrades.tree.ids().size(), "zoomed: only lines not seen before")
	drawn[0] = 0
	_main.upgrades.tree.set_level(&"helmets", 1)
	await wait_process_frames(2)
	assert_gt(drawn[0], 0, "a level more is drawn")


## The first two nodes of `map` that overlap with all their words, or "".
func _first_overlap(map: TreeMap) -> String:
	var ids: Array[StringName] = map.gear.tree.ids()
	for i: int in ids.size():
		var here: Rect2 = map.node_rect(ids[i])
		for j: int in i:
			if here.intersects(map.node_rect(ids[j])):
				return "%s and %s" % [ids[i], ids[j]]
	return ""


## A map with 40 nodes in every area, as big as the game's.
func _full_map() -> TreeMap:
	var gear: Upgrades = Upgrades.new(Main.SHOP, FullTree.rules(MANY))
	assert_gte(gear.tree.ids().size(), MANY * 5)
	var map: TreeMap = TreeMap.new(gear, Income.new())
	add_child_autofree(map)
	map.size = MAP_SIZE
	return map


func _open_tree() -> void:
	_main.mascot.talk.say(ForemanTalk.TREE)
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(3)
	_map = _main.menus.tree_map


func _move_to(at: Vector2) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)
	await wait_process_frames(1)


func _click_at(at: Vector2) -> void:
	await _move_to(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		get_viewport().push_input(click, true)
		await wait_process_frames(1)


func _gut_layer(shown: bool) -> void:
	var layer: CanvasLayer = get_tree().root.get_node_or_null(^"GutRunner/GutLayer")
	if layer != null:
		layer.visible = shown
