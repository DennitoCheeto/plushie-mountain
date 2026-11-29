class_name ShadowWall
extends Node2D
## The dark behind buried things, so no sky shows through the inside. Things at the edge get none.

## The shadow between buried things.
const BEHIND: Color = Color("#171230")

var grid: MountainGrid
var first_column: int = 0
var last_column: int = -1


func _init(new_grid: MountainGrid) -> void:
	grid = new_grid


func _draw() -> void:
	var side: float = grid.rules.cell
	for column: int in range(first_column, last_column + 1):
		var neighbours: int = mini(grid.height(column - 1), grid.height(column + 1))
		var buried: int = mini(grid.height(column) - 1, neighbours)
		if buried > 0:
			var corner: Vector2 = Vector2(
				grid.rules.face_x + column * side, grid.rules.ground_y - buried * side
			)
			draw_rect(Rect2(corner, Vector2(side, buried * side)), BEHIND)
