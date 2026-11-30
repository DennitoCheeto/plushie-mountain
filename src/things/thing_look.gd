class_name ThingLook
extends RefCounted
## What a thing in the mountain looks like. It all follows from its id, so nothing is stored and a
## thing looks the same wherever it falls.

## Brightness steps, darkest first. They form soft patches across the mountain.
const TINTS: PackedFloat32Array = [-0.36, -0.25, -0.14, -0.04, 0.08]
## How small the patches are (larger number = smaller patches).
const PATCH_FREQUENCY: float = 0.045
const MAX_TILT: float = 0.9
## The night look of `felt.gdshader` (its `night` and `fade`), for the far colours.
const FAR_NIGHT: Vector3 = Vector3(0.56, 0.46, 0.80)
const FAR_FADE: float = 0.25

static var _kinds: Array[ThingKind] = []
static var _shapes: Dictionary[Vector3i, ThingMesh] = {}
static var _patches: FastNoiseLite
static var _far_colours: Dictionary[Vector2i, Color] = {}


static func kind_of(grid: MountainGrid, id: int) -> ThingKind:
	return _kinds[_kind_index(grid, id)]


## Where and how the thing lies when it rests in the cell `at`.
static func pose(grid: MountainGrid, id: int, at: Vector2i) -> Transform2D:
	var from: Vector2i = grid.origin(id)
	var tilt: float = ((grid.noise(from, 3) % 1000) / 500.0 - 1.0) * MAX_TILT
	var nudge: Vector2 = Vector2(grid.noise(from, 4) % 9 - 4, grid.noise(from, 5) % 9 - 4)
	return Transform2D(tilt, grid.centre(at) + nudge)


## The drawing of the thing, around its own middle.
static func shape_of(grid: MountainGrid, id: int) -> ThingMesh:
	var index: int = _kind_index(grid, id)
	var tint: int = _tint_of(grid, grid.origin(id))
	var size: float = grid.rules.thing_size
	# Numbers, not text, as the key: this is asked for thousands of times when the view moves.
	var key: Vector3i = Vector3i(index, tint, roundi(size * 10.0))
	if not _shapes.has(key):
		var kind: ThingKind = _kinds[index]
		var scale_by: float = minf(
			size / sqrt(kind.size.x * kind.size.y), size * 1.25 / maxf(kind.size.x, kind.size.y)
		)
		_shapes[key] = ThingMesh.new(kind, scale_by, TINTS[tint])
	return _shapes[key]


## The one colour the thing is drawn with from far away: its main colour in the night look, as the
## felt shader would show it.
static func far_colour(grid: MountainGrid, id: int) -> Color:
	var index: int = _kind_index(grid, id)
	var tint: int = _tint_of(grid, grid.origin(id))
	var key: Vector2i = Vector2i(index, tint)
	if not _far_colours.has(key):
		var colour: Color = _kinds[index].colors[0]
		colour = (
			colour.lightened(TINTS[tint]) if TINTS[tint] >= 0.0 else colour.darkened(-TINTS[tint])
		)
		var light: float = colour.r * 0.3 + colour.g * 0.59 + colour.b * 0.11
		var grey: Color = colour.lerp(Color(light, light, light), FAR_FADE)
		_far_colours[key] = Color(grey.r * FAR_NIGHT.x, grey.g * FAR_NIGHT.y, grey.b * FAR_NIGHT.z)
	return _far_colours[key]


static func _kind_index(grid: MountainGrid, id: int) -> int:
	if _kinds.is_empty():
		_kinds = ThingBook.junk()
	return grid.noise(grid.origin(id), 2) % _kinds.size()


## Mostly the patch the thing first lay in, with a little chance on top.
static func _tint_of(grid: MountainGrid, from: Vector2i) -> int:
	if _patches == null:
		_patches = FastNoiseLite.new()
		_patches.frequency = PATCH_FREQUENCY
		_patches.seed = grid.rules.mountain_seed
	var patch: float = _patches.get_noise_2d(from.x, from.y) * 1.6 + 0.5
	var chance: float = (grid.noise(from, 6) % 100) / 100.0 - 0.5
	return clampi(int((patch + chance * 0.35) * TINTS.size()), 0, TINTS.size() - 1)
