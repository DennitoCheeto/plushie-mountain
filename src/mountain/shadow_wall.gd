class_name ShadowWall
extends Node2D
## The dark behind the things, so no sky shows through the inside: dim junk (`PixelArt.PILE`), so that
## the things in front look packed. It reaches right to the mountain's outline, and a light line runs
## along that (spec 08b §6): you see where the mountain ends and what lies loose in front of it begins.

## What the inside looks like from far away.
const BEHIND: Color = Color("#171230")
## The line along the outline: lit by the low sun on top, duller down the sides.
const RIM_TOP: Color = Color("#e4a672")
const RIM_SIDE: Color = Color("#b86f50")

var grid: MountainGrid
var first_column: int = 0
var last_column: int = -1
## Only rows from this one up are in view (the pit goes far below it).
var bottom_row: int = 0


func _init(new_grid: MountainGrid) -> void:
	grid = new_grid
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	# In art pixels, so that the pile's pixels line up with the things'.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelArt.ART)
	var pile: Texture2D = PixelArt.texture(PixelArt.PILE)
	var side: float = grid.rules.cell / PixelArt.ART
	var ground: float = grid.rules.ground_y / PixelArt.ART
	var left: float = grid.rules.face_x / PixelArt.ART
	for column: int in range(first_column, last_column + 1):
		var top: int = grid.height(column)
		var lowest: int = maxi(grid.floor_row(column), bottom_row)
		if top <= lowest:
			continue
		var x: float = left + column * side
		var area: Rect2 = Rect2(x, ground - top * side, side, (top - lowest) * side)
		draw_texture_rect_region(pile, area, area)
	for line: Rect2 in outline(grid, first_column, last_column, bottom_row):
		var colour: Color = RIM_TOP if line.size.x > line.size.y else RIM_SIDE
		draw_rect(Rect2(line.position / PixelArt.ART, line.size / PixelArt.ART), colour)


## The lines along the mountain's outline (world), one art pixel thick, just outside it: over the top of
## every column from `first` to `last`, and down to its neighbours' tops where those are lower.
static func outline(grid: MountainGrid, first: int, last: int, bottom: int) -> Array[Rect2]:
	var lines: Array[Rect2] = []
	var side: float = grid.rules.cell
	var thick: float = PixelArt.ART
	for column: int in range(first, last + 1):
		var top: int = grid.height(column)
		var lowest: int = maxi(grid.floor_row(column), bottom)
		if top <= lowest:
			continue
		var x: float = grid.rules.face_x + column * side
		var y: float = grid.rules.ground_y - top * side
		lines.append(Rect2(x, y - thick, side, thick))
		var before: int = maxi(grid.height(column - 1), lowest)
		if before < top:
			lines.append(Rect2(x - thick, y - thick, thick, (top - before) * side))
		var after: int = lowest
		if column + 1 < grid.rules.columns:
			after = maxi(grid.height(column + 1), lowest)
		if after < top:
			lines.append(Rect2(x + side, y - thick, thick, (top - after) * side))
	return lines
