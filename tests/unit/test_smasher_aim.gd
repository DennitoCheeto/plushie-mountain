extends GutTest
## Which thing a smasher hits.

var _grid: MountainGrid


func before_each() -> void:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 6
	rules.rows = 10
	_grid = MountainGrid.new(rules)


func test_it_hits_the_front_thing_of_the_row() -> void:
	for row: int in 4:
		var cell: Vector2i = Smasher.cell_in_row(_grid, row)
		assert_eq(cell, Vector2i(_grid.face(row), row))
		assert_true(_grid.is_reachable(cell))


func test_an_empty_row_has_nothing_to_hit() -> void:
	assert_eq(Smasher.cell_in_row(_grid, _grid.rules.rows), Mountain.NONE)
