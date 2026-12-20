extends GutTest
## Spec 07 §8, step 9 (#121): when a find comes home a message slides in at the top with its
## picture, its name and what it gives; the museum (or the statue counter, or S) opens a list of
## every statue and what it gives; the statues in front of the museum stand in tidy rows.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
## Home right next to the mountain, as in the other tests about finds.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _toast: FindToast


func before_each() -> void:
	seed(121)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_toast = _main.hud.find_toast
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_find_that_comes_home_slides_in_at_the_top_with_its_picture_name_and_bonus() -> void:
	assert_false(_toast.visible, "nothing to say yet")
	_home(&"duck")
	assert_true(_toast.visible)
	assert_eq(_toast.showing, &"duck")
	assert_eq(_toast.title_label.text, "A rubber duck is home!")
	assert_eq(_toast.hint_label.text, "The press makes 20% more diamonds.")
	assert_string_contains(
		FindToast.MORE, "press %s " % Menus.KEY_NAMES[Menus.Page.STATUES], "its key"
	)
	var picture: AtlasTexture = _toast.picture.texture as AtlasTexture
	assert_eq(picture.region, Rect2(PixelArt.thing_cell("find_duck")), "the duck's own picture")
	assert_lt(_toast.position.y, 0.0, "it starts above the screen")
	await wait_seconds(FindToast.SLIDE_SECONDS + 0.2)
	assert_almost_eq(_toast.position.y, FindToast.TOP, 1.0, "slid down to the top")
	var middle: float = _toast.position.x + _toast.size.x / 2.0
	assert_almost_eq(middle, Main.SCREEN.x / 2.0, 1.0, "in the middle")
	var counter: Control = _main.hud.percent_label.get_parent() as Control
	assert_gt(_toast.position.y, counter.get_rect().end.y, "under the counter, not over it")
	assert_eq(_toast.position.y, roundf(_toast.position.y), "on whole screen pixels")
	Engine.time_scale = 4.0
	var gone: Callable = func() -> bool: return not _toast.visible
	assert_true(await wait_until(gone, FindToast.SHOW_SECONDS + 1.0), "it goes away again")


func test_finds_that_come_home_together_wait_their_turn() -> void:
	_home(&"duck")
	_home(&"remote")
	assert_eq(_toast.showing, &"duck")
	assert_eq(_toast.waiting(), 1)
	Engine.time_scale = 4.0
	var next: Callable = func() -> bool: return _toast.showing == &"remote"
	assert_true(await wait_until(next, FindToast.SHOW_SECONDS + 1.0), "the second one follows")
	assert_string_contains(_toast.hint_label.text, "12% less time")


func test_a_clicked_find_says_so_when_it_lands_and_the_second_of_a_pair_says_both() -> void:
	var grid: MountainGrid = _main.mountain.grid
	var top: Vector2i = Vector2i(grid.face(0) + 5, grid.height(grid.face(0) + 5) - 1)
	assert_true(_main.finds.place(top))
	var out: Finds.Out = _main.finds.waiting()
	await _click_world(_main.finds.position_of(out))
	assert_false(_toast.visible, "still flying home")
	var shown: Callable = func() -> bool: return _toast.showing == &"shoe"
	assert_true(await wait_until(shown, 5.0), "it lands and says so")
	assert_eq(_toast.title_label.text, "A single shoe is home!")
	assert_eq(_toast.hint_label.text, "Haulers walk 15% faster.")
	_home(&"shoe")
	Engine.time_scale = 4.0
	var both: Callable = func() -> bool: return _toast.hint_label.text.begins_with("Both shoes")
	assert_true(await wait_until(both, FindToast.SHOW_SECONDS + 1.0))


func test_the_statue_list_shows_every_kind_with_what_it_gives() -> void:
	_home(&"shoe")
	_home(&"duck")
	_main.menus.open(Menus.Page.STATUES)
	var list: StatueList = _main.menus.statue_list
	assert_true(list.is_visible_in_tree())
	assert_eq(list.header.text, StatueList.HEADER % [2, Main.FINDS.order.size()])
	assert_eq(list.kinds().size(), Main.FINDS.kinds.size(), "every kind, once")
	for kind: StringName in list.kinds():
		var info: FindInfo = Main.FINDS.info(kind)
		var picture: AtlasTexture = list.pictures[kind].texture as AtlasTexture
		assert_eq(picture.region, Rect2(PixelArt.thing_cell("find_%s" % kind)))
		if kind in [&"shoe", &"duck"]:
			assert_string_contains(list.names[kind].text, info.title)
			assert_eq(list.pictures[kind].modulate, Color.WHITE, "in full colour")
		else:
			assert_eq(list.names[kind].text, StatueList.NOT_YET)
			assert_ne(list.pictures[kind].modulate, Color.WHITE, "a dark shape")
	assert_string_contains(list.names[&"shoe"].text, "(1 / 2)")
	assert_string_contains(list.hints[&"shoe"].text, "Haulers walk 15% faster.")
	assert_string_contains(list.hints[&"shoe"].text, StatueList.PAIR_LEFT)
	assert_eq(list.hints[&"duck"].text, "The press makes 20% more diamonds.")
	# It keeps up while it is open.
	_home(&"shoe")
	_main.menus.refresh()
	assert_string_contains(list.names[&"shoe"].text, "(2 / 2)")
	assert_false(list.hints[&"shoe"].text.contains(StatueList.PAIR_LEFT))


