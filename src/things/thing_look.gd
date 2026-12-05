class_name ThingLook
extends RefCounted
## What a thing in the mountain looks like. Its picture follows from its id, so nothing is stored
## and a thing looks the same wherever it falls. How dark it is follows from how deep it lies now.

## Brightness patches across the far mountain, darkest first: how many steps darker (`PixelArt.shade`).
const FAR_STEPS: PackedInt32Array = [3, 2, 2, 2, 1]
## How small the patches are (larger number = smaller patches).
const PATCH_FREQUENCY: float = 0.045
## A find is counted this much bigger than junk (for picking it with the pointer).
const FIND_GROWTH: float = 1.3
## How many steps darker a thing is drawn by how many things lie between it and the air
## (spec 05 §8: deeper rows are darker). Deeper than the last entry counts as the last.
const DEPTH_STEPS: PackedInt32Array = [0, 1, 1, 2]
## About one thing in this many below the edge is one step darker still, so the inside is not flat.
const DARKER_ONE_IN: int = 4
## Numbers to tell the pictures apart (cache keys): the things sheet, the heavy things, the clock.
const HEAVY_KEY: int = 1000
const CLOCK_KEY: int = 2000


## A cell on a pixel-art sheet.
class Pixels:
	var sheet: String
	var cell: Rect2i
	## How many world units it is drawn higher than the middle of the thing's cell, so that a
	## picture taller than a cell stands on the cell's bottom.
	var lift: float = 0.0

	func _init(new_sheet: String, new_cell: Rect2i, new_lift: float = 0.0) -> void:
		sheet = new_sheet
		cell = new_cell
		lift = new_lift

	func mesh() -> ArrayMesh:
		return PixelArt.mesh_of(sheet, cell)


## The junk first, then the heavy things, the grandfather clock and the finds (`FindBook`).
static var _kinds: Array[ThingKind] = []
static var _junk_count: int = 0
static var _heavy_count: int = 0
static var _clock_index: int = 0
static var _find_index: Dictionary[StringName, int] = {}
static var _shapes: Dictionary[int, ThingMesh] = {}
static var _pictures: Dictionary[int, Pixels] = {}
static var _patches: FastNoiseLite
static var _far_colours: Dictionary[Vector2i, Color] = {}


static func kind_of(grid: MountainGrid, id: int) -> ThingKind:
	return _kinds[_kind_index(grid, id)]


## Where and how the thing lies when it rests in the cell `at`.
static func pose(grid: MountainGrid, id: int, at: Vector2i) -> Transform2D:
	var from: Vector2i = grid.origin(id)
	# Pixel art lies upright and moves by whole art pixels, so that its pixels stay square.
	var nudge: Vector2 = Vector2(grid.noise(from, 4) % 3 - 1, grid.noise(from, 5) % 3 - 1)
	var lift: float = _picture(grid, id).lift
	return Transform2D(0.0, grid.centre(at) + nudge * PixelArt.ART - Vector2(0.0, lift))


## The drawing of the thing, around its own middle.
static func shape_of(grid: MountainGrid, id: int) -> ThingMesh:
	var key: int = _key(grid, id)
	if not _shapes.has(key):
		var index: int = _kind_index(grid, id)
		var growth: float = 1.0
		if index > _clock_index:
			growth = FIND_GROWTH
		elif index == _clock_index:
			growth = grid.rules.clock_growth
		elif index >= _junk_count:
			growth = grid.rules.heavy_growth
		var size: float = grid.rules.thing_size * growth
		var kind: ThingKind = _kinds[index]
		var scale_by: float = minf(
			size / sqrt(kind.size.x * kind.size.y), size * 1.25 / maxf(kind.size.x, kind.size.y)
		)
		_shapes[key] = ThingMesh.of_mesh(_picture(grid, id).mesh(), scale_by)
	return _shapes[key]


