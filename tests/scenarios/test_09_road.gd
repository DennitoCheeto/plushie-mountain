extends GutTest
## Spec 04, room and zoom (#45): home stands far from the mountain at the end of a long road; the
## mouse wheel zooms around the pointer (spec 05: in stops, with a short slide between them), the
## right mouse button and A/D move the view, the view never leaves the world, and zoomed all the way
## out the base and the whole mountain fit on screen. Your fist works at any zoom.

const RICH: int = 10000000

var _main: Main
var _mountain: Mountain
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	# Only the test removes things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_mountain = _main.mountain
	_grid = _mountain.grid
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_home_stands_about_three_screens_from_the_mountain() -> void:
	var foot: float = _grid.centre(_face(0)).x
	assert_gt(foot - Main.CREW.home_x, Main.SCREEN.x * 2.5)
	assert_false(_main.view_rect().has_point(Vector2(Main.CREW.home_x, Main.RULES.ground_y)))
	assert_true(_main.view_rect().has_point(_main.hauler.position), "it starts at the mountain")


func test_the_wheel_zooms_around_the_pointer() -> void:
	var pointer: Vector2 = Vector2(1400, 700)
	var under: Vector2 = _main.to_world(pointer)
	var stops: PackedFloat32Array = _main.pixels.stops()
	_wheel(MOUSE_BUTTON_WHEEL_DOWN, pointer)
	await _slide()
	assert_eq(_main.camera.zoom.x, stops[1], "wheel down zooms out to the next stop")
	assert_true(_main.to_world(pointer).is_equal_approx(under), "the spot under the pointer stays")
	_wheel(MOUSE_BUTTON_WHEEL_UP, pointer)
	await _slide()
	assert_eq(_main.camera.zoom.x, stops[0], "wheel up zooms back in")


func test_zoomed_all_the_way_out_the_base_and_the_whole_mountain_fit() -> void:
	# Notches during a slide go on from where it is going.
	for i: int in 60:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN, Main.SCREEN / 2.0)
	await _slide()
	var farthest: float = _main.camera.zoom.x
	_wheel(MOUSE_BUTTON_WHEEL_DOWN, Main.SCREEN / 2.0)
	await _slide()
	assert_eq(_main.camera.zoom.x, farthest, "it stops somewhere")
	var view: Rect2 = _main.view_rect()
	var left: float = Main.CREW.home_x + Camp.TENT_X - 150.0
	var home: Rect2 = Rect2(left, Main.RULES.ground_y - 260.0, -Camp.TENT_X + 300.0, 260.0)
	assert_true(view.encloses(home), "the whole camp is on screen")
	var mountain: Rect2 = Rect2(
		_mountain.far.position, Vector2(_mountain.far.image.get_size()) * Main.RULES.cell
	)
	assert_true(view.encloses(mountain), "the whole mountain is on screen")
	await wait_process_frames(2)
	assert_true(_mountain.far.visible, "drawn as one picture")


func test_it_never_zooms_closer_than_the_start() -> void:
	for i: int in 10:
		_wheel(MOUSE_BUTTON_WHEEL_UP, Vector2(300, 300))
	await _slide()
	assert_eq(_main.camera.zoom.x, 1.0)


func test_dragging_with_the_right_mouse_button_moves_the_view() -> void:
	var start: Vector2 = _main.camera.position
	_motion(Vector2(900, 500), Vector2.ZERO)
	_right(true)
	_motion(Vector2(700, 500), Vector2(-200, 0))
	assert_almost_eq(_main.camera.position.x, start.x + 200.0, 0.01, "the world follows the mouse")
	_right(false)
	_motion(Vector2(500, 500), Vector2(-200, 0))
	assert_almost_eq(_main.camera.position.x, start.x + 200.0, 0.01, "let go: it stays")


func test_d_and_a_move_the_view_while_held() -> void:
	var start: float = _main.camera.position.x
	_key(KEY_D, true)
	await wait_seconds(0.3)
	_key(KEY_D, false)
	var right: float = _main.camera.position.x
	assert_gt(right, start + 100.0, "D moves right")
	await wait_seconds(0.2)
	assert_eq(_main.camera.position.x, right, "let go: it stops")
	_key(KEY_A, true)
	await wait_seconds(0.3)
	_key(KEY_A, false)
	assert_lt(_main.camera.position.x, right - 100.0, "A moves left")


func test_the_view_never_leaves_the_world() -> void:
	var world: Rect2 = _main.world_rect()
	_main.zoom_to(0.5)
	_main.look_at_point(Vector2(-100000, -100000))
	assert_true(world.encloses(_main.view_rect()), "top left")
	_main.look_at_point(Vector2(100000, 100000))
	assert_true(world.encloses(_main.view_rect()), "bottom right")
	assert_almost_eq(_main.view_rect().end.y, world.end.y, 0.01, "only a strip of ground below")


