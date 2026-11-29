class_name Pip
extends Node2D
## Pip, a round polar bear in a scarf (drawing adapted from Stuffed). Stands on its position.

const BODY: Color = Color("#f5f2ed")
const SCARF: Color = Color("#c9453f")
const DARK: Color = Color("#292130")
const CHEEK: Color = Color(0.96, 0.62, 0.66, 0.55)

## Half the width of the round body, roughly.
var unit: float = 62.0

var _hop: float = 0.0


func cheer() -> void:
	var tween: Tween = create_tween()
	for i: int in 2:
		tween.tween_method(_set_hop, 0.0, 28.0, 0.14).set_ease(Tween.EASE_OUT)
		tween.tween_method(_set_hop, 28.0, 0.0, 0.16).set_ease(Tween.EASE_IN)


func _set_hop(height: float) -> void:
	_hop = height
	queue_redraw()


func _draw() -> void:
	var u: float = unit
	var line: Color = BODY.darkened(0.28)
	draw_colored_polygon(Shapes.ellipse(Vector2.ZERO, u * 1.2, u * 0.25), Color(0, 0, 0, 0.25))
	var up: Vector2 = Vector2(0.0, -_hop)
	for side: float in [-1.0, 1.0]:
		var foot: Vector2 = up + Vector2(side * u * 0.55, -u * 0.25)
		_oval(foot, u * 0.45, u * 0.3, BODY, line)
		for toe: int in 3:
			draw_circle(foot + Vector2((toe - 1) * u * 0.17, u * 0.1), u * 0.06, DARK)
	var body: Vector2 = up + Vector2(0.0, -u * 1.55)
	for side: float in [-1.0, 1.0]:
		_oval(body + Vector2(side * u * 1.18, -u * 0.1), u * 0.3, u * 0.6, BODY, line)
	_oval(body, u * 1.3, u * 1.4, BODY, line)
	var head: Vector2 = up + Vector2(0.0, -u * 3.1)
	for side: float in [-1.0, 1.0]:
		_oval(head + Vector2(side * u * 0.36, -u * 0.36), u * 0.17, u * 0.16, BODY, line)
	_oval(head, u * 0.52, u * 0.46, BODY, line)
	for side: float in [-1.0, 1.0]:
		draw_circle(head + Vector2(side * u * 0.2, -u * 0.04), u * 0.065, DARK)
		draw_circle(head + Vector2(side * u * 0.34, u * 0.12), u * 0.08, CHEEK)
	draw_circle(head + Vector2(0.0, u * 0.1), u * 0.08, DARK)
	var neck: Vector2 = up + Vector2(0.0, -u * 2.72)
	_oval(neck, u * 0.6, u * 0.18, SCARF, SCARF.darkened(0.35))
	var tail: PackedVector2Array = (
		Transform2D(0.0, neck)
		* (
			Transform2D().scaled(Vector2.ONE * u)
			* Shapes.points([-0.4, -0.05, -0.15, 0.05, -0.55, 0.95, -0.82, 0.85])
		)
	)
	draw_colored_polygon(tail, SCARF)


func _oval(center: Vector2, rx: float, ry: float, fill: Color, edge: Color) -> void:
	var points: PackedVector2Array = Shapes.ellipse(center, rx, ry, 32)
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, edge, 2.5, true)