func test_the_museum_the_counter_the_message_and_s_open_the_statue_list() -> void:
	_home(&"duck")
	await wait_process_frames(2)
	# A click on the museum in the world.
	_main.look_at_point(_main.shrine.position + Vector2(0, -100))
	await wait_process_frames(2)
	var museum: Vector2 = _main.shrine.position + Vector2(0, -60)
	await _click_world(museum)
	assert_eq(_main.menus.page, Menus.Page.STATUES, "the museum opens it")
	assert_false(_main.hands.holding, "the click did not grab anything")
	_main.menus.close()
	await _click_world(_main.shrine.world_spot(&"duck"))
	assert_eq(_main.menus.page, Menus.Page.STATUES, "a statue opens it too")
	_main.menus.close()
	# The statue counter top left.
	_main.hud.statues_panel.gui_input.emit(_left_click())
	assert_eq(_main.menus.page, Menus.Page.STATUES, "the counter opens it")
	_main.menus.close()
	# The message.
	_toast._gui_input(_left_click())
	assert_eq(_main.menus.page, Menus.Page.STATUES, "the message opens it")
	_main.menus.close()
	# The key.
	_key(KEY_S)
	assert_eq(_main.menus.page, Menus.Page.STATUES, "S opens it")
	_key(KEY_S)
	assert_eq(_main.menus.page, Menus.Page.NONE, "and closes it")
	assert_string_contains(Main.HELP, "S statues")


func test_a_click_where_no_museum_stands_yet_opens_nothing() -> void:
	assert_false(_main.shrine.contains(_main.shrine.position + Vector2(0, -60)))
	_main.look_at_point(_main.shrine.position + Vector2(0, -100))
	await wait_process_frames(2)
	await _click_world(_main.shrine.position + Vector2(0, -60))
	assert_eq(_main.menus.page, Menus.Page.NONE)


func test_the_statues_stand_in_tidy_rows() -> void:
	var shrine: Shrine = _main.shrine
	var kinds: Array[StringName] = []
	for kind: StringName in Main.FINDS.order:
		if not kind in kinds:
			kinds.append(kind)
		_main.upgrades.statues.add(kind)
		shrine.raise(kind, _main.upgrades.statues.level(kind), true)
	assert_gt(kinds.size(), Shrine.PER_ROW, "more than one row")
	var front: Array[Vector2] = []
	var back: Array[Vector2] = []
	for kind: StringName in kinds:
		(front if shrine.row_of(kind) == 0 else back).append(shrine.world_spot(kind))
	assert_eq(front.size(), Shrine.PER_ROW, "a full row along the road")
	assert_eq(back.size(), kinds.size() - Shrine.PER_ROW, "the rest in the row behind")
	for row: Array[Vector2] in [front, back]:
		for i: int in range(1, row.size()):
			assert_eq(row[i].y, row[0].y, "a straight row")
			assert_almost_eq(row[i].x - row[i - 1].x, Shrine.APART, 0.01, "evenly apart")
	var wall: float = Shrine.TERRACE_HIGH * PixelArt.ART
	assert_almost_eq(front[0].y - back[0].y, wall, 0.01, "the row behind on its wall")
	assert_almost_eq(back[0].x - front[0].x, Shrine.APART / 2.0, 0.01, "between two in front")
	# A pedestal's whole cell, candles and flowers too, never reaches the next one in its row.
	assert_gte(Shrine.APART, PixelArt.PEDESTAL_CELL.x * PixelArt.ART)
	# Nothing but statues in the garden: no string light pole stands among them.
	_main.camp.road = 8000.0
	_main.camp.lanterns = 2
	await wait_process_frames(2)
	var garden_end: float = shrine.position.x + Shrine.GARDEN_END
	assert_gt(_main.camp.light_poles().size(), 1)
	for pole: Sprite2D in _main.camp.light_poles():
		var x: float = _main.camp.position.x + pole.position.x
		assert_gt(x, garden_end, "the lights start past the garden")
	assert_true(shrine.contains(back[-1]), "the garden reaches the last statue")


## One more of this kind came home and its statue stands, as when a hauler brings it.
func _home(kind: StringName) -> void:
	assert_true(_main._add_statue(kind))
	_main._on_find_landed(kind)


func _left_click() -> InputEventMouseButton:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	return click


## A left click at this world point, pressed and let go.
func _click_world(point: Vector2) -> void:
	var press: InputEventMouseButton = _left_click()
	press.position = _main.to_screen(point)
	_main._unhandled_input(press)
	await wait_process_frames(1)
	var up: InputEventMouseButton = press.duplicate()
	up.pressed = false
	_main._unhandled_input(up)
	await wait_process_frames(1)


func _key(keycode: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	_main._unhandled_input(event)
