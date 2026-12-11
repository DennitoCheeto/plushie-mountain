class_name Shrine
extends Node2D
## The trophy museum at the base (spec 05 §6): once the first find comes home the museum stands
## here, and every find that came home stands on its own stone pedestal in front of it, with
## candles at its sides; the second of a pair stands beside the first on a bigger pedestal. The
## crew brings flowers. Its position is the middle of the museum's foot.
## The statues stand in tidy rows (spec 07 §8): `PER_ROW` along the road, the next ones on a low
## stone wall behind them, each half a place along, so that it shows between the two in front.
## Clicking the museum or its garden opens the statue list (`contains`).
## Everything is pixel art from `tools/art/base.js` and the find pictures of the mountain.

## The first pedestal stands this far right of the museum; the next ones this far apart (a
## pedestal's cell, so candles and flowers never touch the next).
const FIRST: float = 160.0
const APART: float = 128.0
## Statues in a row; the row behind stands on a stone wall `TERRACE_HIGH` art pixels high, half a
## place along.
const PER_ROW: int = 7
const TERRACE_HIGH: int = 20
## How far right of the museum's middle the garden reaches.
const GARDEN_END: float = FIRST + PER_ROW * APART
## Pictures a second: the diamond on the roof twinkling, the candles flickering.
const MUSEUM_FPS: float = 4.0
const CANDLE_FPS: float = 6.0
## A pair stands this many art pixels to each side of the middle.
const PAIR_SPREAD: int = 5
## At most this many flowers lie at one pedestal.
const MOST_FLOWERS: int = 6
## A new statue hops for this long, this many art pixels high.
const BOUNCE_SECONDS: float = 0.8
const BOUNCE_PIXELS: float = 6.0
## The pedestal sheet's rows: the terrace pieces (middle, left end, right end).
const TERRACE_ROW: int = 3

var statues: Statues

## How many of each kind are shown (a clicked find only shows once it landed).
var _shown: Dictionary[StringName, int] = {}
var _flowers: Dictionary[StringName, int] = {}
var _bounce: Dictionary[StringName, float] = {}
var _time: float = 0.0


func _init(new_statues: Statues) -> void:
	statues = new_statues
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_time += delta
	for kind: StringName in _bounce.keys():
		_bounce[kind] = maxf(0.0, _bounce[kind] - delta)
	queue_redraw()


## Shows the statue of this kind with `level` of it home. Quiet: no hop (when loading a save).
func raise(kind: StringName, level: int, quiet: bool = false) -> void:
	_shown[kind] = level
	if not quiet:
		_bounce[kind] = BOUNCE_SECONDS


## How many of this kind the statue shows (0: none stands).
func level_of(kind: StringName) -> int:
	return _shown.get(kind, 0)


## How many statues stand.
func count() -> int:
	return _shown.size()


## True once the museum stands: when the first find came home.
func has_museum() -> bool:
	return not _shown.is_empty()


## True when this world point is on the museum or its garden of statues (once it stands).
func contains(point: Vector2) -> bool:
	if not has_museum():
		return false
	var left: float = -PixelArt.MUSEUM_FOOT.x * PixelArt.ART
	var top: float = -PixelArt.MUSEUM_CELL.y * PixelArt.ART
	return Rect2(position + Vector2(left, top), Vector2(GARDEN_END - left, -top)).has_point(point)


## Where the statue of this kind stands (or will stand), in the world: on top of its pedestal.
func world_spot(kind: StringName) -> Vector2:
	var top: float = PixelArt.PEDESTAL_TOPS[1] * PixelArt.ART
	return position + _foot_of(kind) + Vector2(0.0, -top - 32.0)


## The row of each place (0: in front along the road).
func row_of(kind: StringName) -> int:
	return _place_of(kind) / PER_ROW


## The world x of every statue that stands.
func statue_xs() -> Array[float]:
	var xs: Array[float] = []
	for kind: StringName in _shown:
		xs.append(position.x + _foot_of(kind).x)
	return xs


## A raccoon laid a flower at the statue nearest to this world x.
func offer(x: float) -> void:
	var best: StringName = &""
	for kind: StringName in _shown:
		if best == &"" or absf(_x_in_world(kind) - x) < absf(_x_in_world(best) - x):
			best = kind
	if best != &"":
		_flowers[best] = mini(_flowers.get(best, 0) + 1, MOST_FLOWERS)


func flowers_at(kind: StringName) -> int:
	return _flowers.get(kind, 0)


