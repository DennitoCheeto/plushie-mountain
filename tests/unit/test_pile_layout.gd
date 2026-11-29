extends GutTest
## The start layout is a mound inside the play space.


func test_gives_the_asked_number_between_floor_and_ceiling() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var spots: PackedVector2Array = PileLayout.positions(400, Pile.AREA, Pile.CELL * 1.25, rng)
	assert_eq(spots.size(), 400)
	for spot: Vector2 in spots:
		assert_between(spot.x, Pile.AREA.position.x, Pile.AREA.end.x)
		assert_between(spot.y, Pile.CEILING, Pile.AREA.end.y)


func test_bottom_row_is_widest() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var spots: PackedVector2Array = PileLayout.positions(400, Pile.AREA, Pile.CELL, rng)
	var rows: Dictionary[float, int] = {}
	for spot: Vector2 in spots:
		rows[spot.y] = rows.get(spot.y, 0) + 1
	var heights: Array = rows.keys()
	heights.sort()
	var top_row: float = heights[0]
	var bottom_row: float = heights[-1]
	assert_gt(rows[bottom_row], rows[top_row])
