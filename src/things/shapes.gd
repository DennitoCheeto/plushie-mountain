class_name Shapes
extends RefCounted
## Builds outlines as polygons.


static func ellipse(center: Vector2, rx: float, ry: float, steps: int = 18) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for i: int in steps:
		var angle: float = TAU * i / steps
		result.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return result


static func circle(center: Vector2, radius: float) -> PackedVector2Array:
	return ellipse(center, radius, radius)


static func box(center: Vector2, width: float, height: float) -> PackedVector2Array:
	var half: Vector2 = Vector2(width, height) / 2.0
	return PackedVector2Array(
		[
			center + Vector2(-half.x, -half.y),
			center + Vector2(half.x, -half.y),
			center + Vector2(half.x, half.y),
			center + Vector2(-half.x, half.y),
		]
	)


## Polygon from plain numbers: [x1, y1, x2, y2, ...].
static func points(numbers: PackedFloat32Array) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for i: int in range(0, numbers.size() - 1, 2):
		result.append(Vector2(numbers[i], numbers[i + 1]))
	return result


static func star(outer: float, inner: float, tips: int = 5) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for i: int in tips * 2:
		var radius: float = outer if i % 2 == 0 else inner
		result.append(Vector2.UP.rotated(PI * i / tips) * radius)
	return result
