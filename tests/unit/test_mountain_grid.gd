extends GutTest
## What can be taken from the mountain, and what that leaves behind.

var _grid: MountainGrid


func before_each() -> void:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 20
	rules.rows = 10
	_grid = MountainGrid.new(rules)


func test_things_at_the_face_are_reachable_and_buried_ones_are_not() -> void:
	assert_true(_grid.is_reachable(_face(3)))
	assert_true(_grid.is_solid(_face(3) + Vector2i(6, 0)))
	assert_false(_grid.is_reachable(_face(3) + Vector2i(6, 0)))


func test_removing_a_thing_leaves_a_hole_and_opens_the_one_behind() -> void:
	var front: Vector2i = _face(0)
	var behind: Vector2i = front + Vector2i(3, 0)
	for column: int in range(front.x, behind.x):
		assert_true(_grid.remove(Vector2i(column, 0)))
		assert_false(_grid.is_solid(Vector2i(column, 0)))
	assert_true(_grid.is_reachable(behind))
	assert_eq(_grid.removed_count, 3)


func test_buried_and_already_removed_things_do_not_count() -> void:
	assert_false(_grid.remove(_face(3) + Vector2i(6, 0)))
	assert_true(_grid.remove(_face(3)))
	assert_false(_grid.remove(_face(3)))
	assert_eq(_grid.removed_count, 1)


func test_ground_and_far_side_are_not_open() -> void:
	assert_false(_grid.is_open(Vector2i(10, -1)))
	assert_false(_grid.is_open(Vector2i(20, 3)))
	assert_true(_grid.is_open(Vector2i(-1, 3)))
	assert_true(_grid.is_open(Vector2i(10, 10)))
	assert_false(_grid.is_reachable(Vector2i(19, 0)))


func test_cells_and_world_points_match() -> void:
	for at: Vector2i in [Vector2i(0, 0), Vector2i(7, 3), Vector2i(19, 9)]:
		assert_eq(_grid.cell_at(_grid.centre(at)), at)


func _face(row: int) -> Vector2i:
	return Vector2i(_grid.face(row), row)
