class_name Home
extends Node2D
## Where the haulers take everything: a little burrow with a warm light in the door. Its position is
## the middle of the doorstep.

const WARM: Color = Color("#ffbe5c")
const WALL: Color = Color("#3a2a66")
const ROOF: Color = Color("#6a4fb0")


func _ready() -> void:
	var light: Sprite2D = Glow.light(Color(WARM, 0.45), Vector2(330, 260))
	light.position = Vector2(0, -50)
	add_child(light)
	var house: Node2D = Node2D.new()
	house.draw.connect(_draw_house.bind(house))
	add_child(house)


func _draw_house(on: Node2D) -> void:
	on.draw_rect(Rect2(-68, -112, 136, 112), WALL)
	var roof: PackedVector2Array = [Vector2(-86, -104), Vector2(0, -182), Vector2(86, -104)]
	on.draw_colored_polygon(roof, ROOF)
	on.draw_circle(Vector2(0, -60), 34, WARM, true, -1.0, true)
	on.draw_rect(Rect2(-34, -60, 68, 60), WARM)
	on.draw_circle(Vector2(0, -132), 12, WARM, true, -1.0, true)
