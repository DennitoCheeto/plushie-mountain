extends GutTest
## Spec 02: holding the mouse on a reachable thing removes it for good; buried ones stay and say
## why; the percentage matches; the mountain is far bigger than the screen.

## Longer than one pull.
const HOLD: float = 0.6
const ROW: int = 3

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


func test_holding_on_a_thing_removes_it_and_leaves_a_hole() -> void:
	var at: Vector2i = _face(ROW)
	var corners: int = _main.mountain.vertex_count()
	_press(at)
	await wait_seconds(HOLD)
	_release(at)
	await wait_physics_frames(2)
	assert_false(_grid.is_solid(at))
	assert_lt(_main.mountain.vertex_count(), corners)
	assert_eq(_main.hands.target, Mountain.NONE)


func test_a_thing_pops_loose_within_a_quarter_second() -> void:
	var at: Vector2i = _face(ROW)
	_press(at)
	await wait_seconds(0.25)
	assert_false(_grid.is_solid(at))
	_release(at)


func test_letting_go_early_keeps_the_thing() -> void:
	var at: Vector2i = _face(ROW)
	var corners: int = _main.mountain.vertex_count()
	_press(at)
	await wait_physics_frames(3)
	assert_eq(_main.hands.target, at)
	_release(at)
	await wait_seconds(HOLD)
	assert_true(_grid.is_solid(at))
	assert_eq(_grid.removed_count, 0)
	# It is drawn in the mountain again.
	assert_eq(_main.mountain.vertex_count(), corners)


func test_a_buried_thing_stays_and_says_why() -> void:
	var at: Vector2i = _face(ROW) + Vector2i(6, 0)
	assert_false(_main.note_label.visible)
	_press(at)
	await wait_seconds(HOLD)
	assert_true(_grid.is_solid(at))
	assert_eq(_grid.removed_count, 0)
	assert_true(_main.note_label.visible)
	assert_eq(_main.note_label.text, Main.BURIED_NOTE)


func test_the_percentage_matches_what_was_removed() -> void:
	assert_eq(_main.percent_label.text, "Mountain removed: 0.000000%")
	for i: int in 3:
		var at: Vector2i = _face(ROW + i * 3)
		_press(at)
		await wait_physics_frames(_pull_frames())
		_release(at)
		assert_gt(_grid.removed_count, i)
		var total: int = Main.RULES.total_things
		var expected: String = "Mountain removed: " + Percent.text(_grid.removed_count, total)
		assert_eq(_main.percent_label.text, expected)


func test_holding_and_moving_keeps_removing_deeper() -> void:
	_press(_face(ROW))
	for step: int in 4:
		var at: Vector2i = _face(ROW) + Vector2i(step, 0)
		_move(at)
		await wait_seconds(HOLD)
		assert_false(_grid.is_solid(at), "still there: %s" % at)
	_release(_face(ROW))


func test_the_mountain_runs_off_the_screen_and_only_the_visible_part_is_drawn() -> void:
	var screen: Rect2 = Rect2(Vector2.ZERO, Main.SCREEN)
	var far_corner: Vector2i = Vector2i(_grid.rules.columns - 1, _grid.rules.rows - 1)
	assert_true(_grid.is_solid(far_corner))
	assert_false(screen.has_point(_main.to_screen(_grid.centre(far_corner))))
	assert_true(_main.mountain.is_complete())
	var side: int = _grid.rules.chunk_cells
	var all_blocks: int = _grid.rules.columns * _grid.rules.rows / (side * side)
	assert_lt(_main.mountain.chunk_count(), all_blocks / 4)


func test_z_looks_further_and_digging_still_hits_the_right_thing() -> void:
	var near_blocks: int = _main.mountain.chunk_count()
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_Z
	key.pressed = true
	_main._unhandled_input(key)
	await wait_seconds(Main.PEEK_SECONDS + 0.5)
	assert_almost_eq(_main.zoom, Main.RULES.peek_zoom, 0.001)
	assert_gt(_main.mountain.chunk_count(), near_blocks * 3)
	assert_true(_main.mountain.is_complete())
	var at: Vector2i = _face(ROW)
	_press(at)
	await wait_seconds(HOLD)
	_release(at)
	assert_false(_grid.is_solid(at))


func _face(row: int) -> Vector2i:
	return Vector2i(_grid.face(row), row)


func _pull_frames() -> int:
	return ceili(_grid.rules.pull_seconds * Engine.physics_ticks_per_second) + 3


func _press(at: Vector2i) -> void:
	_button(at, true)


func _release(at: Vector2i) -> void:
	_button(at, false)


func _button(at: Vector2i, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _main.to_screen(_grid.centre(at))
	event.pressed = pressed
	_main._unhandled_input(event)


func _move(at: Vector2i) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = _main.to_screen(_grid.centre(at))
	_main._unhandled_input(event)
