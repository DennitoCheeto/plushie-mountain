class_name Pen
extends RefCounted
## Draws shapes into one mesh instead of onto a canvas item. A gremlin's face, tool or helmet then
## costs one draw call, and every gremlin with the same look shares the same mesh: drawn one shape
## at a time, 200 gremlins needed about 16,000 draw calls a frame.
## Edges get a thin soft fringe, so that they look smooth like antialiased lines.

## Width of the soft fringe outside every edge, in pixels.
const FEATHER: float = 1.0
const ROUND_SEGMENTS: int = 24

var points: PackedVector2Array = []
var colors: PackedColorArray = []


## A filled shape; its outline may run either way round.
func polygon(shape: PackedVector2Array, color: Color) -> void:
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(shape)
	for index: int in triangles:
		points.append(shape[index])
		colors.append(color)
	if triangles.is_empty():
		return
	# The fringe goes outwards, which depends on which way round the outline runs.
	var outwards: float = -1.0 if Geometry2D.is_polygon_clockwise(shape) else 1.0
	for i: int in shape.size():
		var from: Vector2 = shape[i]
		var to: Vector2 = shape[(i + 1) % shape.size()]
		var side: Vector2 = (to - from).orthogonal().normalized() * FEATHER * outwards
		_fade_quad(from, to, side, color)


func oval(centre: Vector2, rx: float, ry: float, color: Color) -> void:
	polygon(Shapes.ellipse(centre, rx, ry, ROUND_SEGMENTS), color)


func circle(centre: Vector2, radius: float, color: Color) -> void:
	oval(centre, radius, radius, color)


func rect(box: Rect2, color: Color) -> void:
	polygon(
		PackedVector2Array(
			[
				box.position,
				Vector2(box.end.x, box.position.y),
				box.end,
				Vector2(box.position.x, box.end.y)
			]
		),
		color
	)


## A box with rounded corners.
func round_box(box: Rect2, radius: float, color: Color) -> void:
	var r: float = minf(radius, minf(box.size.x, box.size.y) / 2.0)
	var corners: Array[Vector2] = [
		box.end - Vector2(r, r),
		Vector2(box.position.x + r, box.end.y - r),
		box.position + Vector2(r, r),
		Vector2(box.end.x - r, box.position.y + r),
	]
	var shape: PackedVector2Array = []
	for corner: int in 4:
		for step: int in 5:
			var angle: float = (corner + step / 4.0) * PI / 2.0
			shape.append(corners[corner] + Vector2.from_angle(angle) * r)
	polygon(shape, color)


## A straight stroke with soft long sides.
func line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	if from.is_equal_approx(to):
		return
	var side: Vector2 = (to - from).orthogonal().normalized()
	var half: Vector2 = side * width / 2.0
	_quad([from + half, to + half, to - half, from - half], color)
	_fade_quad(to + half, from + half, side * FEATHER, color)
	_fade_quad(from - half, to - half, -side * FEATHER, color)


func polyline(path: PackedVector2Array, color: Color, width: float) -> void:
	for i: int in path.size() - 1:
		line(path[i], path[i + 1], color, width)
		if i > 0:
			# A dot in each bend, so that the joints have no gaps.
			polygon(Shapes.ellipse(path[i], width / 2.0, width / 2.0, 8), color)


## A piece of a circle from angle `from` to angle `to`.
func arc(
	centre: Vector2,
	radius: float,
	from: float,
	to: float,
	segments: int,
	color: Color,
	width: float
) -> void:
	var path: PackedVector2Array = []
	for i: int in segments + 1:
		path.append(centre + Vector2.from_angle(lerpf(from, to, float(i) / segments)) * radius)
	polyline(path, color, width)


## Everything drawn so far as one mesh, or null when nothing was drawn.
func mesh() -> ArrayMesh:
	return ThingMesh.to_mesh(points, colors)


func _quad(corners: Array[Vector2], color: Color) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		points.append(corners[index])
		colors.append(color)


## A strip along the edge `from`-`to` that fades from `color` to nothing towards `side`.
func _fade_quad(from: Vector2, to: Vector2, side: Vector2, color: Color) -> void:
	var clear: Color = Color(color, 0.0)
	var corners: Array[Vector2] = [from, to, to + side, from + side]
	var tints: Array[Color] = [color, color, clear, clear]
	for index: int in [0, 1, 2, 0, 2, 3]:
		points.append(corners[index])
		colors.append(tints[index])
