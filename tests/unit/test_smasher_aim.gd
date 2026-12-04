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


func test_it_passes_heavy_things_by_unless_it_is_strong() -> void:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 6
	rules.rows = 10
	# Everything from column 1 on is heavy.
	rules.heavy_per_mille = 1000
	rules.heavy_first_column = 1
	var grid: MountainGrid = MountainGrid.new(rules)
	assert_false(grid.is_heavy(grid.id_at(Vector2i(0, 0))))
	assert_eq(Smasher.cell_in_row(grid, 0), Vector2i(0, 0), "the light thing in front first")
	while grid.height(0) > 0:
		grid.remove(Vector2i(0, grid.height(0) - 1))
	assert_true(grid.is_heavy(grid.id_at(Vector2i(1, 0))))
	assert_eq(Smasher.cell_in_row(grid, 0), Mountain.NONE, "only heavy things in reach")
	assert_eq(Smasher.cell_in_row(grid, 0, true), Vector2i(1, 0), "a strong one breaks it")
	# Behind the heavy thing, dug down from above, lies something light: that one is taken.
	while grid.height(2) > 1:
		grid.remove(Vector2i(2, grid.height(2) - 1))
	grid.finds[grid.id_at(Vector2i(2, 0))] = &"teddy"
	assert_eq(Smasher.cell_in_row(grid, 0), Vector2i(2, 0))
