extends GutTest
## Spec 08b playtest points 5, 7, 8, 9 and 19 (#233): nothing of a menu is cut off or covered, an X in
## the top right closes it, the diamonds stay top left, and a button shows the whole tree again.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func _open(page: Menus.Page) -> void:
	_main.menus.open(page)
	await wait_process_frames(3)


func _screen() -> Rect2:
	return Rect2(Vector2.ZERO, Main.SCREEN)


func test_every_statue_found_fits_on_the_screen() -> void:
	var statues: Statues = _main.upgrades.statues
	for kind: StringName in statues.rules.order:
		statues.add(kind)
	await _open(Menus.Page.STATUES)
	for kind: StringName in _main.menus.statue_list.hints:
		var hint: Label = _main.menus.statue_list.hints[kind]
		assert_true(_screen().encloses(hint.get_global_rect()), "%s is cut off" % kind)
	assert_true(_screen().encloses(_main.menus.window.get_global_rect()), "the window too")


func test_every_machine_card_fits_on_the_screen() -> void:
	await _open(Menus.Page.MACHINES)
	var page: MachinesPage = _main.menus.machines_page
	for id: StringName in page.cards:
		# Without scrolling.
		var card: Rect2 = page.cards[id].get_global_rect()
		assert_true(page.get_global_rect().encloses(card), "%s is cut off" % id)


func test_an_open_menu_lies_over_the_next_line_and_the_hint() -> void:
	for page: Menus.Page in [Menus.Page.CREW, Menus.Page.MACHINES, Menus.Page.STATUES]:
		await _open(page)
		for under: Control in [_main.guide.next_line, _main.guide.hint_box]:
			assert_lt(under.get_index(), _main.menus.get_index())
		_main.menus.close()


func test_the_x_stands_top_right_and_closes() -> void:
	for page: Menus.Page in [Menus.Page.CREW, Menus.Page.MACHINES, Menus.Page.TREE]:
		await _open(page)
		var x: Rect2 = _main.menus.close_button.get_global_rect()
		var window: Rect2 = _main.menus.window.get_global_rect()
		assert_eq(_main.menus.close_button.text, "X")
		assert_lt(window.end.x - x.end.x, 40.0, "at the right edge")
		assert_lt(x.position.y - window.position.y, 40.0, "at the top")
		for button: Button in _main.menus.bar_buttons.values():
			assert_false(x.intersects(button.get_global_rect()), "clear of the menu buttons")
		_main.menus.close_button.pressed.emit()
		assert_false(_main.menus.is_open())


func test_the_diamonds_stay_top_left_on_a_whole_screen_menu() -> void:
	_main.stock.diamonds = 1234
	for page: Menus.Page in [Menus.Page.TREE, Menus.Page.MACHINES, Menus.Page.STATUES]:
		await _open(page)
		var money: Label = _main.menus.money_label
		assert_true(money.is_visible_in_tree())
		assert_eq(money.text, Short.number(1234))
		assert_lt(money.get_global_rect().end.x, Main.SCREEN.x * 0.25, "top left")
		assert_lt(money.get_global_rect().end.y, Main.SCREEN.y * 0.1)
		_main.menus.close()


func test_whole_tree_brings_the_whole_tree_back() -> void:
	await _open(Menus.Page.TREE)
	var map: TreeMap = _main.menus.tree_map
	var zoom: float = map.zoom
	var offset: Vector2 = map.offset
	map.zoom_by(3, Vector2.ZERO)
	assert_ne(map.zoom, zoom)
	assert_true(_main.menus.whole_tree_button.is_visible_in_tree())
	_main.menus.whole_tree_button.pressed.emit()
	assert_eq(map.zoom, zoom)
	assert_eq(map.offset, offset)
