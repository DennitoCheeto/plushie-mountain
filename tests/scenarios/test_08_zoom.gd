extends GutTest
## Spec 04, speed check (#44): zoomed far out the mountain is one coarse picture and gremlins are
## dots of light; up close it looks as before; moving the view draws only what is in view.

## Longer than one pull.
const HOLD: float = 0.6

var _main: Main
var _mountain: Mountain
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	# Only the test removes things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_mountain = _main.mountain
	_grid = _mountain.grid
	await wait_physics_frames(2)


func test_up_close_things_are_drawn_one_by_one_and_gremlins_in_full() -> void:
	assert_true(_mountain.detailed)
	assert_false(_mountain.far.visible)
	assert_true(_mountain.is_drawn(_grid.id_at(_face(0))))
	assert_eq(Gremlin.look, Gremlin.Look.NEAR)
	assert_true(_main.hauler.shows_face())
	assert_false(_main.hauler.shows_as_dot())


func test_zoomed_far_out_the_mountain_is_one_picture_and_the_crew_glowing_dots() -> void:
	_main.zoom_to(0.1)
	await wait_process_frames(2)
	assert_false(_mountain.detailed)
	assert_true(_mountain.far.visible)
	assert_eq(_mountain.drawn_count(), 0, "no thing is drawn one by one")
	var face: Vector2i = _face(0)
	var colour: Color = ThingLook.far_colour(_grid, _grid.id_at(face))
	assert_true(_close(_mountain.far.colour_at(face), colour), "the picture shows the face")
	# The smasher stands still in these tests, so the hauler shows the look.
	assert_true(_main.hauler.shows_as_dot())
	assert_false(_main.hauler.shows_face())


func test_the_whole_mountain_fits_on_screen_zoomed_far_out() -> void:
	_main.zoom_to(0.08)
	var rules: MountainRules = _grid.rules
	var mountain: Rect2 = Rect2(
		_mountain.far.position, Vector2(_mountain.far.image.get_size()) * rules.cell
	)
	_main.look_at_point(mountain.get_center())
	assert_true(_main.view_rect().encloses(mountain))


func test_down_to_the_last_pixel_stop_things_and_raccoons_are_drawn_in_full() -> void:
	# Spec 05: one screen pixel per art pixel is the last stop before the far view.
	_main.zoom_to(_main.pixels.zoom_of(1))
	await wait_process_frames(2)
	assert_true(_mountain.detailed)
	assert_true(_mountain.is_drawn(_grid.id_at(_face(0))))
	assert_eq(Gremlin.look, Gremlin.Look.MIDDLE, "blobs leave out face and tool")
	assert_true(_main.hauler.shows_face(), "a raccoon's face is part of its picture")
	assert_false(_main.hauler.shows_as_dot())
	_main.zoom_to(_main.pixels.zoom_of(1) * 0.9)
	await wait_process_frames(2)
	assert_false(_mountain.detailed, "further out is the far view")
	assert_true(_main.hauler.shows_as_dot())


func test_zooming_back_in_draws_the_things_again() -> void:
	_main.zoom_to(0.1)
	await wait_process_frames(2)
	# Zoomed all the way out the view is centred on everything; zoom back in where the face is.
	_main.zoom_to(1.0, _main.to_screen(_grid.centre(_face(0))))
	await wait_process_frames(2)
	assert_true(_mountain.detailed)
	assert_false(_mountain.far.visible)
	assert_true(_mountain.is_drawn(_grid.id_at(_face(0))))
	assert_true(_main.hauler.shows_face())


func test_moving_the_view_draws_what_came_in_and_drops_what_left() -> void:
	var near: Vector2i = _face(0)
	var further: Vector2i = Vector2i(near.x + 80, 2)
	assert_false(_mountain.is_drawn(_grid.id_at(further)), "far to the right, out of view")
	_main.look_at_point(_grid.centre(further))
	await wait_process_frames(1)
	assert_true(_mountain.is_drawn(_grid.id_at(further)))
	assert_false(_mountain.is_drawn(_grid.id_at(near)), "the face left the view")
	assert_lt(_mountain.drawn_count(), 3000, "only about a screen of things is drawn")
	_main.look_at_point(Main.SCREEN / 2.0)
	await wait_process_frames(1)
	assert_true(_mountain.is_drawn(_grid.id_at(near)))
	assert_false(_mountain.is_drawn(_grid.id_at(further)))


func test_a_held_thing_comes_loose_at_another_zoom_too() -> void:
	var at: Vector2i = _face(3)
	var id: int = _grid.id_at(at)
	_main.zoom_to(0.5)
	_main.look_at_point(_grid.centre(at) + Vector2(300, -100))
	await wait_process_frames(1)
	var screen: Vector2 = (
		(_grid.centre(at) - _main.camera.position) * _main.camera.zoom + Main.SCREEN / 2.0
	)
	assert_true(_main.to_world(screen).is_equal_approx(_grid.centre(at)))
	_button(screen, true)
	await wait_seconds(HOLD)
	_button(screen, false)
	await wait_physics_frames(2)
	assert_ne(_grid.id_at(at), id, "the thing under the pointer was not taken")
	assert_gte(_grid.removed_count, 1)


func _face(row: int) -> Vector2i:
	return Vector2i(_grid.face(row), row)


func _button(screen: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = screen
	event.pressed = pressed
	_main._unhandled_input(event)


## The picture keeps 8 bits per channel, so colours match to within one step.
func _close(a: Color, b: Color) -> bool:
	var step: float = 1.0 / 255.0
	return (
		absf(a.r - b.r) <= step
		and absf(a.g - b.g) <= step
		and absf(a.b - b.b) <= step
		and absf(a.a - b.a) <= step
	)
