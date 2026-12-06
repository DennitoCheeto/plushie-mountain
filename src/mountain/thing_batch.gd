class_name ThingBatch
extends MultiMeshInstance2D
## Every thing of one shape in one draw call. Each thing is an instance with its own pose and look
## (how deep it lies, see `shade.gdshader`); a removed thing's slot is filled with the last one, so
## the used slots stay packed at the front.
## One draw call per thing made more than about 2,000 things on screen too slow.

## How many slots are added when the batch is full, at least.
const GROW: int = 64
## Numbers per slot in the multimesh buffer: a 2D pose (8) and the look (4).
const STRIDE: int = 12

## The id of the thing in each used slot.
var ids: PackedInt64Array = []


func _init(shape: ArrayMesh) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.mesh = shape
	multimesh.instance_count = GROW
	multimesh.visible_instance_count = 0
	use_parent_material = true


## Adds a thing; returns its slot.
func add(id: int, pose: Transform2D, look: Color = Color(0, 0, 0, 0)) -> int:
	var slot: int = ids.size()
	if slot >= multimesh.instance_count:
		_grow()
	ids.append(id)
	multimesh.visible_instance_count = ids.size()
	multimesh.set_instance_transform_2d(slot, pose)
	multimesh.set_instance_custom_data(slot, look)
	return slot


func place(slot: int, pose: Transform2D) -> void:
	multimesh.set_instance_transform_2d(slot, pose)


func set_look(slot: int, look: Color) -> void:
	multimesh.set_instance_custom_data(slot, look)


func look(slot: int) -> Color:
	return multimesh.get_instance_custom_data(slot)


## Takes the thing out of its slot. Returns the id of the thing that moved into that slot, or -1.
func remove(slot: int) -> int:
	var last: int = ids.size() - 1
	var moved: int = -1
	if slot != last:
		moved = ids[last]
		ids[slot] = moved
		multimesh.set_instance_transform_2d(slot, multimesh.get_instance_transform_2d(last))
		multimesh.set_instance_custom_data(slot, multimesh.get_instance_custom_data(last))
	ids.resize(last)
	multimesh.visible_instance_count = ids.size()
	return moved


func count() -> int:
	return ids.size()


## Empties every slot (for a batch that is filled again each frame).
func clear() -> void:
	ids.clear()
	multimesh.visible_instance_count = 0


## More slots. Changing the count clears all poses, so they are put back afterwards.
func _grow() -> void:
	var poses: PackedFloat32Array = multimesh.buffer
	var old: int = multimesh.instance_count
	multimesh.visible_instance_count = -1
	multimesh.instance_count = old + maxi(GROW, old)
	if poses.is_empty():
		# Without a renderer (headless tests) there are no poses to keep.
		return
	poses.resize(multimesh.instance_count * STRIDE)
	multimesh.buffer = poses
