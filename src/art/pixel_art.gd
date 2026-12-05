class_name PixelArt
extends RefCounted
## The pixel-art sheets drawn by `tools/art/draw.js` (spec 05) and how they are laid out. One art
## pixel is `ART` world units: at the closest zoom on a 1920x1080 screen that is 4x4 screen pixels.
## Keep the layouts here in step with the drawing tool.

## The raccoon kinds and their animations, in the order of the rows of the raccoon sheet. A smasher
## is drawn once per tool: `SMASHER` plus its tool level.
enum Kind {
	HAULER,
	SMASHER,
	SMASHER_BIG_MALLET,
	SMASHER_PICKAXE,
	SMASHER_DRILL,
	BUILDER,
	DAREDEVIL,
}
## WALK: feet apart, together, apart, together. WORK: wind up, hit, hit (other sparks), rest.
## IDLE: eyes open, blink. CARRY: walking, paws in front (a load, a plank). PUSH: walking behind a
## cart. DROP: lifting the load, tipping it in. BONK: see `BONK_FLYING` and on. CHEER: paws up,
## higher. SIT: sitting, blinking. WAVE, BOW, DANCE, FLY (arms out): two pictures that take turns.
enum Anim { WALK, WORK, IDLE, CARRY, PUSH, DROP, BONK, CHEER, SIT, WAVE, BOW, DANCE, FLY }
## In a thing's mesh (`mesh_of`), UV.y says which pixels the low sun can light: none, the top
## edge, or the left edge (every other pixel of each, like a dither).
enum Edge { NONE, TOP, LEFT }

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
## One cell per frame; the feet stand at `RACCOON_FOOT` in every cell (wide enough for the drill).
const RACCOON_CELL: Vector2i = Vector2i(56, 32)
const RACCOON_FOOT: Vector2i = Vector2i(16, 29)
const RACCOON_COLUMNS: int = 5
## Each kind has a row per animation, in the order of `Anim`.
## How many frames each animation has.
const FRAMES: PackedInt32Array = [4, 4, 2, 4, 4, 2, 5, 2, 2, 2, 2, 2, 2]
## The frames of the hit (two, sparks taking turns) and the rest after it, in `Anim.WORK`.
const WORK_WIND_UP: int = 0
const WORK_HIT: int = 1
const WORK_REST: int = 3
## The frames of `Anim.BONK`: flying, landing squashed, seeing stars (two), getting up.
const BONK_FLYING: int = 0
const BONK_LANDED: int = 1
const BONK_STARS: int = 2
const BONK_GETTING_UP: int = 4
## Far away each raccoon is a dot in the colour of its gear (`Kind` order).
const KIND_COLOURS: PackedStringArray = [
	"f77622", "2ce8f5", "2ce8f5", "2ce8f5", "2ce8f5", "b55088", "e43b44"
]

const THINGS: String = "res://src/art/things.png"
const THING_CELL: int = 16
## The pictures of the things sheet, one cell each from the left: the junk, then the finds
## ("find_" and the find's id). In the order the drawing tool draws them.
const THING_PICTURES: PackedStringArray = [
	"sock",
	"shoe",
	"teddy",
	"duck",
	"yarn",
	"hat",
	"cushion",
	"ball",
	"tyre",
	"bag",
	"box",
	"crate",
	"book",
	"books",
	"chair",
	"drawer",
	"frame",
	"guitar",
	"barrel",
	"birdhouse",
	"fridge",
	"tv",
	"drum",
	"can",
	"mug",
	"washer",
	"toaster",
	"radio",
	"car",
	"lamp",
	"find_shoe",
	"find_odd_sock",
	"find_duck",
	"find_remote",
	"find_gnome",
	"find_umbrella",
	"find_glove",
	"find_earring",
	"find_toothbrush",
	"find_trophy",
	"find_glasses",
	"find_mug",
	"find_skate",
	"find_die",
]
## Each kind of junk looks like one of two pictures of the same stuff (soft, wood or metal), so
## that the mountain shows about 30 kinds of things while prices and sounds stay as they were.
const JUNK_PICTURES: Dictionary[StringName, Array] = {
	&"sock": ["sock", "shoe"],
	&"mitten": ["teddy", "hat"],
	&"yarn": ["yarn", "bag"],
	&"cushion": ["cushion", "duck"],
	&"ball": ["ball", "tyre"],
	&"block": ["box", "crate"],
	&"book": ["book", "books"],
	&"pencil": ["guitar", "frame"],
	&"button": ["drawer", "birdhouse"],
	&"comb": ["chair", "barrel"],
	&"key": ["can", "radio"],
	&"spoon": ["washer", "lamp"],
	&"bell": ["fridge", "toaster"],
	&"cup": ["mug", "drum"],
	&"car": ["car", "tv"],
}

