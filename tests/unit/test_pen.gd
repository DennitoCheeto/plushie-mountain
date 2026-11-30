extends GutTest
## The pen draws shapes into one mesh; every edge gets a soft fringe on its outside.

const SQUARE: Array[Vector2] = [Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)]


func test_nothing_drawn_gives_no_mesh() -> void:
	assert_null(Pen.new().mesh())


func test_a_shape_is_filled_and_becomes_one_mesh() -> void:
	var pen: Pen = Pen.new()
	pen.rect(Rect2(0, 0, 10, 10), Color.RED)
	assert_eq(pen.points.size() % 3, 0, "only whole triangles")
	assert_eq(pen.points.size(), pen.colors.size())
	assert_not_null(pen.mesh())


func test_the_fringe_lies_outside_whichever_way_round_the_outline_runs() -> void:
	var clockwise: PackedVector2Array = PackedVector2Array(SQUARE)
	var other_way: PackedVector2Array = clockwise.duplicate()
	other_way.reverse()
	for outline: PackedVector2Array in [clockwise, other_way]:
		var pen: Pen = Pen.new()
		pen.polygon(outline, Color.WHITE)
		var clear_points: int = 0
		for i: int in pen.points.size():
			if pen.colors[i].a > 0.0:
				continue
			clear_points += 1
			var point: Vector2 = pen.points[i]
			# Outside the 10 by 10 square means further than 5 from its middle along x or y.
			var off: Vector2 = (point - Vector2(5, 5)).abs()
			assert_gt(maxf(off.x, off.y), 5.0, "a fading point lies inside the shape: %s" % point)
		assert_gt(clear_points, 0, "the shape has no soft fringe")


func test_a_line_is_as_wide_as_asked() -> void:
	var pen: Pen = Pen.new()
	pen.line(Vector2(0, 0), Vector2(20, 0), Color.WHITE, 4.0)
	var top: float = 0.0
	for i: int in pen.points.size():
		if pen.colors[i].a > 0.0:
			top = maxf(top, absf(pen.points[i].y))
	assert_almost_eq(top, 2.0, 0.001)
