extends GutTest
## What can be taken from the mountain, and how the rest falls and slides afterwards.

const RULES: MountainRules = preload("res://data/mountain_rules.tres")

var _grid: MountainGrid


func before_each() -> void:
	_grid = _mountain(100)


func test_things_at_the_face_are_reachable_and_buried_ones_are_not() -> void:
	assert_true(_grid.is_reachable(_face(3)))
	assert_true(_grid.is_solid(_face(3) + Vector2i(6, 0)))
	assert_false(_grid.is_reachable(_face(3) + Vector2i(6, 0)))


func test_what_lay_above_drops_by_one() -> void:
	var above: int = _grid.id_at(Vector2i(0, 1))
	var top: int = _grid.id_at(Vector2i(0, 2))
	assert_true(_grid.remove(Vector2i(0, 0)))
	assert_eq(_grid.id_at(Vector2i(0, 0)), above)
	assert_eq(_grid.id_at(Vector2i(0, 1)), top)
	assert_eq(_grid.height(0), 2)


func test_the_untouched_mountain_stands_still() -> void:
	assert_true(_grid.is_settled())
	_assert_nowhere_too_steep(_mountain(60))


func test_a_too_steep_side_slides_one_wave_at_a_time() -> void:
	# Steps of 3 everywhere: heights 3, 6, 9, 10.
	var second: int = _grid.id_at(Vector2i(1, 5))
	var third: int = _grid.id_at(Vector2i(2, 8))
	_grid.remove(Vector2i(0, 0))
	_grid.settle_step()
	assert_eq(_grid.id_at(Vector2i(0, 2)), second)
	assert_eq(_grid.height(1), 5)
	assert_eq(_grid.height(2), 9)
	_grid.settle_step()
	assert_eq(_grid.id_at(Vector2i(1, 5)), third)
	assert_eq(_grid.height(2), 8)
	_settle(_grid)
	_assert_nowhere_too_steep(_grid)


func test_a_cliff_comes_down_in_bigger_waves() -> void:
	# Dig the two front columns away without letting anything slide.
	for column: int in [0, 1]:
		while _grid.height(column) > 0:
			_grid.remove(Vector2i(column, 0))
	var tall: int = _grid.height(2)
	_grid.settle_step()
	assert_lt(_grid.height(2), tall - 1)
	_settle(_grid)
	_assert_nowhere_too_steep(_grid)


func test_no_thing_is_lost_or_doubled() -> void:
	var before: int = _grid.count()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	while _grid.removed_count < 120:
		var column: int = random.randi_range(-_grid.rules.apron, _grid.rules.columns - 1)
		_grid.remove(Vector2i(column, random.randi_range(0, _grid.rules.rows - 1)))
		_grid.settle_step()
	_settle(_grid)
	var seen: Dictionary[int, bool] = {}
	for column: int in range(-_grid.rules.apron, _grid.rules.columns):
		for row: int in _grid.height(column):
			seen[_grid.id_at(Vector2i(column, row))] = true
	assert_eq(_grid.count(), before - 120)
	assert_eq(seen.size(), before - 120)
	_assert_nowhere_too_steep(_grid)


func test_buried_and_missing_things_do_not_count() -> void:
	assert_false(_grid.remove(_face(3) + Vector2i(6, 0)))
	assert_false(_grid.remove(Vector2i(-1, 0)))
	assert_eq(_grid.removed_count, 0)


func test_ground_and_far_side_are_not_open() -> void:
	assert_false(_grid.is_open(Vector2i(10, -1)))
	assert_false(_grid.is_open(Vector2i(20, 3)))
	assert_true(_grid.is_open(Vector2i(-1, 3)))
	assert_true(_grid.is_open(Vector2i(10, 10)))
	assert_false(_grid.is_reachable(Vector2i(19, 0)))


func test_cells_and_world_points_match() -> void:
	for at: Vector2i in [Vector2i(-2, 0), Vector2i(0, 0), Vector2i(7, 3), Vector2i(19, 9)]:
		assert_eq(_grid.cell_at(_grid.centre(at)), at)


