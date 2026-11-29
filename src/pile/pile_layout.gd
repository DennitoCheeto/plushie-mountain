class_name PileLayout
extends RefCounted
## Where the things start: a mound, widest at the bottom.

## Each row up holds this many fewer things (on average).
const NARROWING: float = 0.3


## `count` start positions inside `area`, bottom row first, standing on the area's lower edge.
static func positions(
	count: int, area: Rect2, cell: Vector2, rng: RandomNumberGenerator
) -> PackedVector2Array:
	var result: PackedVector2Array = []
	var widest: int = int(area.size.x / cell.x)
	var row: int = 0
	while result.size() < count:
		var in_row: int = maxi(widest - int(row * NARROWING), 4)
		var left: float = area.get_center().x - (in_row - 1) * cell.x / 2.0
		for i: int in mini(in_row, count - result.size()):
			var x: float = left + i * cell.x + rng.randf_range(-4.0, 4.0)
			result.append(Vector2(x, area.end.y - cell.y * (row + 0.5)))
		row += 1
	return result