## How the thing is drawn while it lies in the cell `at`, for `shade.gdshader`: r is how many steps
## darker (/ 4), g says that its top sees the sky and b that its left side does (the low sun lights
## them). A find is always bright, a heavy thing and the clock stay easy to see.
static func look(grid: MountainGrid, id: int, at: Vector2i) -> Color:
	var top: float = float(not grid.is_solid(at + Vector2i(0, 1)))
	var left: float = float(not grid.is_solid(at + Vector2i.LEFT))
	if grid.finds.has(id):
		return Color(0.0, 1.0, 1.0, 0.0)
	var depth: int = grid.depth(at, DEPTH_STEPS.size() - 1)
	var steps: int = DEPTH_STEPS[depth]
	if depth > 0 and grid.noise(grid.origin(id), 12) % DARKER_ONE_IN == 0:
		steps += 1
	if grid.is_heavy(id):
		steps = mini(steps, 1)
	return Color(mini(steps, PixelArt.SHADE_STEPS - 1) / 4.0, top, left, 0.0)


## The one colour the thing is drawn with from far away: its main colour, darkened by the patch it
## lies in, over the dark behind the mountain by how much of its cell the picture covers.
static func far_colour(grid: MountainGrid, id: int) -> Color:
	var key: int = _key(grid, id)
	var steps: int = FAR_STEPS[_tint_of(grid, grid.origin(id))]
	if grid.finds.has(id):
		steps = 0
	var at: Vector2i = Vector2i(key, steps)
	if not _far_colours.has(at):
		var picture: Pixels = _picture(grid, id)
		var main: Color = PixelArt.shade(PixelArt.main_colour(picture.sheet, picture.cell), steps)
		var cell_pixels: float = pow(grid.rules.cell / PixelArt.ART, 2.0)
		var share: float = minf(1.0, PixelArt.coverage(picture.sheet, picture.cell) / cell_pixels)
		_far_colours[at] = ShadowWall.BEHIND.lerp(main, share)
	return _far_colours[at]


## The name of the picture the thing is drawn as: one of two for each kind of junk, its own for a
## find, a heavy thing and the clock.
static func picture_name(grid: MountainGrid, id: int) -> String:
	var index: int = _kind_index(grid, id)
	var kind: ThingKind = _kinds[index]
	if index > _clock_index:
		return "find_" + kind.id
	if index >= _junk_count:
		return kind.id
	var pictures: Array = PixelArt.JUNK_PICTURES[kind.id]
	return String(pictures[posmod(grid.noise(grid.origin(id), 11), pictures.size())])


## A number for the thing's picture, the same for every thing drawn alike.
static func _key(grid: MountainGrid, id: int) -> int:
	var index: int = _kind_index(grid, id)
	if index == _clock_index:
		return CLOCK_KEY
	if index >= _junk_count and index < _clock_index:
		return HEAVY_KEY + index
	return PixelArt.THING_PICTURES.find(picture_name(grid, id))


## Where on which sheet the thing's picture is.
static func _picture(grid: MountainGrid, id: int) -> Pixels:
	var key: int = _key(grid, id)
	if not _pictures.has(key):
		var half_cell: float = grid.rules.cell / 2.0
		if key == CLOCK_KEY:
			var size: Vector2i = PixelArt.image(PixelArt.CLOCK).get_size()
			var lift: float = size.y * PixelArt.ART / 2.0 - half_cell
			_pictures[key] = Pixels.new(PixelArt.CLOCK, Rect2i(Vector2i.ZERO, size), lift)
		elif key >= HEAVY_KEY:
			var lift: float = PixelArt.HEAVY_CELL * PixelArt.ART / 2.0 - half_cell
			var cell: Rect2i = PixelArt.heavy_cell(picture_name(grid, id))
			_pictures[key] = Pixels.new(PixelArt.HEAVY, cell, lift)
		else:
			var cell: Rect2i = PixelArt.thing_cell(PixelArt.THING_PICTURES[key])
			_pictures[key] = Pixels.new(PixelArt.THINGS, cell)
	return _pictures[key]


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
	return clampi(int((patch + chance * 0.35) * FAR_STEPS.size()), 0, FAR_STEPS.size() - 1)