## A small mountain with `critical` percent of its steps as steep as they can be.
func _mountain(critical: int) -> MountainGrid:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 20
	rules.rows = 10
	rules.max_step = 3
	rules.critical_percent = critical
	return MountainGrid.new(rules)


func _settle(grid: MountainGrid) -> void:
	for wave: int in 1000:
		if grid.is_settled():
			return
		grid.settle_step()
	fail_test("never stopped sliding")


func _assert_nowhere_too_steep(grid: MountainGrid) -> void:
	for column: int in range(-grid.rules.apron, grid.rules.columns - 1):
		var step: int = absi(grid.height(column + 1) - grid.height(column))
		assert_lte(step, grid.rules.max_step, "too steep at column %d" % column)


func _face(row: int) -> Vector2i:
	return Vector2i(_grid.face(row), row)


func test_a_saved_grid_comes_back_exactly_even_while_sliding() -> void:
	_grid.remove(Vector2i(0, 0))
	_grid.settle_step()
	_grid.remove(_face(0))
	var saved: Dictionary = _grid.to_save()
	var loaded: MountainGrid = _mountain(100)
	assert_true(loaded.load_save(saved))
	assert_eq_deep(loaded.to_save(), saved)
	assert_eq(loaded.count(), _grid.count())
	assert_eq(loaded.removed_count, 2)
	assert_false(loaded.is_settled(), "what was sliding goes on sliding")
	_settle(_grid)
	_settle(loaded)
	assert_eq_deep(loaded.to_save(), _grid.to_save())


func test_a_saved_grid_of_another_size_is_refused() -> void:
	var saved: Dictionary = _grid.to_save()
	saved["kept"] = (saved["kept"] as PackedInt32Array).slice(1)
	var other: MountainGrid = _mountain(100)
	var before: Dictionary = other.to_save()
	assert_false(other.load_save(saved))
	assert_false(other.load_save({}))
	assert_eq_deep(other.to_save(), before)


func test_a_buried_thing_only_comes_out_when_asked_to_even_if_buried() -> void:
	var buried: Vector2i = _face(3) + Vector2i(6, 0)
	var above: int = _grid.id_at(buried + Vector2i(0, 1))
	assert_false(_grid.remove(buried))
	assert_true(_grid.remove(buried, true))
	assert_eq(_grid.id_at(buried), above, "what lay on it dropped")


func test_a_thing_is_found_again_after_it_moved() -> void:
	var id: int = _grid.id_at(Vector2i(2, 8))
	assert_eq(_grid.locate(id, 2), Vector2i(2, 8))
	_grid.remove(Vector2i(0, 0))
	while not _grid.is_settled():
		_grid.settle_step()
	var now: Vector2i = _grid.locate(id, 0)
	assert_eq(_grid.id_at(now), id)
	_grid.remove(now)
	assert_eq(_grid.locate(id, now.x), Vector2i(-1, -1), "gone from the mountain")


func test_finds_are_saved_with_the_grid() -> void:
	_grid.finds[_grid.id_at(Vector2i(2, 8))] = &"shoe"
	_grid.finds[150] = &"duck"
	var again: MountainGrid = _mountain(100)
	assert_true(again.load_save(_grid.to_save()))
	assert_eq_deep(again.finds, _grid.finds)
	assert_true(again.load_save(_mountain(100).to_save()))
	assert_true(again.finds.is_empty(), "a save without finds has none")


func test_about_one_thing_in_a_hundred_is_heavy_and_none_right_at_the_front() -> void:
	var rules: MountainRules = RULES
	var grid: MountainGrid = MountainGrid.new(rules)
	var heavy: int = 0
	var things: int = 0
	for column: int in 200:
		for row: int in grid.height(column):
			things += 1
			if grid.is_heavy(grid.id_at(Vector2i(column, row))):
				heavy += 1
				assert_true(column >= rules.heavy_first_column, "no heavy thing in front")
	var expected: float = things * rules.heavy_per_mille / 1000.0
	assert_between(float(heavy), expected * 0.8, expected * 1.2)


