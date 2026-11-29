class_name Backdrop
extends Node2D
## Warm evening sky and the floor behind the mountain.

const SCREEN: Vector2 = Vector2(1920, 1080)
const SKY_TOP: Color = Color("#3d3552")
const SKY_LOW: Color = Color("#8a6f80")
const GROUND: Color = Color("#5a4a45")


func _draw() -> void:
	draw_polygon(
		Shapes.box(SCREEN / 2.0, SCREEN.x, SCREEN.y),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_LOW, SKY_LOW])
	)
	draw_rect(Rect2(0, Pile.AREA.end.y, SCREEN.x, SCREEN.y - Pile.AREA.end.y), GROUND)
