class_name CrackMarks
extends Node2D
## The cracks in big (heavy) things (spec 07 §6): dark pixel lines from the middle of each cracked
## thing in view, one more line for every quarter it is cracked through, so every hit shows. Only a
## few things are cracked at a time, so they are drawn again every frame while there are any.

## Lines at most (when nearly broken), and art pixels in each line.
const LINES: int = 4
const LINE_PIXELS: int = 7
## The darkest colour of the palette (Endesga 32).
const DARK: Color = Color("#181425")
## Where a line heads: away from the middle, slanted.
const HEADINGS: Array[Vector2i] = [
	Vector2i(1, -1),
	Vector2i(-1, -1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, -1),
	Vector2i(0, 1),
]

var mountain: Mountain


func _init(new_mountain: Mountain) -> void:
	mountain = new_mountain


## How many lines the thing shows for how far it is cracked through.
static func lines_for(share: float) -> int:
	return 0 if share <= 0.0 else mini(LINES, ceili(share * LINES))


## The art pixels of the cracks of a thing first lying at `from` with `lines` lines, around its
## middle (each a step of one art pixel, wiggling a little).
static func pixels_of(grid: MountainGrid, from: Vector2i, lines: int) -> Array[Vector2i]:
	var pixels: Array[Vector2i] = []
	var first: int = grid.noise(from, 21) % HEADINGS.size()
	for line: int in lines:
		var heading: Vector2i = HEADINGS[(first + line * 3) % HEADINGS.size()]
		var at: Vector2i = Vector2i.ZERO
		for step: int in LINE_PIXELS:
			pixels.append(at)
			var wiggle: int = grid.noise(from + Vector2i(line, step), 22) % 3 - 1
			at += heading + (Vector2i(wiggle, 0) if heading.x == 0 else Vector2i(0, wiggle))
	return pixels


func _draw() -> void:
	var grid: MountainGrid = mountain.grid
	for id: int in grid.cracks:
		if not mountain.is_shown(id):
			continue
		var middle: Vector2 = mountain.shown_pose(id).origin
		for pixel: Vector2i in pixels_of(grid, grid.origin(id), lines_for(grid.crack_share(id))):
			var at: Vector2 = middle + (Vector2(pixel) - Vector2.ONE * 0.5) * PixelArt.ART
			draw_rect(Rect2(at, Vector2.ONE * PixelArt.ART), DARK)
