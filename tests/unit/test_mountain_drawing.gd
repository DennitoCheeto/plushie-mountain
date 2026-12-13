extends GutTest
## #65: the mountain lines its drawings up once a frame, and a fist, stomp or crater looks through
## its circle once. Both must give exactly what doing it thing by thing gave.

const RULES: MountainRules = preload("res://data/mountain_rules.tres")

var _mountain: Mountain


func before_each() -> void:
	_mountain = Mountain.new(RULES)
	add_child_autofree(_mountain)


func test_a_circle_comes_loose_nearest_first_as_before() -> void:
	for strong: bool in [false, true]:
		var mountain: Mountain = Mountain.new(RULES)
		add_child_autofree(mountain)
		var grid: MountainGrid = MountainGrid.new(RULES)
		var centre: Vector2 = mountain.grid.centre(Vector2i(mountain.grid.face(3) + 2, 3))
		var taken: Array[int] = []
		var each: Callable = func(_kind: ThingKind, flyer: MeshInstance2D) -> void:
			taken.append(flyer.get_meta(Mountain.THING))
			flyer.free()
		assert_eq(mountain.loosen(centre, 330.0, 40, each, strong), 40)
		assert_eq(taken, _loosen_one_by_one(grid, centre, 330.0, 40, strong), "strong: %s" % strong)


func test_many_things_taken_from_one_column_in_one_frame_all_fall_into_place() -> void:
	var grid: MountainGrid = _mountain.grid
	var column: int = grid.face(0)
	while grid.height(column) < 12:
		column += 1
	var above: int = grid.id_at(Vector2i(column, 6))
	for i: int in 5:
		assert_true(_mountain.remove(Vector2i(column, 0), true))
	assert_false(_mountain.is_resting(above), "already on its way down in the same frame")
	assert_gt(_mountain.moving_count(), 0)
	for frame: int in 6000:
		if _mountain.is_still():
			break
		_mountain._process(1.0 / 60.0)
	assert_true(_mountain.is_still())
	var checked: int = 0
	for row: int in grid.height(column):
		var id: int = grid.id_at(Vector2i(column, row))
		if _mountain.is_drawn(id):
			var goal: Transform2D = ThingLook.pose(grid, id, Vector2i(column, row))
			var drawn: Transform2D = _mountain.drawn_pose(id)
			assert_almost_eq(drawn.origin, goal.origin, Vector2.ONE * 0.01, "row %d" % row)
			checked += 1
	assert_gt(checked, 3, "the column is in view")


## What `Mountain.loosen` did before #65: look through the whole circle for every thing taken.
func _loosen_one_by_one(
	grid: MountainGrid, centre: Vector2, radius: float, most: int, strong: bool
) -> Array[int]:
	var cells: int = ceili(radius / grid.rules.cell)
	var middle: Vector2i = grid.cell_at(centre)
	var taken: Array[int] = []
	for i: int in most:
		var best: Vector2i = Mountain.NONE
		var best_distance: float = radius
		for row: int in range(-cells, cells + 1):
			for column: int in range(-cells, cells + 1):
				var at: Vector2i = middle + Vector2i(column, row)
				if not grid.can_take(at, strong):
					continue
				var distance: float = grid.centre(at).distance_to(centre)
				if distance <= best_distance:
					best = at
					best_distance = distance
		if best == Mountain.NONE:
			break
		taken.append(grid.id_at(best))
		grid.remove(best)
	return taken


## The circle of a punch (#124): nearest first; of two just as near the higher one first, then the
## one further in. The engine sorts it now; this is the order it always had.
func test_a_punch_takes_its_circle_nearest_first() -> void:
	var mountain: Mountain = Mountain.new(MountainRules.new())
	autofree(mountain)
	var grid: MountainGrid = mountain.grid
	# The middle of a cell has many cells just as near; the other point has none.
	var aside: Vector2 = grid.centre(Vector2i(31, 4)) + Vector2(3, 5)
	for centre: Vector2 in [grid.centre(Vector2i(20, 9)), aside]:
		var radius: float = grid.rules.cell * 4.3
		var expected: Array[Vector2i] = mountain._cells_in_circle(centre, radius)
		assert_gt(expected.size(), 40)
		var nearer: Callable = func(a: Vector2i, b: Vector2i) -> bool:
			var to_a: float = grid.centre(a).distance_to(centre)
			var to_b: float = grid.centre(b).distance_to(centre)
			if to_a != to_b:
				return to_a < to_b
			return a.y > b.y if a.y != b.y else a.x > b.x
		expected.sort_custom(nearer)
		assert_eq(mountain._cells_within(centre, radius), expected)
		assert_eq(mountain._cells_within(centre, radius), expected, "asked again, the same")
