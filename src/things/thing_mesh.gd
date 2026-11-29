class_name ThingMesh
extends RefCounted
## Turns a ThingKind into one mesh (shade, fill, outline, lines). Drawing 400 meshes is far
## cheaper than drawing every polygon and outline of 400 things.

const OUTLINE_DARKEN: float = 0.4
const SHADE_DARKEN: float = 0.45
const SHADE_OFFSET: Vector2 = Vector2(1.5, 3.5)
const LINE_WIDTH: float = 2.0

static var _cache: Dictionary[StringName, ArrayMesh] = {}

var _points: PackedVector2Array = []
var _colors: PackedColorArray = []


static func of(kind: ThingKind, scale_by: float) -> ArrayMesh:
	var key: StringName = StringName("%s@%.2f" % [kind.id, scale_by])
	if not _cache.has(key):
		_cache[key] = ThingMesh.new()._build(kind, scale_by)
	return _cache[key]


func _build(kind: ThingKind, scale_by: float) -> ArrayMesh:
	var grow: Transform2D = Transform2D().scaled(Vector2.ONE * scale_by)
	for i: int in kind.parts.size():
		var shape: PackedVector2Array = grow * kind.parts[i]
		var color: Color = kind.colors[i]
		_fill(Transform2D(0.0, SHADE_OFFSET) * shape, color.darkened(SHADE_DARKEN))
		_fill(shape, color)
		var outline: PackedVector2Array = shape.duplicate()
		outline.append(shape[0])
		_stroke(outline, color.darkened(OUTLINE_DARKEN))
	for i: int in kind.lines.size():
		_stroke(grow * kind.lines[i], kind.line_colors[i])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _fill(shape: PackedVector2Array, color: Color) -> void:
	for index: int in Geometry2D.triangulate_polygon(shape):
		_points.append(shape[index])
		_colors.append(color)


func _stroke(path: PackedVector2Array, color: Color) -> void:
	for i: int in path.size() - 1:
		var side: Vector2 = (path[i + 1] - path[i]).orthogonal().normalized() * LINE_WIDTH / 2.0
		var corners: PackedVector2Array = [
			path[i] + side, path[i + 1] + side, path[i + 1] - side, path[i] - side
		]
		for index: int in [0, 1, 2, 0, 2, 3]:
			_points.append(corners[index])
			_colors.append(color)
