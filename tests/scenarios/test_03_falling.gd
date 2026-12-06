extends GutTest
## Spec 03: what lay on a removed thing falls, a too steep side slides, nothing is left floating,
## and holding the mouse also takes what falls under the pointer.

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


func test_what_lay_above_falls_into_the_gap() -> void:
	var above: int = _grid.id_at(Vector2i(0, 1))
	var start: float = _mountain.drawn_pose(above).origin.y
	assert_true(_mountain.remove(Vector2i(0, 0)))
	# Two frames at 60 fps, stepped by hand: a slow real frame would let it land at once.
	_mountain.set_process(false)
	for i: int in 2:
		_mountain._process(1.0 / 60.0)
	_mountain.set_process(true)
	# On its way: lower than before, not there yet.
	assert_false(_mountain.is_resting(above))
	assert_gt(_mountain.drawn_pose(above).origin.y, start)
	await _wait_until_still()
	_assert_nothing_floats()


func test_a_too_steep_side_slides() -> void:
	var column: int = _steep_column()
	var neighbour: int = _grid.height(column + 1)
	var slider: int = _grid.id_at(Vector2i(column + 1, neighbour - 1))
	assert_true(_mountain.remove(Vector2i(column, _grid.height(column) - 1)))
	await _wait_until_still()
	assert_eq(_grid.id_at(Vector2i(column, _grid.height(column) - 1)), slider)
	_assert_nothing_floats()


func test_after_a_big_avalanche_nothing_floats_and_nothing_is_lost() -> void:
	var before: int = _grid.count()
	for i: int in 60:
		_mountain.remove(Vector2i(_grid.face(0), 0))
		await wait_process_frames(1)
	await _wait_until_still()
	assert_gt(_grid.removed_count, 30)
	assert_eq(_grid.count(), before - _grid.removed_count)
	_assert_nothing_floats()


func test_holding_also_takes_what_falls_under_the_pointer() -> void:
	var at: Vector2i = Vector2i(0, 0)
	var first: int = _grid.id_at(at)
	var second: int = _grid.id_at(Vector2i(0, 1))
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _grid.centre(at)
	event.pressed = true
	_main._unhandled_input(event)
	await wait_seconds(1.5)
	assert_gt(_grid.removed_count, 2)
	assert_ne(_grid.id_at(at), first)
	assert_ne(_grid.id_at(at), second)


## A column on screen whose right neighbour stands as high above it as it can.
func _steep_column() -> int:
	for column: int in range(1, 12):
		if _grid.height(column + 1) - _grid.height(column) == _grid.rules.max_step:
			return column
	fail_test("no steep step on screen")
	return 1


func _wait_until_still() -> void:
	assert_true(await wait_until(_mountain.is_still, 10.0), "still moving")


## Every drawn thing lies exactly in its cell, and the columns have no gaps by construction.
func _assert_nothing_floats() -> void:
	var drawn: int = 0
	var wrong: int = 0
	for column: int in range(-_grid.rules.apron, 30):
		for row: int in mini(_grid.height(column), 25):
			var at: Vector2i = Vector2i(column, row)
			var id: int = _grid.id_at(at)
			drawn += 1
			if not _mountain.is_drawn(id):
				wrong += 1
			elif not _mountain.drawn_pose(id).origin.is_equal_approx(
				ThingLook.pose(_grid, id, at).origin
			):
				wrong += 1
	assert_gt(drawn, 100)
	assert_eq(wrong, 0, "things missing or not where they belong")
