class_name ThingMesh
extends RefCounted
## The pixel-art picture of one ThingKind as a mesh (`PixelArt.mesh_of`), ready to be drawn alone or
## batched with thousands of others, and how much bigger than its ThingKind it counts.

## How much bigger than its ThingKind this drawing is (for `ThingKind.covers`).
var scale_by: float = 1.0

var _mesh: ArrayMesh


func _init(ready: ArrayMesh, new_scale: float) -> void:
	_mesh = ready
	scale_by = new_scale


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
	return _mesh
