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
## At the bottom half of the pit things are this many steps darker; just under the ground one.
const PIT_STEPS: int = 2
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
## For each junk kind and find (by kind index), the numbers of its pictures in
## `PixelArt.THING_PICTURES`: looking them up by name for every thing drawn was slow (spec 07 §4).
static var _picture_keys: Dictionary[int, PackedInt32Array] = {}
static var _patch_image: Image
static var _far_table: Image


static func kind_of(grid: MountainGrid, id: int) -> ThingKind:
	# First: `_kinds` is read before `_kind_index` would fill it.
	_ensure_kinds()
	return _kinds[_kind_index(grid, id)]


## The big thing (or the clock) this was, even after it broke into junk (`kind_of` then says the
## junk it is now). For a thing that was never heavy, its kind.
static func big_kind_of(grid: MountainGrid, id: int) -> ThingKind:
	_ensure_kinds()
	if (grid.is_heavy(id) or grid.broken.has(id)) and not grid.is_clock(id):
		return _kinds[_junk_count + grid.noise(grid.origin(id), 10) % _heavy_count]
	return kind_of(grid, id)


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
		_shapes[key] = ThingMesh.new(_picture(grid, id).mesh(), scale_by)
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
	steps += pit_steps(grid, at.y)
	if grid.is_heavy(id):
		steps = mini(steps, 1)
	return Color(mini(steps, PixelArt.SHADE_STEPS - 1) / 4.0, top, left, 0.0)


## How many steps darker the pit makes a thing lying in this row: one just under the ground, up to
## `PIT_STEPS` from halfway down (spec 06 §4: the deeper, the darker).
static func pit_steps(grid: MountainGrid, row: int) -> int:
	if row >= 0 or grid.rules.pit_rows == 0:
		return 0
	@warning_ignore("integer_division")
	return mini(1 + (-row - 1) * PIT_STEPS / grid.rules.pit_rows, PIT_STEPS)


## The one colour the thing is drawn with from far away while it lies in `row`: its main colour,
## darkened by the patch it first lay in and by the pit, over the dark behind the mountain by how
## much of its cell the picture covers. `far.gdshader` works out the same from `far_table`.
static func far_colour(grid: MountainGrid, id: int, row: int) -> Color:
	var colours: Image = far_table(grid)
	return colours.get_pixel(slot_of_key(_key(grid, id)), far_steps(grid, id, row))


## How many steps darker the thing is drawn from far away while it lies in `row`.
static func far_steps(grid: MountainGrid, id: int, row: int) -> int:
	if grid.finds.has(id):
		return 0
	var steps: int = FAR_STEPS[_tint_of(grid, grid.origin(id))] + pit_steps(grid, row)
	return mini(steps, PixelArt.SHADE_STEPS - 1)


## Every far colour: one column per picture (`slot_of_key`), one row per step darker.
static func far_table(grid: MountainGrid) -> Image:
	if _far_table != null:
		return _far_table
	_ensure_kinds()
	var slots: int = PixelArt.THING_PICTURES.size() + _heavy_count + 1
	_far_table = Image.create_empty(slots, PixelArt.SHADE_STEPS, false, Image.FORMAT_RGBA8)
	var cell_pixels: float = pow(grid.rules.cell / PixelArt.ART, 2.0)
	for slot: int in slots:
		var picture: Pixels = _picture_of_slot(grid, slot)
		var main: Color = PixelArt.main_colour(picture.sheet, picture.cell)
		var share: float = minf(1.0, PixelArt.coverage(picture.sheet, picture.cell) / cell_pixels)
		for steps: int in PixelArt.SHADE_STEPS:
			var colour: Color = ShadowWall.BEHIND.lerp(PixelArt.shade(main, steps), share)
			_far_table.set_pixel(slot, steps, colour)
	return _far_table


## The column of `far_table` the thing is coloured from far away by.
static func slot_of(grid: MountainGrid, id: int) -> int:
	return slot_of_key(_key(grid, id))


## The column of `far_table` for a picture key (`_key`): the things' pictures (finds among them),
## then the heavy things, then the clock.
static func slot_of_key(key: int) -> int:
	_ensure_kinds()
	var things: int = PixelArt.THING_PICTURES.size()
	if key == CLOCK_KEY:
		return things + _heavy_count
	if key >= HEAVY_KEY:
		return things + key - HEAVY_KEY - _junk_count
	return key


## The column of `far_table` for the thing, worked out the way `far.gdshader` does: only from where
## the thing first lay, and whether it is the clock or a find. The tests keep it equal to the real
## look's `slot_of_key`.
static func far_slot(grid: MountainGrid, id: int) -> int:
	_ensure_kinds()
	var things: int = PixelArt.THING_PICTURES.size()
	if grid.finds.has(id):
		return PixelArt.THING_PICTURES.find("find_" + grid.finds[id])
	if grid.is_clock(id):
		return things + _heavy_count
	var from: Vector2i = grid.origin(id)
	var heavy: bool = (
		from.x >= grid.rules.heavy_first_column
		and grid.noise(from, 9) % 1000 < grid.heavy_per_mille(from.y)
	)
	if heavy:
		return things + grid.noise(from, 10) % _heavy_count
	return junk_slots()[(grid.noise(from, 2) % _junk_count) * 2 + grid.noise(from, 11) % 2]


