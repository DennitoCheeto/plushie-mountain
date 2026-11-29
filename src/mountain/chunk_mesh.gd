class_name ChunkMesh
extends RefCounted
## Bakes one square block of the mountain into two meshes: the wall behind the things, and the
## things themselves. One mesh per block keeps thousands of things cheap to draw.

## The shadow between buried things.
const BEHIND: Color = Color("#3a2f37")
## Brightness steps, darkest first. They form soft patches across the mountain.
const TINTS: PackedFloat32Array = [-0.36, -0.25, -0.14, -0.04, 0.08]
## How small the patches are (larger number = smaller patches).
const PATCH_FREQUENCY: float = 0.045
const MAX_TILT: float = 0.9
const SQUARE: PackedVector2Array = [
	Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)
]

static var _kinds: Array[ThingKind] = []
static var _shapes: Dictionary[StringName, ThingMesh] = {}
static var _patches: FastNoiseLite


static func kind_of(grid: MountainGrid, at: Vector2i) -> ThingKind:
	if _kinds.is_empty():
		_kinds = ThingBook.junk()
	return _kinds[grid.noise(at, 2) % _kinds.size()]


## Where and how the thing in this cell lies.
static func pose(grid: MountainGrid, at: Vector2i) -> Transform2D:
	var tilt: float = ((grid.noise(at, 3) % 1000) / 500.0 - 1.0) * MAX_TILT
	var nudge: Vector2 = Vector2(grid.noise(at, 4) % 9 - 4, grid.noise(at, 5) % 9 - 4)
	return Transform2D(tilt, grid.centre(at) + nudge)


## The drawing of the thing in this cell, around its own middle.
static func shape_of(grid: MountainGrid, at: Vector2i, simple: bool) -> ThingMesh:
	var kind: ThingKind = kind_of(grid, at)
	var tint: int = _tint_of(grid, at)
	var size: float = grid.rules.thing_size
	var key: StringName = StringName("%s %d %s %.1f" % [kind.id, tint, simple, size])
	if not _shapes.has(key):
		var scale_by: float = minf(
			size / sqrt(kind.size.x * kind.size.y), size * 1.25 / maxf(kind.size.x, kind.size.y)
		)
		_shapes[key] = ThingMesh.new(kind, scale_by, TINTS[tint], simple)
	return _shapes[key]


## The things of the block at `chunk`, except the one at `lifted`. Null when there are none.
static func things(
	grid: MountainGrid, chunk: Vector2i, simple: bool, lifted: Vector2i
) -> ArrayMesh:
	var cells: Array[Vector2i] = []
	for at: Vector2i in cells_of(grid, chunk):
		if grid.is_solid(at) and at != lifted:
			cells.append(at)
	# A shuffled but repeatable drawing order.
	cells.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool: return grid.noise(a, 7) < grid.noise(b, 7)
	)
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	for at: Vector2i in cells:
		var shape: ThingMesh = shape_of(grid, at, simple)
		points.append_array(pose(grid, at) * shape.points)
		colors.append_array(shape.colors)
	return ThingMesh.to_mesh(points, colors)


## Shadow squares behind the buried things, so no sky shows through the inside. Things at the
## edge get none, and neither do dug-out cells: there you see a real dent. Null when empty.
static func wall(grid: MountainGrid, chunk: Vector2i) -> ArrayMesh:
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	var half: float = grid.rules.cell / 2.0
	for at: Vector2i in cells_of(grid, chunk):
		if not grid.is_solid(at) or grid.is_reachable(at):
			continue
		var middle: Vector2 = grid.centre(at)
		for corner: Vector2 in SQUARE:
			points.append(middle + corner * half)
			colors.append(BEHIND)
	return ThingMesh.to_mesh(points, colors)


## Mostly the patch the cell lies in, with a little chance on top.
static func _tint_of(grid: MountainGrid, at: Vector2i) -> int:
	if _patches == null:
		_patches = FastNoiseLite.new()
		_patches.frequency = PATCH_FREQUENCY
		_patches.seed = grid.rules.mountain_seed
	var patch: float = _patches.get_noise_2d(at.x, at.y) * 1.6 + 0.5
	var chance: float = (grid.noise(at, 6) % 100) / 100.0 - 0.5
	return clampi(int((patch + chance * 0.35) * TINTS.size()), 0, TINTS.size() - 1)


static func cells_of(grid: MountainGrid, chunk: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var side: int = grid.rules.chunk_cells
	for row: int in range(chunk.y * side, (chunk.y + 1) * side):
		for column: int in range(chunk.x * side, (chunk.x + 1) * side):
			result.append(Vector2i(column, row))
	return result
