class_name Backdrop
extends Node2D
## Night sky, moon, far hills, the ground and the road from home to the mountain. The sky stays fixed on the
## screen while the view moves and zooms; the ground belongs to the world and runs a long way.

const SCREEN: Vector2 = Vector2(1920, 1080)
## Painted past the screen edges, so that a screen shake shows no gap.
const BLEED: float = 20.0
## How far the ground reaches to both sides and downwards, in world pixels.
const GROUND_REACH: float = 60000.0
const GROUND_DEPTH: float = 8000.0
const MOON: Vector2 = Vector2(590, 170)
const STARS: int = 130
const SKY_TOP: Color = Color("#0b0a1d")
const SKY_LOW: Color = Color("#2a1c4a")
const GROUND_TOP: Color = Color("#2b2050")
const GROUND_LOW: Color = Color("#0d0a1c")
const ROAD: Color = Color("#3a2c68")
const PEBBLE: Color = Color("#4d3d85")
## The road is this wide (from the ground line down) and has a pebble about every `PEBBLE_EVERY`.
const ROAD_DEPTH: float = 26.0
const PEBBLE_EVERY: float = 70.0

var ground_y: float
## Where the road starts (home) and ends (the foot of the mountain).
var road_from: float
var road_to: float

## x, y and radius.
var _stars: Array[Vector3] = []


func _init(new_ground_y: float, new_road_from: float, new_road_to: float) -> void:
	ground_y = new_ground_y
	road_from = new_road_from
	road_to = new_road_to


func _ready() -> void:
	for i: int in STARS:
		_stars.append(Vector3(randf() * SCREEN.x, randf() * 620.0, randf_range(0.6, 2.2)))
	# Behind the world, so that it does not move with the view.
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var sky: Node2D = Node2D.new()
	sky.draw.connect(_draw_sky.bind(sky))
	layer.add_child(sky)
	var moonlight: Sprite2D = Glow.light(Color(0.55, 0.5, 1.0, 0.45), Vector2(620, 620))
	moonlight.position = MOON
	layer.add_child(moonlight)
	var moon: Node2D = Node2D.new()
	moon.draw.connect(_draw_moon.bind(moon))
	layer.add_child(moon)
	var haze: Sprite2D = Glow.light(Color(0.45, 0.2, 0.75, 0.38), Vector2(1900, 900))
	haze.position = Vector2(1450, 760)
	layer.add_child(haze)


## The ground, in the world.
func _draw() -> void:
	var edge: float = ground_y - 14.0
	# The colour fades within the first screen, then stays dark.
	var faded: float = SCREEN.y + BLEED
	_ground_band(edge, faded, GROUND_TOP, GROUND_LOW)
	_ground_band(faded, ground_y + GROUND_DEPTH, GROUND_LOW, GROUND_LOW)
	draw_line(Vector2(-GROUND_REACH, edge), Vector2(GROUND_REACH, edge), Color("#6a54b0", 0.7), 2.0)
	_road(edge + 2.0)


## A trodden path with pebbles. The pebbles are placed the same way every time.
func _road(top: float) -> void:
	draw_rect(Rect2(road_from, top, road_to - road_from, ROAD_DEPTH), ROAD)
	var pebbles: int = floori((road_to - road_from) / PEBBLE_EVERY)
	for i: int in pebbles:
		var luck: int = hash(i)
		var x: float = road_from + (i + (luck % 100) / 100.0) * PEBBLE_EVERY
		var y: float = top + 5.0 + (luck / 100 % 17)
		draw_circle(Vector2(x, y), 2.0 + (luck / 2000 % 3), PEBBLE, true, -1.0, true)


func _ground_band(top: float, bottom: float, from: Color, to: Color) -> void:
	var corners: PackedVector2Array = [
		Vector2(-GROUND_REACH, top),
		Vector2(GROUND_REACH, top),
		Vector2(GROUND_REACH, bottom),
		Vector2(-GROUND_REACH, bottom),
	]
	draw_polygon(corners, PackedColorArray([from, from, to, to]))


func _draw_sky(on: Node2D) -> void:
	_band(on, -BLEED, SCREEN.y + BLEED, SKY_TOP, SKY_LOW)
	for star: Vector3 in _stars:
		var shine: Color = Color(0.85, 0.85, 1.0, 0.25 + star.z * 0.2)
		on.draw_circle(Vector2(star.x, star.y), star.z, shine, true, -1.0, true)
	_hills(on, 270.0, 0.0042, Color("#221840"))
	_hills(on, 150.0, 0.0071, Color("#1a1334"))


func _draw_moon(on: Node2D) -> void:
	on.draw_circle(MOON, 62, Color("#e9e2ff"), true, -1.0, true)
	on.draw_circle(MOON + Vector2(-18, -16), 13, Color("#d3c8f5"), true, -1.0, true)
	on.draw_circle(MOON + Vector2(20, 22), 8, Color("#d3c8f5"), true, -1.0, true)


## A strip across the screen that changes colour from top to bottom.
func _band(on: Node2D, top: float, bottom: float, from: Color, to: Color) -> void:
	var corners: PackedVector2Array = [
		Vector2(-BLEED, top),
		Vector2(SCREEN.x + BLEED, top),
		Vector2(SCREEN.x + BLEED, bottom),
		Vector2(-BLEED, bottom),
	]
	on.draw_polygon(corners, PackedColorArray([from, from, to, to]))


func _hills(on: Node2D, height: float, frequency: float, color: Color) -> void:
	var points: PackedVector2Array = [Vector2(-BLEED, SCREEN.y + BLEED)]
	for i: int in 49:
		var x: float = i * 40.0
		var wave: float = 0.6 + 0.3 * sin(x * frequency) + 0.1 * sin(x * frequency * 3.7)
		points.append(Vector2(x, ground_y - height * wave))
	points.append(Vector2(SCREEN.x + BLEED, SCREEN.y + BLEED))
	on.draw_colored_polygon(points, color)
