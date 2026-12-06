class_name ShadowWall
extends Node2D
## The dark behind buried things, so no sky shows through the inside: dim junk (`PixelArt.PILE`),
## so that the things in front look packed. Things at the edge get none.

## What the inside looks like from far away.
const BEHIND: Color = Color("#171230")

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
	var side: float = grid.rules.cell
	for column: int in range(first_column, last_column + 1):
		var neighbours: int = mini(grid.height(column - 1), grid.height(column + 1))
		var buried: int = mini(grid.height(column) - 1, neighbours)
		var lowest: int = maxi(grid.floor_row(column), bottom_row)
		if buried > lowest:
			var corner: Vector2 = Vector2(
				grid.rules.face_x + column * side, grid.rules.ground_y - buried * side
			)
			var area: Rect2 = Rect2(corner, Vector2(side, (buried - lowest) * side))
			draw_texture_rect_region(
				pile,
				Rect2(area.position / PixelArt.ART, area.size / PixelArt.ART),
				Rect2(area.position / PixelArt.ART, area.size / PixelArt.ART)
			)
