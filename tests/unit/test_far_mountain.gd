extends GutTest
## The far picture has one pixel per cell: the thing's colour, or clear for air. Changed columns are
## painted again only while the picture is shown.

var _grid: MountainGrid
var _far: FarMountain


func before_each() -> void:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 20
	rules.rows = 10
	_grid = MountainGrid.new(rules)
	_far = FarMountain.new(_grid)
	add_child_autofree(_far)
	_far.visible = true
	await wait_process_frames(1)


func test_every_cell_shows_its_thing_or_air() -> void:
	for column: int in range(-_grid.rules.apron, _grid.rules.columns):
		for row: int in _grid.rules.rows:
			var at: Vector2i = Vector2i(column, row)
			if _grid.is_solid(at):
				var colour: Color = ThingLook.far_colour(_grid, _grid.id_at(at))
				assert_true(_close(_far.colour_at(at), colour), "wrong colour at %s" % at)
			else:
				assert_eq(_far.colour_at(at).a, 0.0, "air should be clear at %s" % at)


func test_a_removed_thing_disappears_from_the_picture() -> void:
	var top: Vector2i = Vector2i(0, _grid.height(0) - 1)
	assert_gt(_far.colour_at(top).a, 0.0)
	assert_true(_grid.remove(top))
	_far.mark(0)
	await wait_process_frames(1)
	assert_eq(_far.colour_at(top).a, 0.0)


func test_a_hidden_picture_waits_until_it_is_shown() -> void:
	var top: Vector2i = Vector2i(0, _grid.height(0) - 1)
	_far.visible = false
	assert_true(_grid.remove(top))
	_far.mark(0)
	await wait_process_frames(1)
	assert_gt(_far.colour_at(top).a, 0.0, "painted while hidden")
	_far.visible = true
	await wait_process_frames(1)
	assert_eq(_far.colour_at(top).a, 0.0)


func test_the_picture_covers_the_mountain_in_the_world() -> void:
	var rules: MountainRules = _grid.rules
	var corner: Vector2 = _far.position
	var size: Vector2 = Vector2(_far.image.get_size()) * _far.scale
	var left_cell: Vector2 = _grid.centre(Vector2i(-rules.apron, 0))
	var right_cell: Vector2 = _grid.centre(Vector2i(rules.columns - 1, rules.rows - 1))
	assert_true(Rect2(corner, size).has_point(left_cell))
	assert_true(Rect2(corner, size).has_point(right_cell))
	assert_almost_eq(corner.y + size.y, rules.ground_y, 0.01, "the picture stands on the ground")


## The picture keeps 8 bits per channel, so colours match to within one step.
func _close(a: Color, b: Color) -> bool:
	var step: float = 1.0 / 255.0
	return (
		absf(a.r - b.r) <= step
		and absf(a.g - b.g) <= step
		and absf(a.b - b.b) <= step
		and absf(a.a - b.a) <= step
	)
