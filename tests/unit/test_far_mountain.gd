extends GutTest
## The far picture holds every cell's id (or air) of the mountain and the pit, the clock and finds
## marked, for `far.gdshader` to colour. Changed columns are copied only while the picture is shown.
## The shader picks each thing's colour from its id alone; `ThingLook.far_slot` does the same on
## the processor, and must agree with the real look.

var _grid: MountainGrid
var _far: FarMountain


func before_each() -> void:
	_grid = MountainGrid.new(_rules())
	_far = FarMountain.new(_grid)
	add_child_autofree(_far)
	_far.visible = true
	await wait_process_frames(1)


func test_every_cell_holds_its_thing_or_air() -> void:
	var rules: MountainRules = _grid.rules
	for column: int in range(-rules.apron, rules.columns):
		for row: int in range(-rules.pit_rows, rules.rows):
			var at: Vector2i = Vector2i(column, row)
			assert_eq(_far.id_at(at), _grid.id_at(at), "wrong id at %s" % at)


func test_a_removed_thing_disappears_from_the_picture() -> void:
	var top: Vector2i = Vector2i(0, _grid.height(0) - 1)
	assert_eq(_far.id_at(top), _grid.id_at(top))
	assert_true(_grid.remove(top))
	_far.mark(0)
	await wait_process_frames(1)
	assert_eq(_far.id_at(top), -1)


func test_digging_into_the_pit_shows_in_the_picture() -> void:
	while _grid.height(0) > -2:
		assert_true(_grid.remove(Vector2i(0, _grid.height(0) - 1)))
	_far.mark(0)
	await wait_process_frames(1)
	assert_eq(_far.id_at(Vector2i(0, -2)), -1, "the dug pit is air")
	assert_eq(_far.id_at(Vector2i(0, -3)), _grid.id_at(Vector2i(0, -3)))


func test_a_hidden_picture_waits_until_it_is_shown() -> void:
	var top: Vector2i = Vector2i(0, _grid.height(0) - 1)
	_far.visible = false
	assert_true(_grid.remove(top))
	_far.mark(0)
	await wait_process_frames(1)
	assert_ne(_far.id_at(top), -1, "copied while hidden")
	_far.visible = true
	await wait_process_frames(1)
	assert_eq(_far.id_at(top), -1)


func test_the_clock_and_finds_are_marked() -> void:
	var clock: Vector2i = Vector2i(
		_grid.rules.clock_column, _grid.height(_grid.rules.clock_column) - 1
	)
	assert_eq(_far.flag_at(clock), FarMountain.CLOCK_FLAG)
	var find: Vector2i = Vector2i(2, _grid.height(2) - 1)
	_grid.finds[_grid.id_at(find)] = FindBook.all()[0].id
	_far.mark(2)
	await wait_process_frames(1)
	var slot: int = ThingLook.slot_of(_grid, _grid.id_at(find))
	assert_eq(_far.flag_at(find), FarMountain.FIND_FLAG + slot)
	assert_eq(_far.flag_at(Vector2i(2, -1)), 0, "junk is worked out from its id")


func test_the_picture_covers_the_mountain_and_the_pit_in_the_world() -> void:
	var rules: MountainRules = _grid.rules
	var area: Rect2 = _far.area()
	var left_cell: Vector2 = _grid.centre(Vector2i(-rules.apron, 0))
	var top_cell: Vector2 = _grid.centre(Vector2i(rules.columns - 1, rules.rows - 1))
	var bottom_cell: Vector2 = _grid.centre(Vector2i(rules.columns - 1, -rules.pit_rows))
	for point: Vector2 in [left_cell, top_cell, bottom_cell]:
		assert_true(area.has_point(point))
	assert_almost_eq(area.end.y, rules.ground_y + rules.pit_rows * rules.cell, 0.01)


func test_the_shader_picks_the_same_picture_as_the_real_look() -> void:
	var rules: MountainRules = _rules()
	rules.columns = 200
	rules.heavy_per_mille = 120
	rules.pit_heavy_per_mille = 300
	var grid: MountainGrid = MountainGrid.new(rules)
	var heavy: int = 0
	for column: int in rules.columns:
		for row: int in range(-rules.pit_rows, grid.height(column)):
			var id: int = grid.id_at(Vector2i(column, row))
			assert_eq(ThingLook.far_slot(grid, id), ThingLook.slot_of(grid, id), "id %d" % id)
			heavy += int(grid.is_heavy(id))
	assert_gt(heavy, 0, "heavy things were checked too")
	var find: int = grid.id_at(Vector2i(3, 0))
	grid.finds[find] = FindBook.all()[1].id
	assert_eq(ThingLook.far_slot(grid, find), ThingLook.slot_of(grid, find))
	assert_eq(ThingLook.far_slot(grid, grid.clock_id), ThingLook.slot_of(grid, grid.clock_id))


func test_far_colours_come_from_the_table() -> void:
	var table: Image = ThingLook.far_table(_grid)
	for column: int in _grid.rules.columns:
		var at: Vector2i = Vector2i(column, -1)
		var id: int = _grid.id_at(at)
		var expected: Color = table.get_pixel(
			ThingLook.far_slot(_grid, id), ThingLook.far_steps(_grid, id, at.y)
		)
		assert_eq(ThingLook.far_colour(_grid, id, at.y), expected)


func test_the_pit_is_darker_the_deeper() -> void:
	assert_eq(ThingLook.pit_steps(_grid, 0), 0, "the mountain")
	assert_eq(ThingLook.pit_steps(_grid, -1), 1, "just under the ground")
	assert_eq(ThingLook.pit_steps(_grid, -_grid.rules.pit_rows), ThingLook.PIT_STEPS, "the bottom")


func _rules() -> MountainRules:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 20
	rules.rows = 10
	rules.pit_rows = 6
	rules.clock_column = 6
	return rules