func test_the_deep_pit_holds_more_heavy_things() -> void:
	var rules: MountainRules = RULES
	var grid: MountainGrid = MountainGrid.new(rules)
	var deep: int = 0
	var things: int = 0
	for column: int in range(10, 210):
		for row: int in range(-rules.pit_rows, -(rules.pit_rows >> 1)):
			things += 1
			deep += int(grid.is_heavy(grid.id_at(Vector2i(column, row))))
	var per_mille: float = 1000.0 * deep / things
	var expected: float = rules.heavy_per_mille + rules.pit_heavy_per_mille * 0.75
	assert_gt(rules.pit_heavy_per_mille, 0)
	assert_between(per_mille, expected * 0.85, expected * 1.15)


func test_a_heavy_thing_stays_heavy_where_it_falls_and_after_loading() -> void:
	var rules: MountainRules = RULES
	var grid: MountainGrid = MountainGrid.new(rules)
	var at: Vector2i = _first_heavy(grid)
	var id: int = grid.id_at(at)
	var below: Vector2i = at - Vector2i(0, 1)
	grid.remove(Vector2i(at.x, 0), true)
	assert_eq(grid.id_at(below), id, "it dropped by one")
	assert_true(grid.is_heavy(grid.id_at(below)))
	var loaded: MountainGrid = MountainGrid.new(rules)
	assert_true(loaded.load_save(grid.to_save()))
	assert_true(loaded.is_heavy(loaded.id_at(below)))


func test_a_find_is_never_heavy() -> void:
	var rules: MountainRules = RULES
	var grid: MountainGrid = MountainGrid.new(rules)
	var id: int = grid.id_at(_first_heavy(grid))
	grid.finds[id] = &"teddy"
	assert_false(grid.is_heavy(id))


func _first_heavy(grid: MountainGrid) -> Vector2i:
	for column: int in grid.rules.columns:
		for row: int in range(1, grid.height(column)):
			var id: int = grid.id_at(Vector2i(column, row))
			if grid.is_heavy(id) and not grid.is_clock(id):
				return Vector2i(column, row)
	return Vector2i(-1, -1)


func test_the_grandfather_clock_stands_on_top_of_its_column_and_is_heavy() -> void:
	var grid: MountainGrid = MountainGrid.new(RULES)
	var column: int = RULES.clock_column
	var top: Vector2i = Vector2i(column, grid.height(column) - 1)
	assert_eq(grid.id_at(top), grid.clock_id)
	assert_true(grid.is_clock(grid.clock_id))
	assert_true(grid.is_heavy(grid.clock_id))
	assert_false(grid.is_clock(grid.id_at(top - Vector2i(0, 1))))
	assert_eq(MountainGrid.new(_grid.rules).clock_id, -1, "a mountain without a clock")


func test_the_clock_stays_the_clock_where_it_falls_and_after_loading() -> void:
	var grid: MountainGrid = MountainGrid.new(RULES)
	var column: int = RULES.clock_column
	grid.remove(Vector2i(column, 0), true)
	var at: Vector2i = Vector2i(column, grid.height(column) - 1)
	assert_true(grid.is_clock(grid.id_at(at)))
	var loaded: MountainGrid = MountainGrid.new(RULES)
	assert_true(loaded.load_save(grid.to_save()))
	assert_true(loaded.is_clock(loaded.id_at(at)))


## #65: the front of a row is remembered between questions; taking things out and slides must
## still give the same answer as looking from the far left every time.
func test_the_front_of_every_row_is_right_after_taking_sliding_and_loading() -> void:
	var grid: MountainGrid = _mountain(60)
	seed(7)
	for step: int in 300:
		var row: int = randi() % grid.rules.rows
		var at: Vector2i = Vector2i(grid.face(row), row)
		if grid.is_reachable(at):
			grid.remove(at)
		if step % 3 == 0:
			grid.settle_step()
		_assert_fronts(grid)
	var loaded: MountainGrid = _mountain(60)
	for row: int in grid.rules.rows:
		loaded.face(row)
	assert_true(loaded.load_save(grid.to_save()))
	_assert_fronts(loaded)