## The heavy things, each standing on the bottom of its cell.
const HEAVY: String = "res://src/art/heavy.png"
const HEAVY_CELL: int = 24
const HEAVY_PICTURES: PackedStringArray = ["suitcase", "armchair"]

## The grandfather clock, standing on the bottom of its picture.
const CLOCK: String = "res://src/art/clock.png"

## The twinkle over a find: frames of `SPARKLE_FRAME` pixels, side by side.
const SPARKLE: String = "res://src/art/sparkle.png"
const SPARKLE_FRAME: int = 7
const SPARKLE_FRAMES: int = 4

## How a thing deeper in the mountain is darkened: column i is palette colour i, row n is that
## colour n steps darker in its ramp.
const SHADES: String = "res://src/art/shades.png"
const SHADE_STEPS: int = 5

## The dusk junkyard: the sky strip (its bottom row is the horizon), the stars above it, the dirt
## ground (its top row is the ground line) and the road. Each repeats to the side.
const SKY: String = "res://src/art/sky.png"
const STARS: String = "res://src/art/stars.png"
const GROUND: String = "res://src/art/ground.png"
const ROAD: String = "res://src/art/road.png"

## The inside of the mountain behind the things: dim junk that repeats both ways.
const PILE: String = "res://src/art/pile.png"

const SHEETS: PackedStringArray = [
	RACCOONS, THINGS, HEAVY, CLOCK, SPARKLE, SHADES, PILE, SKY, STARS, GROUND, ROAD
]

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


## The cell of a picture of the things sheet, by its name in `THING_PICTURES`.
static func thing_cell(picture: String) -> Rect2i:
	var column: int = THING_PICTURES.find(picture)
	assert(column >= 0, "no picture called %s" % picture)
	return Rect2i(column * THING_CELL, 0, THING_CELL, THING_CELL)


## The cell of a heavy thing's picture.
static func heavy_cell(picture: String) -> Rect2i:
	return Rect2i(HEAVY_PICTURES.find(picture) * HEAVY_CELL, 0, HEAVY_CELL, HEAVY_CELL)


## The palette colour `steps` darker (see `SHADES`); a colour outside the palette stays as it is.
static func shade(colour: Color, steps: int) -> Color:
	var column: int = PALETTE.find(colour.to_html(false))
	if column < 0 or steps <= 0:
		return colour
	return image(SHADES).get_pixel(column, mini(steps, SHADE_STEPS - 1))


## The pixels of `cell` on `sheet` as one mesh of squares `ART` wide, centred on the cell's middle:
## each run of same-coloured pixels in a row is one rectangle. Empty pixels are left out. Each
## corner carries its pixel's palette colour (UV.x, for darkening) and its `Edge` (UV.y).
static func mesh_of(sheet: String, cell: Rect2i) -> ArrayMesh:
	var picture: Image = image(sheet)
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	var uvs: PackedVector2Array = []
	var middle: Vector2 = Vector2(cell.size) / 2.0
	for y: int in cell.size.y:
		var x: int = 0
		while x < cell.size.x:
			var colour: Color = picture.get_pixel(cell.position.x + x, cell.position.y + y)
			var edge: Edge = _edge(picture, cell, x, y)
			var run: int = 1
			while (
				edge == Edge.NONE
				and x + run < cell.size.x
				and picture.get_pixel(cell.position.x + x + run, cell.position.y + y) == colour
				and _edge(picture, cell, x + run, y) == Edge.NONE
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
				var uv: Vector2 = Vector2(
					(PALETTE.find(colour.to_html(false)) + 0.5) / PALETTE.size(), edge / 2.0
				)
				for corner: int in [0, 1, 2, 0, 2, 3]:
					points.append(corners[corner])
					colors.append(colour)
					uvs.append(uv)
			x += run
	return ThingMesh.to_mesh(points, colors, uvs)


## How many pixels of `cell` are drawn.
static func coverage(sheet: String, cell: Rect2i) -> int:
	var used: int = 0
	var picture: Image = image(sheet)
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			used += int(_seen(picture, cell, x, y))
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


## True when the pixel at (x, y) of `cell` is drawn; outside the cell nothing is.
static func _seen(picture: Image, cell: Rect2i, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= cell.size.x or y >= cell.size.y:
		return false
	return picture.get_pixel(cell.position.x + x, cell.position.y + y).a > 0.5


## Which edge facing the sun this pixel is on: every other pixel of the top edge, then of the
## left edge.
static func _edge(picture: Image, cell: Rect2i, x: int, y: int) -> Edge:
	if (x + y) % 2 == 1 or not _seen(picture, cell, x, y):
		return Edge.NONE
	if not _seen(picture, cell, x, y - 1):
		return Edge.TOP
	if not _seen(picture, cell, x - 1, y):
		return Edge.LEFT
	return Edge.NONE
