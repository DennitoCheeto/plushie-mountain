extends GutTest
## Spec 09 §5 (#234): the house button and H bring the view back to the base; a second press goes
## back.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func _key_h() -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_H
	event.pressed = true
	_main._unhandled_input(event)


func _base_in_view() -> bool:
	var base: Vector2 = Vector2(_main.crew.home_x + Camp.FIRE_X, _main.RULES.ground_y - 40.0)
	return _main.view_rect().has_point(base)


func test_h_goes_to_the_base_and_back() -> void:
	var before: Vector2 = _main.camera.position
	assert_false(_base_in_view(), "the start view is at the mountain")
	_key_h()
	assert_true(_base_in_view())
	assert_true(_main.home.is_home())
	_key_h()
	assert_eq(_main.camera.position, before)


func test_the_button_does_the_same_and_stands_clear_of_the_menu_button() -> void:
	var button: Button = _main.app.home_button
	assert_true(button.is_visible_in_tree())
	assert_not_null(button.icon)
	var area: Rect2 = button.get_global_rect()
	assert_false(area.intersects(_main.app.menu_button.get_global_rect()))
	assert_gt(area.position.x, Main.SCREEN.x * 0.6, "not in the middle")
	button.pressed.emit()
	assert_true(_base_in_view())


func test_far_out_home_comes_closer_and_back_goes_out_again() -> void:
	var stops: PackedFloat32Array = _main.pixels.stops()
	var far: float = stops[stops.size() - 1]
	_main.zoom_to(far)
	_key_h()
	assert_gt(_main.camera.zoom.x, far)
	assert_true(_base_in_view())
	_key_h()
	assert_eq(_main.camera.zoom.x, far)


func test_h_does_nothing_behind_the_game_menu() -> void:
	var before: Vector2 = _main.camera.position
	_main.app.open()
	_key_h()
	assert_eq(_main.camera.position, before)