func _assert_fronts(grid: MountainGrid) -> void:
	for row: int in grid.rules.rows + 1:
		var first: int = grid.rules.columns
		for column: int in range(-grid.rules.apron, grid.rules.columns):
			if grid.height(column) > row:
				first = column
				break
		assert_eq(grid.face(row), first, "front of row %d" % row)


func test_depth_counts_the_things_between_a_thing_and_the_air_the_shortest_way() -> void:
	# Dig a little first, so that the face is uneven.
	for row: int in [0, 0, 2, 1]:
		_grid.remove(_face(row))
	_settle(_grid)
	for column: int in range(-_grid.rules.apron, _grid.rules.columns):
		for row: int in _grid.height(column):
			var at: Vector2i = Vector2i(column, row)
			assert_eq(_grid.depth(at, 4), _depth_by_search(at, 4), "at %s" % at)
	assert_eq(_grid.depth(_face(0), 4), 0, "the face touches the air")


## Every cell around, the slow way: the nearest open one, diagonal steps counting as one.
func _depth_by_search(at: Vector2i, most: int) -> int:
	var nearest: int = most
	for x: int in range(at.x - most - 1, at.x + most + 2):
		for y: int in range(at.y - most - 1, at.y + most + 2):
			var spot: Vector2i = Vector2i(x, y)
			if _grid.is_open(spot):
				nearest = mini(nearest, maxi(absi(x - at.x), absi(y - at.y)) - 1)
	return nearest


## Spec 08b §5 (#181): a punch gets at what touches the air and at the thing behind it, no deeper.
func test_the_fist_reaches_two_things_deep() -> void:
	for row: int in [0, 1, 4, 7]:
		_grid.remove(_face(row))
	for column: int in range(-_grid.rules.apron, _grid.rules.columns):
		for row: int in _grid.height(column):
			var at: Vector2i = Vector2i(column, row)
			var next_to: Callable = func(side: Vector2i) -> bool:
				return _grid.is_reachable(at + side)
			var wanted: bool = _grid.is_reachable(at) or MountainGrid.SIDES.any(next_to)
			assert_eq(_grid.is_in_fist_reach(at), wanted, "%s" % at)
	assert_false(_grid.is_in_fist_reach(_face(3) + Vector2i(6, 0)))
	assert_false(_grid.is_in_fist_reach(Vector2i(0, 30)), "air")


## Spec 08b §5 (#181): a wall much taller than its neighbour crumbles much faster than a slope settles,
## and nothing is lost in it.
func test_a_wall_crumbles_into_a_slope_in_a_few_waves() -> void:
	var waves: Array[int] = []
	for crumbles: bool in [true, false]:
		var grid: MountainGrid = _cliff(crumbles)
		var before: int = grid.count()
		waves.append(0)
		while _steepest(grid) > grid.rules.crumble_step and waves[-1] < 1000:
			grid.settle_step()
			waves[-1] += 1
		assert_eq(grid.count(), before)
		_settle(grid)
		_assert_nowhere_too_steep(grid)
	assert_lte(waves[0] * 2, waves[1], "waves until no wall is left: %s" % [waves])


## A mountain whose first 20 columns were dug away at once.
func _cliff(crumbles: bool) -> MountainGrid:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 60
	rules.rows = 60
	if not crumbles:
		rules.crumble_waves = 0
	var grid: MountainGrid = MountainGrid.new(rules)
	for column: int in range(-rules.apron, 20):
		while grid.height(column) > 0:
			grid.remove(Vector2i(column, 0), true)
	return grid


func _steepest(grid: MountainGrid) -> int:
	var most: int = 0
	for column: int in range(-grid.rules.apron, grid.rules.columns - 1):
		most = maxi(most, absi(grid.height(column + 1) - grid.height(column)))
	return most
