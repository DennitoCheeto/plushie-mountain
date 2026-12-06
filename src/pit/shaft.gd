class_name Shaft
extends Node2D
## Draws the quarry's machinery (spec 06 §4, §5): the shaft dug into the hard ground in front of the
## pit, its headframe, the ladders in it (growing rung by rung while the builders put one up), a
## plank landing at every level and the walkway out to that level's face, on posts down to the junk.
## Raccoons walk on the planks. Everything in art pixels from `tools/art/pit.js`.

## The walkway's planks start this far below a level's floor line (the crew walks a little below
## it, `Main.GREMLIN_DEPTH`).
const PLANK_BELOW: float = 4.0
## A post every this many columns, under a walkway that has air below it.
const POST_EVERY: int = 3
## The inside of the shaft: a little lighter than the deep ground around it, so that it reads as
## a hole lined with timber.
const HOLE: Color = Color("#262b44")
## The ladders reach this far above the ground, to step off at the top.
const LADDER_ABOVE: float = 24.0

var pit: Pit
var grid: MountainGrid
## The part of the world in view: only that much is drawn.
var view: Rect2 = Rect2(0, 0, 1920, 1080)


func _init(new_pit: Pit, new_grid: MountainGrid) -> void:
	pit = new_pit
	grid = new_grid
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## True once there is a shaft: a level below the ground is open or being dug.
func is_dug() -> bool:
	return pit.levels() > 1 or pit.digging() >= 0.0


## Where the walkway of a level runs (world x): from the shaft's far wall to the level's face.
## Level 0's runs over the part of the pit dug out below the ground, if any.
func walkway(level: int) -> Vector2:
	var row: int = pit.level_row(level)
	var face: int = grid.face(row)
	var to: float = grid.rules.face_x + face * grid.rules.cell
	if level == 0:
		var dug: int = 0
		while dug < face and grid.height(dug) < 0:
			dug += 1
		to = grid.rules.face_x + dug * grid.rules.cell
	return Vector2(pit.shaft_left(), maxf(to, pit.shaft_right()))


## How long each ladder shows (from the top down), oldest first, in world units.
func ladder_lengths() -> PackedFloat32Array:
	var full: float = pit.shaft_y() - pit.level_y(0) + LADDER_ABOVE
	var lengths: PackedFloat32Array = []
	for ladder: Pit.Ladder in pit.ladders:
		lengths.append(full * ladder.share)
	return lengths


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_dug():
		return
	# In art pixels, so that the tiles' pixels line up with everything else.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelArt.ART)
	var top: float = pit.level_y(0)
	var left: float = pit.shaft_left()
	var width: float = pit.shaft_right() - left
	var depth: float = pit.shaft_y() - top + 16.0
	_rect_at(Rect2(left, top - 16.0, width, depth), HOLE)
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	var post_width: float = PixelArt.POST_TILE.x * PixelArt.ART
	for x: float in [left, left + width - post_width]:
		_tile(post, Rect2(x, top - 16.0, post_width, depth))
	for level: int in pit.levels():
		_draw_walkway(level)
	var lengths: PackedFloat32Array = ladder_lengths()
	var rung: Texture2D = PixelArt.texture(PixelArt.LADDER)
	for i: int in pit.ladders.size():
		var x: float = pit.spot_x(pit.ladders[i].spot) - PixelArt.LADDER_TILE.x * PixelArt.ART / 2.0
		var area: Rect2 = Rect2(
			x, top - LADDER_ABOVE, PixelArt.LADDER_TILE.x * PixelArt.ART, lengths[i]
		)
		_tile(rung, area)
	var frame: Texture2D = PixelArt.texture(PixelArt.HEADFRAME)
	var size: Vector2 = Vector2(PixelArt.HEADFRAME_CELL) * PixelArt.ART
	var corner: Vector2 = Vector2(left + width / 2.0 - size.x / 2.0, top + PLANK_BELOW - size.y)
	draw_texture(frame, _snap(corner) / PixelArt.ART)


## The planks of a level from the shaft's far wall to its face, and posts down to the junk where
## there is air below them.
func _draw_walkway(level: int) -> void:
	var span: Vector2 = walkway(level)
	var y: float = pit.level_y(level) + PLANK_BELOW
	var from: float = maxf(span.x, view.position.x - grid.rules.cell)
	var to: float = minf(span.y, view.end.x + grid.rules.cell)
	if to <= from or y > view.end.y + 40.0 or y < view.position.y - 40.0 - pit.spacing():
		return
	var planks: Texture2D = PixelArt.texture(PixelArt.PLANKS)
	_tile(planks, Rect2(from, y, to - from, PixelArt.PLANKS_TILE.y * PixelArt.ART))
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	var below: float = y + PixelArt.PLANKS_TILE.y * PixelArt.ART
	var first: int = maxi(0, floori((from - grid.rules.face_x) / grid.rules.cell))
	var last: int = floori((to - grid.rules.face_x) / grid.rules.cell)
	for column: int in range(first - first % POST_EVERY, last):
		if column % POST_EVERY != 0:
			continue
		var surface: float = grid.rules.ground_y - grid.height(column) * grid.rules.cell
		if surface <= below:
			continue
		var x: float = grid.rules.face_x + (column + 0.5) * grid.rules.cell
		x -= PixelArt.POST_TILE.x * PixelArt.ART / 2.0
		_tile(post, Rect2(x, below, PixelArt.POST_TILE.x * PixelArt.ART, surface - below))


## A repeating tile over a world rectangle, on whole art pixels.
func _tile(texture: Texture2D, area: Rect2) -> void:
	var corner: Vector2 = _snap(area.position)
	var end: Vector2 = _snap(area.end)
	if end.x <= corner.x or end.y <= corner.y:
		return
	draw_texture_rect(texture, _in_art(Rect2(corner, end - corner)), true)


func _rect_at(area: Rect2, colour: Color) -> void:
	var corner: Vector2 = _snap(area.position)
	draw_rect(_in_art(Rect2(corner, _snap(area.end) - corner)), colour)


## A world rectangle in art pixels (what is drawn is scaled up by `PixelArt.ART`).
static func _in_art(area: Rect2) -> Rect2:
	return Rect2(area.position / PixelArt.ART, area.size / PixelArt.ART)


static func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * PixelArt.ART)
