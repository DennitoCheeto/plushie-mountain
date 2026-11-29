extends GutTest
## Spec 01: each tool moves things its own way and the active tool is shown.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.fixed_seed = 7
	add_child_autofree(_main)
	await wait_for_signal(_main.pile.settled, 10.0)


func test_keys_and_buttons_switch_the_shown_tool() -> void:
	for i: int in 4:
		_key(KEY_1 + i)
		await wait_physics_frames(2)
		assert_eq(_main.digger.tool, i as Digger.Tool)
		for other: int in 4:
			assert_eq(_main.tool_bar.buttons[other].button_pressed, other == i)
	_main.tool_bar.buttons[1].pressed.emit()
	assert_eq(_main.digger.tool, Digger.Tool.SCOOP)


func test_grab_carries_one_thing_with_the_mouse() -> void:
	var thing: Thing = _highest()
	var target: Vector2 = Vector2(700, 200)
	_mouse_button(thing.position, true)
	await wait_physics_frames(2)
	assert_eq(_main.digger.carried().size(), 1)
	var held: Thing = _main.digger.carried()[0]
	_mouse_move(target)
	await wait_physics_frames(60)
	assert_lt(held.position.distance_to(target), 40.0)
	_mouse_button(target, false)
	await wait_physics_frames(2)
	assert_eq(_main.digger.carried().size(), 0)


func test_scoop_carries_a_handful() -> void:
	_main.digger.select(Digger.Tool.SCOOP)
	var target: Vector2 = Vector2(700, 200)
	_mouse_button(Vector2(1200, 900), true)
	await wait_physics_frames(2)
	var handful: Array[Thing] = _main.digger.carried()
	assert_gt(handful.size(), 5)
	_mouse_move(target)
	await wait_physics_frames(90)
	var arrived: int = 0
	for thing: Thing in handful:
		if thing.position.distance_to(target) < 140.0:
			arrived += 1
	assert_gt(arrived, handful.size() / 2)


func test_brush_sweeps_things_along() -> void:
	_main.digger.select(Digger.Tool.BRUSH)
	var top: Thing = _highest()
	var from: Vector2 = top.position + Vector2(-90, 0)
	var start_x: float = top.position.x
	_mouse_button(from, true)
	for step: int in 20:
		_mouse_move(from + Vector2(12 * step, 0))
		await wait_physics_frames(1)
	_mouse_button(from + Vector2(240, 0), false)
	await wait_physics_frames(10)
	assert_gt(top.position.x, start_x + 40.0)


func test_blow_pushes_things_away_without_carrying_them() -> void:
	_main.digger.select(Digger.Tool.BLOW)
	var top: Thing = _highest(ThingKind.Stuff.SOFT)
	var mouth: Vector2 = top.position + Vector2(-60, 30)
	var before: float = top.position.distance_to(mouth)
	_mouse_button(mouth, true)
	await wait_physics_frames(20)
	assert_eq(_main.digger.carried().size(), 0)
	assert_gt(top.position.distance_to(mouth), before + 30.0)


## The thing (of one material, or any) nearest the top: nothing rests on it.
func _highest(stuff: int = -1) -> Thing:
	var best: Thing = null
	for thing: Thing in _main.pile.things():
		if stuff >= 0 and thing.kind.stuff != stuff:
			continue
		if best == null or thing.position.y < best.position.y:
			best = thing
	return best


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	_main._unhandled_input(event)


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	_main._unhandled_input(event)


func _mouse_move(to: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = to
	_main._unhandled_input(event)
