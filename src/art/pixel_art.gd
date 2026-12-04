class_name PixelArt
extends RefCounted
## The pixel-art sheets drawn by `tools/art/draw.js` (spec 05) and how they are laid out. One art
## pixel is `ART` world units: at the closest zoom on a 1920x1080 screen that is 4x4 screen pixels.
## Keep the layouts here in step with the drawing tool.

## The raccoon kinds and their animations, in the order of the rows of the raccoon sheet.
enum Kind { HAULER, SMASHER, BUILDER, DAREDEVIL }
enum Anim { WALK, WORK, IDLE, CARRY }

## World units per art pixel.
const ART: float = 4.0
## The 32 colours every sprite is drawn with (Endesga 32).
const PALETTE: PackedStringArray = [
	"be4a2f",
	"d77643",
	"ead4aa",
	"e4a672",
	"b86f50",
	"733e39",
	"3e2731",
	"a22633",
	"e43b44",
	"f77622",
	"feae34",
	"fee761",
	"63c74d",
	"3e8948",
	"265c42",
	"193c3e",
	"124e89",
	"0099db",
	"2ce8f5",
	"ffffff",
	"c0cbdc",
	"8b9bb4",
	"5a6988",
	"3a4466",
	"262b44",
	"181425",
	"ff0044",
	"68386c",
	"b55088",
	"e8b796",
	"f6757a",
	"c28569",
]
const RACCOONS: String = "res://src/art/raccoons.png"
## One cell per frame; the feet stand at `RACCOON_FOOT` in every cell.
const RACCOON_CELL: int = 32
const RACCOON_FOOT: Vector2i = Vector2i(15, 29)
const RACCOON_COLUMNS: int = 4
## Each kind has a row per animation, in the order of `Anim`.
## How many frames each animation has.
const FRAMES: PackedInt32Array = [4, 3, 2, 4]

const THINGS: String = "res://src/art/things.png"
const THING_CELL: int = 16
## The columns of the things sheet: small junk first, then the suitcase and the armchair.
const JUNK_COLUMNS: int = 10
const SUITCASE_COLUMN: int = 10
const ARMCHAIR_COLUMN: int = 11
## Rows of the things sheet: shades, darkest first (as many as `ThingLook.TINTS`).
const SHADES: int = 5
## Kinds that have a picture of their own on the sheet (the rest share junk pictures for now).
const THING_COLUMNS: Dictionary[StringName, int] = {
	&"ball": 1,
	&"car": 2,
	&"duck": 3,
	&"book": 5,
	&"cup": 7,
	&"sock": 8,
	&"odd_sock": 8,
	&"suitcase": SUITCASE_COLUMN,
	&"armchair": ARMCHAIR_COLUMN,
}

const CLOCK: String = "res://src/art/clock.png"
const SHEETS: PackedStringArray = [RACCOONS, THINGS, CLOCK]

static var _images: Dictionary[String, Image] = {}
static var _textures: Dictionary[String, Texture2D] = {}


static func texture(sheet: String) -> Texture2D:
	if not _textures.has(sheet):
		_textures[sheet] = load(sheet)
	return _textures[sheet]


static func image(sheet: String) -> Image:
	if not _images.has(sheet):
		_images[sheet] = texture(sheet).get_image()
	return _images[sheet]


## The frame number (left to right, top to bottom) of a raccoon's animation; `step` counts on and
## wraps around the animation's frames.
static func raccoon_frame(kind: Kind, anim: Anim, step: int) -> int:
	var row: int = kind * Anim.size() + anim
	return row * RACCOON_COLUMNS + posmod(step, FRAMES[anim])


## The part of the things sheet that shows a thing of this kind in this shade.
static func thing_cell(kind_id: StringName, index: int, shade: int) -> Rect2i:
	var column: int = THING_COLUMNS.get(kind_id, index % JUNK_COLUMNS)
	return Rect2i(column * THING_CELL, shade * THING_CELL, THING_CELL, THING_CELL)


## The pixels of `cell` on `sheet` as one mesh of squares `ART` wide, centred on the cell's middle:
## each run of same-coloured pixels in a row is one rectangle. Empty pixels are left out.
static func mesh_of(sheet: String, cell: Rect2i) -> ArrayMesh:
	var picture: Image = image(sheet)
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	var middle: Vector2 = Vector2(cell.size) / 2.0
	for y: int in cell.size.y:
		var x: int = 0
		while x < cell.size.x:
			var colour: Color = picture.get_pixel(cell.position.x + x, cell.position.y + y)
			var run: int = 1
			while (
				x + run < cell.size.x
				and picture.get_pixel(cell.position.x + x + run, cell.position.y + y) == colour
			):
				run += 1
			if colour.a > 0.5:
				var top_left: Vector2 = (Vector2(x, y) - middle) * ART
				var bottom_right: Vector2 = (Vector2(x + run, y + 1) - middle) * ART
				var corners: Array[Vector2] = [
					top_left,
					Vector2(bottom_right.x, top_left.y),
					bottom_right,
					Vector2(top_left.x, bottom_right.y),
				]
				for corner: int in [0, 1, 2, 0, 2, 3]:
					points.append(corners[corner])
					colors.append(colour)
			x += run
	return ThingMesh.to_mesh(points, colors)


## How many pixels of `cell` are drawn.
static func coverage(sheet: String, cell: Rect2i) -> int:
	var used: int = 0
	var picture: Image = image(sheet)
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			used += int(picture.get_pixel(cell.position.x + x, cell.position.y + y).a > 0.5)
	return used


## The colour most pixels of `cell` have: what the thing looks like from far away.
static func main_colour(sheet: String, cell: Rect2i) -> Color:
	var picture: Image = image(sheet)
	var counts: Dictionary[Color, int] = {}
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			var colour: Color = picture.get_pixel(cell.position.x + x, cell.position.y + y)
			# The outline is the same for every thing; it says nothing about its colour.
			if colour.a > 0.5 and colour.to_html(false) != "181425":
				counts[colour] = counts.get(colour, 0) + 1
	var best: Color = Color.BLACK
	var most: int = 0
	for colour: Color in counts:
		if counts[colour] > most:
			most = counts[colour]
			best = colour
	return best