## The museum's picture now (its diamond twinkles).
func museum_picture() -> int:
	return int(_time * MUSEUM_FPS) % PixelArt.MUSEUM_FRAMES


func _x_in_world(kind: StringName) -> float:
	return position.x + _foot_of(kind).x


## The place of this kind: in the order the kinds came home (the next free place when it has none).
func _place_of(kind: StringName) -> int:
	var index: int = statues.order.find(kind)
	return statues.order.size() if index < 0 else index


## Where the foot of this kind's pedestal stands, from the museum's foot.
func _foot_of(kind: StringName) -> Vector2:
	return _foot_at(_place_of(kind))


## The foot of a place: rows go back and up, every other row half a place along.
static func _foot_at(place: int) -> Vector2:
	var row: int = place / PER_ROW
	var along: float = FIRST + (place % PER_ROW) * APART + (row % 2) * APART / 2.0
	return Vector2(along, -row * TERRACE_HIGH * PixelArt.ART)


func _draw() -> void:
	if _shown.is_empty():
		return
	_cell(
		PixelArt.MUSEUM,
		PixelArt.MUSEUM_CELL,
		Vector2i(museum_picture(), 0),
		Vector2.ZERO,
		PixelArt.MUSEUM_FOOT
	)
	# From the back to the front: each terrace under its row, then that row's statues.
	var rows: int = maxi(2, (statues.order.size() + PER_ROW - 1) / PER_ROW)
	for row: int in range(rows - 1, -1, -1):
		if row > 0:
			_draw_terrace(row)
		for kind: StringName in _shown:
			if row_of(kind) == row:
				_draw_statue(kind)


## The stone terrace under this row: as high as the row stands, a piece per place.
func _draw_terrace(row: int) -> void:
	for high: int in row:
		for column: int in PER_ROW:
			var piece: int = 1 if column == 0 else (2 if column == PER_ROW - 1 else 0)
			var foot: Vector2 = _foot_at(row * PER_ROW + column)
			foot.y = -high * TERRACE_HIGH * PixelArt.ART
			_cell(
				PixelArt.PEDESTAL,
				PixelArt.PEDESTAL_CELL,
				Vector2i(piece, TERRACE_ROW),
				foot,
				PixelArt.PEDESTAL_FOOT
			)


func _draw_statue(kind: StringName) -> void:
	var foot: Vector2 = _foot_of(kind)
	var pair: bool = _shown[kind] > 1
	var candles: int = int(_time * CANDLE_FPS + foot.x) % 2
	_cell(
		PixelArt.PEDESTAL,
		PixelArt.PEDESTAL_CELL,
		Vector2i(candles, 1 if pair else 0),
		foot,
		PixelArt.PEDESTAL_FOOT
	)
	var flowers: int = _flowers.get(kind, 0)
	if flowers > 0:
		_cell(
			PixelArt.PEDESTAL,
			PixelArt.PEDESTAL_CELL,
			Vector2i(flowers - 1, 2),
			foot,
			PixelArt.PEDESTAL_FOOT
		)
	# The find itself, standing on top; it hops when it is new.
	var picture: Rect2i = PixelArt.thing_cell("find_%s" % kind)
	var used: Rect2i = PixelArt.image(PixelArt.THINGS).get_region(picture).get_used_rect()
	var hop: float = roundf(sin(_bounce.get(kind, 0.0) / BOUNCE_SECONDS * PI) * BOUNCE_PIXELS)
	var top: int = PixelArt.PEDESTAL_TOPS[1 if pair else 0]
	var stand: Vector2i = Vector2i(used.position.x + used.size.x / 2, used.end.y - 1)
	var spots: Array[int] = [0]
	if pair:
		spots = [-PAIR_SPREAD, PAIR_SPREAD]
	for spot: int in spots:
		var at: Vector2 = foot + Vector2(spot, -top - hop) * PixelArt.ART
		_cell(PixelArt.THINGS, picture.size, picture.position / picture.size, at, stand)


## Draws one cell (`column`, `row`) of a sheet with its `anchor` on `at`, an art pixel `ART` wide.
func _cell(sheet: String, cell: Vector2i, at_cell: Vector2i, at: Vector2, anchor: Vector2i) -> void:
	var corner: Vector2 = at - Vector2(anchor) * PixelArt.ART
	draw_texture_rect_region(
		PixelArt.texture(sheet),
		Rect2(corner, Vector2(cell) * PixelArt.ART),
		Rect2(Vector2(at_cell * cell), Vector2(cell))
	)
