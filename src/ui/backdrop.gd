class_name Backdrop
extends Node2D
## Night sky, moon, far hills and the ground in front of the mountain.

const SCREEN: Vector2 = Vector2(1920, 1080)
## Painted past the screen edges, so that a screen shake shows no gap.
const BLEED: float = 20.0
const MOON: Vector2 = Vector2(390, 250)
const STARS: int = 130
const SKY_TOP: Color = Color("#0b0a1d")
const SKY_LOW: Color = Color("#2a1c4a")

var ground_y: float

## x, y and radius.
var _stars: Array[Vector3] = []


func _init(new_ground_y: float) -> void:
	ground_y = new_ground_y


func _ready() -> void:
	for i: int in STARS:
		_stars.append(Vector3(randf() * SCREEN.x, randf() * 620.0, randf_range(0.6, 2.2)))
	var moonlight: Sprite2D = Glow.light(Color(0.55, 0.5, 1.0, 0.45), Vector2(620, 620))
	moonlight.position = MOON
	add_child(moonlight)
	var moon: Node2D = Node2D.new()
	moon.draw.connect(_draw_moon.bind(moon))
	add_child(moon)
	var haze: Sprite2D = Glow.light(Color(0.45, 0.2, 0.75, 0.38), Vector2(1900, 900))
	haze.position = Vector2(1450, 760)
	add_child(haze)


func _draw() -> void:
	_band(-BLEED, ground_y, SKY_TOP, SKY_LOW)
	for star: Vector3 in _stars:
		var shine: Color = Color(0.85, 0.85, 1.0, 0.25 + star.z * 0.2)
		draw_circle(Vector2(star.x, star.y), star.z, shine, true, -1.0, true)
	_hills(270.0, 0.0042, Color("#221840"))
	_hills(150.0, 0.0071, Color("#1a1334"))
	_band(ground_y - 14.0, SCREEN.y + BLEED, Color("#2b2050"), Color("#0d0a1c"))
	var edge: float = ground_y - 14.0
	draw_line(Vector2(-BLEED, edge), Vector2(SCREEN.x + BLEED, edge), Color("#6a54b0", 0.7), 2.0)


func _draw_moon(on: Node2D) -> void:
	on.draw_circle(MOON, 62, Color("#e9e2ff"), true, -1.0, true)
	on.draw_circle(MOON + Vector2(-18, -16), 13, Color("#d3c8f5"), true, -1.0, true)
	on.draw_circle(MOON + Vector2(20, 22), 8, Color("#d3c8f5"), true, -1.0, true)


## A strip across the screen that changes colour from top to bottom.
func _band(top: float, bottom: float, from: Color, to: Color) -> void:
	var corners: PackedVector2Array = [
		Vector2(-BLEED, top),
		Vector2(SCREEN.x + BLEED, top),
		Vector2(SCREEN.x + BLEED, bottom),
		Vector2(-BLEED, bottom),
	]
	draw_polygon(corners, PackedColorArray([from, from, to, to]))


func _hills(height: float, frequency: float, color: Color) -> void:
	var points: PackedVector2Array = [Vector2(-BLEED, ground_y)]
	for i: int in 49:
		var x: float = i * 40.0
		var wave: float = 0.6 + 0.3 * sin(x * frequency) + 0.1 * sin(x * frequency * 3.7)
		points.append(Vector2(x, ground_y - height * wave))
	points.append(Vector2(SCREEN.x + BLEED, ground_y))
	draw_colored_polygon(points, color)