func test_a_hauler_carries_home_along_the_long_road() -> void:
	var at: Vector2i = _face(3)
	_button(_grid.centre(at), true)
	await wait_seconds(0.4)
	_button(_grid.centre(at), false)
	assert_gte(_grid.removed_count, 1)
	# A whole trip takes about half a minute; let time run faster.
	Engine.time_scale = 6.0
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 90.0), "nothing came home")
	# At this speed it walks about 20 pixels a frame, and turns back right away.
	assert_almost_eq(_main.hauler.position.x, Main.CREW.home_x, 40.0, "delivered at home")
	var back: Callable = func() -> bool: return _main.hauler.position.x > _main.hauler.wait_x - 3.0
	assert_true(await wait_until(back, 90.0), "it waits at the mountain again")


## The balance check (test_balance) trusts a model of the economy; a real hauler on the long road
## must take about as long for a round trip as the model says.
func test_the_balance_model_knows_how_long_a_trip_takes() -> void:
	var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, _main.upgrades)
	_main.smasher.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 6.0
	var deliveries: Array[float] = []
	# Game seconds, added up every frame; in an array, because a lambda copies a plain number.
	var clock: Array[float] = [0.0]
	var tick: Callable = func() -> void: clock[0] += get_process_delta_time()
	get_tree().process_frame.connect(tick)
	_main.hauler.delivered.connect(
		func(_kinds: Array[StringName]) -> void: deliveries.append(clock[0])
	)
	# GUT waits in game time.
	var done: Callable = func() -> bool: return deliveries.size() >= 3
	await wait_until(done, 400.0)
	get_tree().process_frame.disconnect(tick)
	assert_eq(deliveries.size(), 3, "the hauler did not make two round trips")
	var trip: float = (deliveries[2] - deliveries[0]) / 2.0
	gut.p("a real round trip: %.1f s, the model: %.1f s" % [trip, model.trip_seconds()])
	assert_almost_eq(trip, model.trip_seconds(), model.trip_seconds() * 0.2)


func test_the_fist_works_far_out_and_its_ring_keeps_its_width_on_screen() -> void:
	_main.stock.diamonds += RICH
	for i: int in 3:
		assert_true(_main.buy_node(&"strong_fist"))
	var at: Vector2i = _face(3)
	_main.zoom_to(0.2)
	_main.look_at_point(_grid.centre(at) + Vector2(800, -400))
	await wait_process_frames(2)
	assert_false(_mountain.detailed, "far out: the mountain is one picture")
	assert_eq(_main.hands.zoom, _main.camera.zoom.x)
	var screen: Vector2 = _main.to_screen(_grid.centre(at))
	assert_true(_main.to_world(screen).is_equal_approx(_grid.centre(at)))
	_button(screen, true)
	await wait_seconds(_main.hands.pull_seconds() + 0.05)
	_button(screen, false)
	assert_gt(_grid.removed_count, 3, "one press punches a circle loose")
	await wait_physics_frames(2)
	var loose: int = _main.debris.count() + _main.hauler.carried() + _main.stock.arrived
	assert_eq(loose, _grid.removed_count, "nothing may get lost")


func test_the_buried_note_shows_next_to_the_pointer_at_any_view() -> void:
	_main.zoom_to(0.5)
	_main.look_at_point(_grid.centre(_face(3)) + Vector2(600, -300))
	var buried: Vector2i = _face(3) + Vector2i(6, 0)
	var screen: Vector2 = _main.to_screen(_grid.centre(buried))
	_button(screen, true)
	await wait_seconds(0.3)
	_button(screen, false)
	assert_true(_main.note_label.visible)
	assert_true(_main.note_label.position.distance_to(screen) < 80.0, "next to the pointer")


func _face(row: int) -> Vector2i:
	return Vector2i(_grid.face(row), row)


func _button(screen: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = screen
	event.pressed = pressed
	_main._unhandled_input(event)


func _right(pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	_main._unhandled_input(event)


func _wheel(button: MouseButton, screen: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.position = screen
		event.pressed = pressed
		_main._unhandled_input(event)


func _motion(screen: Vector2, relative: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = screen
	event.relative = relative
	_main._unhandled_input(event)


func _key(keycode: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.pressed = pressed
	_main._unhandled_input(event)


## Waits until a zoom slide has ended.
func _slide() -> void:
	await wait_seconds(PixelZoom.SLIDE_SECONDS + 0.1)