## For each kind of junk its two pictures' columns of `far_table`, one after the other.
static func junk_slots() -> PackedInt32Array:
	var slots: PackedInt32Array = []
	for kind: ThingKind in ThingBook.junk():
		for picture: String in PixelArt.JUNK_PICTURES[kind.id]:
			slots.append(PixelArt.THING_PICTURES.find(picture))
	return slots


## The patches of light and dark across the far mountain, one pixel per cell where things first
## lay (the pit's bottom row at the top): `far.gdshader` reads the same picture.
static func patch_image(grid: MountainGrid) -> Image:
	var size: Vector2i = Vector2i(grid.rules.columns, grid.rules.rows + grid.rules.pit_rows)
	if _patch_image == null or _patch_image.get_size() != size:
		var patches: FastNoiseLite = FastNoiseLite.new()
		patches.frequency = PATCH_FREQUENCY
		patches.seed = grid.rules.mountain_seed
		_patch_image = patches.get_image(size.x, size.y, false, false, false)
	return _patch_image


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
	if grid.finds.has(id):
		return _key_of(grid, id)
	var known: int = grid.picture_key(id)
	if known < 0:
		known = _key_of(grid, id)
		grid.remember_picture(id, known)
	return known


static func _key_of(grid: MountainGrid, id: int) -> int:
	var index: int = _kind_index(grid, id)
	if index == _clock_index:
		return CLOCK_KEY
	if index >= _junk_count and index < _clock_index:
		return HEAVY_KEY + index
	var keys: PackedInt32Array = _picture_keys[index]
	if keys.size() == 1:
		return keys[0]
	return keys[posmod(grid.noise(grid.origin(id), 11), keys.size())]


## Where on which sheet the thing's picture is.
static func _picture(grid: MountainGrid, id: int) -> Pixels:
	return _picture_of_key(grid, _key(grid, id))


static func _picture_of_key(grid: MountainGrid, key: int) -> Pixels:
	if not _pictures.has(key):
		_ensure_kinds()
		var half_cell: float = grid.rules.cell / 2.0
		if key == CLOCK_KEY:
			var size: Vector2i = PixelArt.image(PixelArt.CLOCK).get_size()
			var lift: float = size.y * PixelArt.ART / 2.0 - half_cell
			_pictures[key] = Pixels.new(PixelArt.CLOCK, Rect2i(Vector2i.ZERO, size), lift)
		elif key >= HEAVY_KEY:
			var lift: float = PixelArt.HEAVY_CELL * PixelArt.ART / 2.0 - half_cell
			var cell: Rect2i = PixelArt.heavy_cell(_kinds[key - HEAVY_KEY].id)
			_pictures[key] = Pixels.new(PixelArt.HEAVY, cell, lift)
		else:
			var cell: Rect2i = PixelArt.thing_cell(PixelArt.THING_PICTURES[key])
			_pictures[key] = Pixels.new(PixelArt.THINGS, cell)
	return _pictures[key]


static func _picture_of_slot(grid: MountainGrid, slot: int) -> Pixels:
	var things: int = PixelArt.THING_PICTURES.size()
	if slot < things:
		return _picture_of_key(grid, slot)
	if slot < things + _heavy_count:
		return _picture_of_key(grid, HEAVY_KEY + _junk_count + slot - things)
	return _picture_of_key(grid, CLOCK_KEY)


static func _ensure_kinds() -> void:
	if not _kinds.is_empty():
		return
	_kinds = ThingBook.junk()
	_junk_count = _kinds.size()
	_kinds.append_array(ThingBook.heavy())
	_heavy_count = _kinds.size() - _junk_count
	_clock_index = _kinds.size()
	_kinds.append(ThingBook.grandfather_clock())
	for kind: ThingKind in FindBook.all():
		_find_index[kind.id] = _kinds.size()
		_kinds.append(kind)
	for index: int in _kinds.size():
		var names: Array = ["find_" + _kinds[index].id]
		if index < _junk_count:
			names = PixelArt.JUNK_PICTURES[_kinds[index].id]
		elif index <= _clock_index:
			continue
		var keys: PackedInt32Array = []
		for name: Variant in names:
			keys.append(PixelArt.THING_PICTURES.find(String(name)))
		_picture_keys[index] = keys


static func _kind_index(grid: MountainGrid, id: int) -> int:
	_ensure_kinds()
	if grid.finds.has(id):
		return _find_index[grid.finds[id]]
	if grid.is_clock(id):
		return _clock_index
	if grid.is_heavy(id):
		return _junk_count + grid.noise(grid.origin(id), 10) % _heavy_count
	return grid.noise(grid.origin(id), 2) % _junk_count


## Mostly the patch the thing first lay in, with a little chance on top.
static func _tint_of(grid: MountainGrid, from: Vector2i) -> int:
	var shade: float = patch_image(grid).get_pixel(from.x, from.y + grid.rules.pit_rows).r
	var patch: float = (shade * 2.0 - 1.0) * 1.6 + 0.5
	var chance: float = (grid.noise(from, 6) % 100) / 100.0 - 0.5
	return clampi(int((patch + chance * 0.35) * FAR_STEPS.size()), 0, FAR_STEPS.size() - 1)
