class_name ThingLook
extends RefCounted
## What a thing in the mountain looks like. It all follows from its id, so nothing is stored and a
## thing looks the same wherever it falls.

## Brightness steps, darkest first. They form soft patches across the mountain.
const TINTS: PackedFloat32Array = [-0.36, -0.25, -0.14, -0.04, 0.08]
## How small the patches are (larger number = smaller patches).
const PATCH_FREQUENCY: float = 0.045
## A find is drawn this much bigger than junk.
const FIND_GROWTH: float = 1.3


## A cell on a pixel-art sheet.
class Pixels:
	var sheet: String
	var cell: Rect2i

	func _init(new_sheet: String, new_cell: Rect2i) -> void:
		sheet = new_sheet
		cell = new_cell

	func mesh() -> ArrayMesh:
		return PixelArt.mesh_of(sheet, cell)


## The junk first, then the heavy things, the grandfather clock and the finds (`FindBook`).
static var _kinds: Array[ThingKind] = []
static var _junk_count: int = 0
static var _heavy_count: int = 0
static var _clock_index: int = 0
static var _find_index: Dictionary[StringName, int] = {}
static var _shapes: Dictionary[Vector3i, ThingMesh] = {}
static var _patches: FastNoiseLite
static var _far_colours: Dictionary[Vector2i, Color] = {}


static func kind_of(grid: MountainGrid, id: int) -> ThingKind:
	return _kinds[_kind_index(grid, id)]


## Where and how the thing lies when it rests in the cell `at`.
static func pose(grid: MountainGrid, id: int, at: Vector2i) -> Transform2D:
	var from: Vector2i = grid.origin(id)
	# Pixel art lies upright and moves by whole art pixels, so that its pixels stay square.
	var nudge: Vector2 = Vector2(grid.noise(from, 4) % 3 - 1, grid.noise(from, 5) % 3 - 1)
	return Transform2D(0.0, grid.centre(at) + nudge * PixelArt.ART)


## The drawing of the thing, around its own middle.
static func shape_of(grid: MountainGrid, id: int) -> ThingMesh:
	var index: int = _kind_index(grid, id)
	# A find is always drawn in its brightest colours, a heavy thing a little brighter than junk.
	var tint: int = _tint_of(grid, grid.origin(id))
	var growth: float = 1.0
	if index > _clock_index:
		tint = TINTS.size() - 1
		growth = FIND_GROWTH
	elif index == _clock_index:
		tint = TINTS.size() - 1
		growth = grid.rules.clock_growth
	elif index >= _junk_count:
		tint = TINTS.size() - 2
		growth = grid.rules.heavy_growth
	var size: float = grid.rules.thing_size * growth
	# Numbers, not text, as the key: this is asked for thousands of times when the view moves.
	var key: Vector3i = Vector3i(index, tint, roundi(size * 10.0))
	if not _shapes.has(key):
		var kind: ThingKind = _kinds[index]
		var scale_by: float = minf(
			size / sqrt(kind.size.x * kind.size.y), size * 1.25 / maxf(kind.size.x, kind.size.y)
		)
		_shapes[key] = ThingMesh.of_mesh(_pixels(index, tint).mesh(), scale_by)
	return _shapes[key]


## The one colour the thing is drawn with from far away: its main colour over the dark behind the
## mountain, by how much of its cell the picture covers (as it looks from close by, on average).
static func far_colour(grid: MountainGrid, id: int) -> Color:
	var index: int = _kind_index(grid, id)
	var tint: int = _tint_of(grid, grid.origin(id))
	var key: Vector2i = Vector2i(index, tint)
	if not _far_colours.has(key):
		var picture: Pixels = _pixels(index, tint)
		var main: Color = PixelArt.main_colour(picture.sheet, picture.cell)
		var cell_pixels: float = pow(grid.rules.cell / PixelArt.ART, 2.0)
		var share: float = minf(1.0, PixelArt.coverage(picture.sheet, picture.cell) / cell_pixels)
		_far_colours[key] = ShadowWall.BEHIND.lerp(main, share)
	return _far_colours[key]


## Where on which sheet the picture of a kind (by index) in a shade is.
static func _pixels(index: int, tint: int) -> Pixels:
	if index == _clock_index:
		return Pixels.new(
			PixelArt.CLOCK, Rect2i(Vector2i.ZERO, PixelArt.image(PixelArt.CLOCK).get_size())
		)
	# Finds are always drawn in the brightest shade.
	var shade: int = PixelArt.SHADES - 1 if index > _clock_index else tint
	return Pixels.new(PixelArt.THINGS, PixelArt.thing_cell(_kinds[index].id, index, shade))


static func _kind_index(grid: MountainGrid, id: int) -> int:
	if _kinds.is_empty():
		_kinds = ThingBook.junk()
		_junk_count = _kinds.size()
		_kinds.append_array(ThingBook.heavy())
		_heavy_count = _kinds.size() - _junk_count
		_clock_index = _kinds.size()
		_kinds.append(ThingBook.grandfather_clock())
		for kind: ThingKind in FindBook.all():
			_find_index[kind.id] = _kinds.size()
			_kinds.append(kind)
	if grid.finds.has(id):
		return _find_index[grid.finds[id]]
	if grid.is_clock(id):
		return _clock_index
	if grid.is_heavy(id):
		return _junk_count + grid.noise(grid.origin(id), 10) % _heavy_count
	return grid.noise(grid.origin(id), 2) % _junk_count


## Mostly the patch the thing first lay in, with a little chance on top.
static func _tint_of(grid: MountainGrid, from: Vector2i) -> int:
	if _patches == null:
		_patches = FastNoiseLite.new()
		_patches.frequency = PATCH_FREQUENCY
		_patches.seed = grid.rules.mountain_seed
	var patch: float = _patches.get_noise_2d(from.x, from.y) * 1.6 + 0.5
	var chance: float = (grid.noise(from, 6) % 100) / 100.0 - 0.5
	return clampi(int((patch + chance * 0.35) * TINTS.size()), 0, TINTS.size() - 1)
