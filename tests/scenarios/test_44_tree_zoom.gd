extends GutTest
## Spec 07 §8 (#120): the mouse wheel zooms the skill tree and dragging moves it; pointing at a node
## opens a framed box beside it with its title, what it does now and next, and its price, and the
## box never covers the node.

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


func test_the_mouse_wheel_zooms_the_tree_around_the_mouse() -> void:
	var map: TreeMap = await _open_tree()
	assert_eq(map.zoom, map.furthest(), "it opens on the whole tree")
	map.zoom_by(1, map.size / 2.0)
	map.look_at_node(&"tents")
	var start: float = map.zoom
	var camera: Vector2 = _main.camera.zoom
	var small: float = map.radius_of(&"tents")
	# The mouse on the More dens node: zooming keeps that node under it.
	var at: Vector2 = map.spot_of(&"tents") + Vector2(5, 5)
	await _wheel(map, at, MOUSE_BUTTON_WHEEL_UP)
	assert_gt(map.zoom, start, "the wheel zooms in")
	assert_gt(map.radius_of(&"tents"), small, "nodes are drawn bigger")
	assert_eq(map.node_at(at), &"tents", "the node under the mouse stays under it")
	for i: int in TreeMap.ZOOMS.size() + 2:
		await _wheel(map, at, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(map.zoom, TreeMap.ZOOMS[-1], "zooming in stops at the last stop")
	for i: int in TreeMap.ZOOMS.size() + 2:
		await _wheel(map, at, MOUSE_BUTTON_WHEEL_DOWN)
	assert_eq(map.zoom, map.furthest(), "zooming out stops where names would overlap")
	assert_lt(map.radius_of(&"tents"), small, "nodes are drawn smaller")
	assert_eq(map.node_at(at), &"tents", "still under the mouse")
	assert_eq(_main.camera.zoom, camera, "the game's camera did not get the wheel")


func test_every_zoom_stop_keeps_the_art_on_whole_pixels() -> void:
	for zoom: float in TreeMap.ZOOMS:
		var pixel: float = TreeMap.PIXEL * zoom
		assert_almost_eq(pixel, roundf(pixel), 0.001, "a tree pixel is whole at zoom %s" % zoom)


func test_dragging_moves_the_tree_at_any_zoom() -> void:
	var map: TreeMap = await _open_tree()
	var from: Vector2 = Vector2(40, 40)
	await _wheel(map, from, MOUSE_BUTTON_WHEEL_DOWN)
	var start: Vector2 = map.offset
	await _drag(map, from, Vector2(-120, 80))
	assert_eq(map.offset, start + Vector2(-120, 80))


func test_pointing_at_a_node_shows_a_framed_box_with_what_it_does() -> void:
	var map: TreeMap = await _open_tree()
	await _hover(map, &"press")
	assert_eq(map.hovered, &"press")
	var text: String = map.box_text(&"press")
	var press: SkillNode = _main.upgrades.tree.node(&"press")
	assert_string_contains(text, press.title)
	assert_string_contains(text, "level 0 of 3")
	assert_string_contains(text, press.hint)
	assert_string_contains(text, "Now: nothing yet")
	assert_string_contains(text, "Next: the press pays x1.5")
	assert_string_contains(
		text, "Price: %s diamonds" % Short.number(_main.upgrades.tree.price(&"press"))
	)
	_main.upgrades.tree.set_level(&"press", 3)
	text = map.box_text(&"press")
	assert_string_contains(text, "Now: the press pays x2.5")
	assert_string_contains(text, "Next: all bought")
	assert_false(text.contains("Price"), "nothing left to pay")
	await _hover(map, &"workshop")
	assert_string_contains(
		map.box_text(&"workshop"), "Opens bears", "a milestone lists what it opens"
	)


func test_the_box_never_covers_its_node() -> void:
	var map: TreeMap = await _open_tree()
	var tree: SkillTree = _main.upgrades.tree
	var where: Array[Vector2] = [
		Vector2(0.5, 0.5),
		Vector2(0.05, 0.5),
		Vector2(0.95, 0.5),
		Vector2(0.5, 0.05),
		Vector2(0.9, 0.95)
	]
	for zoom: float in TreeMap.ZOOMS:
		map.zoom = zoom
		for id: StringName in tree.ids():
			for share: Vector2 in where:
				# Put the node at this spot of the map.
				map.offset = map.size * share - map.size / 2.0 - map.layout.spot(id) * zoom
				var box: Rect2 = map.box_rect(id)
				var node: Rect2 = map.node_rect(id)
				var at: String = "%s at zoom %s, %s" % [id, zoom, share]
				assert_false(box.intersects(node), "the box keeps off %s" % at)
				var circle: Rect2 = Rect2(map.spot_of(id), Vector2.ZERO).grow(map.radius_of(id))
				assert_true(node.encloses(circle), "the node and its labels are kept clear: " + at)
				assert_gt(box.size.y, 0.0)


func test_the_box_is_drawn_inside_the_map_when_there_is_room() -> void:
	var map: TreeMap = await _open_tree()
	await _hover(map, &"tents")
	var box: Rect2 = map.box_rect(&"tents")
	assert_true(Rect2(Vector2.ZERO, map.size).encloses(box), "the box fits in the map")


func _open_tree() -> TreeMap:
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(2)
	return _main.menus.tree_map


func _hover(map: TreeMap, id: StringName) -> void:
	map.look_at_node(id)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = map.get_global_rect().position + map.spot_of(id)
	move.global_position = move.position
	get_viewport().push_input(move, true)
	await wait_process_frames(1)


## Turns the mouse wheel one notch at `at` on the map.
func _wheel(map: TreeMap, at: Vector2, button: MouseButton) -> void:
	var where: Vector2 = map.get_global_rect().position + at
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = where
	move.global_position = where
	get_viewport().push_input(move, true)
	for pressed: bool in [true, false]:
		var turn: InputEventMouseButton = InputEventMouseButton.new()
		turn.button_index = button
		turn.position = where
		turn.global_position = where
		turn.pressed = pressed
		get_viewport().push_input(turn, true)
	await wait_process_frames(1)


func _drag(map: TreeMap, at: Vector2, by: Vector2) -> void:
	var from: Vector2 = map.get_global_rect().position + at
	await _press(from, true)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = from + by
	move.global_position = move.position
	move.relative = by
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(move, true)
	await wait_process_frames(1)
	await _press(from + by, false)


func _press(at: Vector2, pressed: bool) -> void:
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
