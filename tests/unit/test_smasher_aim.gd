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


func test_it_hits_a_big_thing_at_the_front_too_and_finds_its_big_ones() -> void:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 6
	rules.rows = 10
	# Everything from column 1 on is heavy.
	rules.heavy_per_mille = 1000
	rules.heavy_first_column = 1
	var grid: MountainGrid = MountainGrid.new(rules)
	assert_false(grid.is_heavy(grid.id_at(Vector2i(0, 0))))
	assert_eq(Smasher.cell_in_row(grid, 0), Vector2i(0, 0), "the light thing in front first")
	assert_eq(Smasher.big_in_row(grid, 0), Mountain.NONE, "the big one behind is buried")
	while grid.height(0) > 0:
		grid.remove(Vector2i(0, grid.height(0) - 1))
	assert_true(grid.is_heavy(grid.id_at(Vector2i(1, 0))))
	assert_eq(Smasher.cell_in_row(grid, 0), Vector2i(1, 0), "no passing big things by (spec 07)")


func test_every_tool_cracks_big_things_the_drill_most() -> void:
	var rules: CrewRules = CrewRules.new()
	var previous: int = 0
	for cracks: int in rules.tool_cracks:
		assert_gt(cracks, previous, "a better tool cracks more")
		previous = cracks
	var data: CrewRules = load("res://data/crew_rules.tres")
	var hits: int = (load("res://data/mountain_rules.tres") as MountainRules).heavy_hits
	assert_gt(data.tool_cracks.size(), 3, "one number per tool")
	assert_lte(ceili(float(hits) / data.tool_cracks[3]), 4, "the drill breaks one in a few hits")
	assert_lte(ceili(float(hits) / data.big_cracks), 4, "a bear too")
	assert_gt(hits, data.tool_cracks[0], "the little mallet needs many")
