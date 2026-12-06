extends GutTest
## Spec 06 §4: a big mountain on top of a pit of junk, every thing in it real; the counter counts
## against all of them. Digging goes down into the pit and the mountain slides into the hole.

const RULES: MountainRules = preload("res://data/mountain_rules.tres")

var _grid: MountainGrid


func before_each() -> void:
	_grid = MountainGrid.new(_rules())


func test_the_pit_lies_under_the_mountain_but_not_under_the_ground_in_front() -> void:
	var rules: MountainRules = _grid.rules
	for column: int in rules.columns:
		assert_true(_grid.is_solid(Vector2i(column, -rules.pit_rows)), "pit under %d" % column)
		assert_false(_grid.is_solid(Vector2i(column, -rules.pit_rows - 1)), "the pit has a bottom")
	for column: int in range(-rules.apron, 0):
		assert_false(_grid.is_solid(Vector2i(column, -1)))
		assert_false(_grid.is_open(Vector2i(column, -1)), "the ground in front is not air")


func test_every_thing_has_its_own_id_and_knows_where_it_first_lay() -> void:
	var seen: Dictionary[int, bool] = {}
	for column: int in _grid.rules.columns:
		for row: int in range(-_grid.rules.pit_rows, _grid.height(column)):
			var at: Vector2i = Vector2i(column, row)
			var id: int = _grid.id_at(at)
			assert_false(seen.has(id), "id %d twice" % id)
			seen[id] = true
			assert_between(id, 0, _grid.cells() - 1)
			assert_eq(_grid.origin(id), at)
	assert_eq(seen.size(), _grid.total, "the counter counts every thing, the pit's too")
	assert_eq(_grid.count(), _grid.total)


func test_the_game_world_holds_about_two_million_real_things() -> void:
	var grid: MountainGrid = MountainGrid.new(RULES)
	assert_between(grid.total, 1_900_000, 2_100_000)
	assert_eq(RULES.pit_rows, RULES.rows, "the pit is as deep as the mountain is tall")
	assert_eq(Percent.text(grid.total, grid.total), "100.00%", "100% means all of it")


func test_the_mountain_falls_away_at_the_back() -> void:
	var last: int = _grid.rules.columns - 1
	assert_lt(_grid.height(last), _grid.rules.max_step + 1, "the back comes down to the ground")
	assert_eq(_grid.height(last >> 1), _grid.rules.rows, "the middle stands full height")
	for column: int in range(last >> 1, last):
		assert_true(_grid.height(column + 1) <= _grid.height(column), "falls at %d" % column)


func test_digging_at_the_foot_goes_down_into_the_pit() -> void:
	while _grid.height(0) > -3:
		assert_true(_grid.remove(Vector2i(0, _grid.height(0) - 1)), "the top can be taken")
		_settle()
	assert_true(_grid.is_open(Vector2i(0, -2)), "a hole in the pit")
	assert_true(_grid.is_reachable(Vector2i(0, _grid.height(0) - 1)))


func test_the_mountain_slides_into_the_hole() -> void:
	var column: int = 8
	var neighbour: int = _grid.height(column + 1)
	for i: int in 3:
		assert_true(_grid.remove(Vector2i(column, _grid.height(column) - 1)))
	# Dig the column down below the ground, as a crew would, taking whatever slides in.
	while _grid.height(column) > -4:
		var top: Vector2i = Vector2i(column, _grid.height(column) - 1)
		assert_true(_grid.remove(top, true))
		_grid.settle_step()
	_settle()
	assert_lt(_grid.height(column + 1), neighbour, "the mountain behind slid in")
	assert_eq(_grid.count() + _grid.removed_count, _grid.total, "nothing lost, nothing made")


func test_a_dug_mountain_and_pit_come_back_exactly_and_the_save_stays_small() -> void:
	var grid: MountainGrid = MountainGrid.new(RULES)
	for i: int in 400:
		var column: int = grid.face(0)
		grid.remove(Vector2i(column, grid.height(column) - 1))
		for wave: int in 3:
			grid.settle_step()
	var saved: Dictionary = grid.to_save()
	assert_lt((saved["tails"] as PackedInt32Array).size(), 50_000, "only what moved is saved")
	var loaded: MountainGrid = MountainGrid.new(RULES)
	assert_true(loaded.load_save(saved))
	assert_eq_deep(loaded.to_save(), saved)
	assert_eq(loaded.count(), grid.count())
	for column: int in range(-RULES.apron, 40):
		assert_eq(loaded.stack_of(column), grid.stack_of(column), "column %d" % column)


func test_a_save_from_before_the_pit_is_refused() -> void:
	var old: Dictionary = {"heights": PackedInt32Array([1, 2]), "ids": PackedInt32Array([1, 2, 3])}
	var before: Dictionary = _grid.to_save()
	assert_false(_grid.load_save(old))
	assert_eq_deep(_grid.to_save(), before)


func test_noise_is_the_same_32_bit_number_the_shader_works_out() -> void:
	# Worked out by hand with 32-bit unsigned arithmetic, as in far.gdshader.
	assert_eq(MountainGrid.noise_of(0, 0, 0, 0), 0)
	assert_eq(MountainGrid.noise_of(1, 0, 0, 0), _by_hand(374761393))
	assert_eq(MountainGrid.noise_of(-1, -1, 0, 0), _by_hand((-374761393 - 668265263) & 0xFFFFFFFF))
	for x: int in range(-5, 5):
		assert_between(MountainGrid.noise_of(x, x * 7, 3, 7), 0, 0xFFFFFFFF)


func _by_hand(sum: int) -> int:
	var h: int = sum
	h = ((h ^ (h >> 15)) * 739982445) % 4294967296
	h = ((h ^ (h >> 12)) * 695872825) % 4294967296
	return h ^ (h >> 15)


func _rules() -> MountainRules:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 30
	rules.rows = 12
	rules.pit_rows = 12
	return rules


func _settle() -> void:
	for wave: int in 1000:
		if _grid.is_settled():
			return
		_grid.settle_step()
