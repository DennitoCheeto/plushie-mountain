class_name ThingMesh
extends RefCounted
## The triangles of one ThingKind (shade, fill, outline, lines), ready to be drawn alone or
## baked together with thousands of others. The `simple` version has the fills only.

const FELT: Shader = preload("res://src/things/felt.gdshader")
const OUTLINE_DARKEN: float = 0.4
const SHADE_DARKEN: float = 0.45
const SHADE_OFFSET: Vector2 = Vector2(1.5, 3.5)
const LINE_WIDTH: float = 2.0

static var _felt: ShaderMaterial

## How much bigger than its ThingKind this drawing is.
var scale_by: float = 1.0
var points: PackedVector2Array = []
var colors: PackedColorArray = []

var _mesh: ArrayMesh


## `tint` above 0 brightens, below 0 darkens.
func _init(
	kind: ThingKind = null, new_scale: float = 1.0, tint: float = 0.0, simple: bool = false
) -> void:
	scale_by = new_scale
	if kind == null:
		return
	var grow: Transform2D = Transform2D().scaled(Vector2.ONE * scale_by)
	for i: int in kind.parts.size():
		var shape: PackedVector2Array = grow * kind.parts[i]
		var color: Color = _tinted(kind.colors[i], tint)
		if not simple:
			_fill(Transform2D(0.0, SHADE_OFFSET) * shape, color.darkened(SHADE_DARKEN))
		_fill(shape, color)
		if not simple:
			var outline: PackedVector2Array = shape.duplicate()
			outline.append(shape[0])
			_stroke(outline, color.darkened(OUTLINE_DARKEN))
	if simple:
		return
	for i: int in kind.lines.size():
		_stroke(grow * kind.lines[i], _tinted(kind.line_colors[i], tint))


## A drawing that is already a mesh (pixel art, `PixelArt.mesh_of`). `new_scale` is how much bigger
## than its ThingKind it counts, for `ThingKind.covers`.
static func of_mesh(ready: ArrayMesh, new_scale: float) -> ThingMesh:
	var result: ThingMesh = ThingMesh.new(null, new_scale)
	result._mesh = ready
	return result


## The felt grain every thing is drawn with.
static func felt() -> ShaderMaterial:
	if _felt == null:
		_felt = ShaderMaterial.new()
		_felt.shader = FELT
	return _felt


## A mesh of these triangles, or null when there are none. `from_uvs` (optional) go with the points.
static func to_mesh(
	from_points: PackedVector2Array,
	from_colors: PackedColorArray,
	from_uvs: PackedVector2Array = PackedVector2Array()
) -> ArrayMesh:
	if from_points.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = from_points
	arrays[Mesh.ARRAY_COLOR] = from_colors
	if not from_uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = from_uvs
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


## This drawing alone.
func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = to_mesh(points, colors)
	return _mesh


func _tinted(color: Color, tint: float) -> Color:
	return color.lightened(tint) if tint >= 0.0 else color.darkened(-tint)


func _fill(shape: PackedVector2Array, color: Color) -> void:
	for index: int in Geometry2D.triangulate_polygon(shape):
		points.append(shape[index])
		colors.append(color)


func _stroke(path: PackedVector2Array, color: Color) -> void:
	for i: int in path.size() - 1:
		var side: Vector2 = (path[i + 1] - path[i]).orthogonal().normalized() * LINE_WIDTH / 2.0
		var corners: PackedVector2Array = [
			path[i] + side, path[i + 1] + side, path[i + 1] - side, path[i] - side
		]
		for index: int in [0, 1, 2, 0, 2, 3]:
			points.append(corners[index])
			colors.append(color)
