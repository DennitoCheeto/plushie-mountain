class_name Shrine
extends Node2D
## The shrine garden at the base: every find that came home stands on its own stone pedestal as a
## statue, with candles and a soft light; the second of a pair makes a bigger statue of both. The
## more statues, the longer the stone path and the more flowers the gremlins have brought. Its
## position is where the first pedestal stands. Everything is drawn in code.

const INK: Color = Color("#0b0a1d")
const STONE: Color = Color("#5d5878")
const STONE_LIGHT: Color = Color("#8c86ad")
const PATH: Color = Color("#3f3b57")
const FLAME: Color = Color("#ffd27a")
const GLOW: Color = Color("#ffe27a")
const FLOWERS: Array[Color] = [
	Color("#ff7fd0"), Color("#ffd23f"), Color("#7dffd0"), Color("#9ad8ff"), Color("#ff9f6b")
]
## Pedestals stand this far apart.
const APART: float = 150.0
## A statue is drawn this much bigger than the find; each of a pair a little less, side by side.
const STATUE_SCALE: float = 1.5
const PAIR_SCALE: float = 1.35
const PEDESTAL_HEIGHT: float = 58.0
const PAIR_HEIGHT: float = 78.0
## At most this many flowers lie at one pedestal.
const MOST_FLOWERS: int = 6
## A new statue bounces for this long.
const BOUNCE_SECONDS: float = 0.8

var statues: Statues

## How many of each kind are shown (a clicked find only shows once it landed).
var _shown: Dictionary[StringName, int] = {}
var _flowers: Dictionary[StringName, int] = {}
var _bounce: Dictionary[StringName, float] = {}
var _lights: Dictionary[StringName, Sprite2D] = {}
var _time: float = 0.0


func _init(new_statues: Statues) -> void:
	statues = new_statues


func _process(delta: float) -> void:
	_time += delta
	for kind: StringName in _bounce.keys():
		_bounce[kind] = maxf(0.0, _bounce[kind] - delta)
	queue_redraw()


## Shows the statue of this kind with `level` of it home. Quiet: no bounce (when loading a save).
func raise(kind: StringName, level: int, quiet: bool = false) -> void:
	_shown[kind] = level
	if not quiet:
		_bounce[kind] = BOUNCE_SECONDS
	if not _lights.has(kind):
		var light: Sprite2D = Glow.light(Color(GLOW, 0.35), Vector2(300, 360))
		add_child(light)
		_lights[kind] = light
	_lights[kind].position = Vector2(_x_of(kind), -PEDESTAL_HEIGHT - 40.0)
	_lights[kind].scale = Vector2(300, 360) * (1.3 if level > 1 else 1.0) / Glow.SIZE


## How many of this kind the statue shows (0: none stands).
func level_of(kind: StringName) -> int:
	return _shown.get(kind, 0)


## How many statues stand.
func count() -> int:
	return _shown.size()


## Where the statue of this kind stands (or will stand), in the world: on top of its pedestal.
func world_spot(kind: StringName) -> Vector2:
	return position + Vector2(_x_of(kind), -PAIR_HEIGHT - 40.0)


## The world x of every statue that stands.
func statue_xs() -> Array[float]:
	var xs: Array[float] = []
	for kind: StringName in _shown:
		xs.append(position.x + _x_of(kind))
	return xs


## A gremlin laid a flower at the statue nearest to this world x.
func offer(x: float) -> void:
	var best: StringName = &""
	for kind: StringName in _shown:
		if best == &"" or absf(position.x + _x_of(kind) - x) < absf(position.x + _x_of(best) - x):
			best = kind
	if best != &"":
		_flowers[best] = mini(_flowers.get(best, 0) + 1, MOST_FLOWERS)


func flowers_at(kind: StringName) -> int:
	return _flowers.get(kind, 0)


func _x_of(kind: StringName) -> float:
	var index: int = statues.order.find(kind)
	return (statues.order.size() if index < 0 else index) * APART


func _draw() -> void:
	if _shown.is_empty():
		return
	var last: float = 0.0
	for kind: StringName in _shown:
		last = maxf(last, _x_of(kind))
	# A stone path along the garden, longer with every statue.
	draw_rect(Rect2(-APART * 0.5, -10, last + APART, 12), PATH)
	for i: int in ceili((last + APART) / 46.0):
		draw_rect(Rect2(-APART * 0.5 + i * 46.0 + 3.0, -9, 38, 9), STONE)
	for kind: StringName in _shown:
		_draw_statue(kind)


func _draw_statue(kind: StringName) -> void:
	var x: float = _x_of(kind)
	var pair: bool = _shown[kind] > 1
	var height: float = PAIR_HEIGHT if pair else PEDESTAL_HEIGHT
	var half: float = 48.0 if pair else 36.0
	# The pedestal: a dark block with a lighter slab on top.
	draw_rect(Rect2(x - half, -height, half * 2.0, height).grow(4.0), INK)
	draw_rect(Rect2(x - half, -height, half * 2.0, height), STONE)
	draw_rect(Rect2(x - half - 8.0, -height - 10.0, half * 2.0 + 16.0, 12), STONE_LIGHT)
	draw_rect(Rect2(x - half - 8.0, -6.0, half * 2.0 + 16.0, 8), STONE_LIGHT)
	# Candles at both corners.
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = Vector2(x + side * (half + 2.0), -height - 10.0)
		draw_rect(Rect2(at.x - 4.0, at.y - 16.0, 8, 16), Color("#f2e8d0"))
		var flicker: float = 1.0 + 0.25 * sin(_time * 13.0 + side * 2.0 + x)
		draw_colored_polygon(
			[at + Vector2(-4, -16), at + Vector2(0, -16 - 13.0 * flicker), at + Vector2(4, -16)],
			FLAME
		)
	# Flowers the gremlins brought, at the foot.
	for i: int in _flowers.get(kind, 0):
		var at: Vector2 = Vector2(x - half + 8.0 + i * (half * 2.0 - 16.0) / MOST_FLOWERS, -4.0)
		draw_line(at, at + Vector2(0, -12), Color("#3f9a5a"), 3.0)
		draw_circle(at + Vector2(0, -14), 5.0, FLOWERS[i % FLOWERS.size()], true, -1.0, true)
	# The find itself, standing on top; it bounces when it is new.
	var find: ThingKind = FindBook.kind(kind)
	if find == null:
		return
	var bounce: float = _bounce.get(kind, 0.0) / BOUNCE_SECONDS
	var grow: float = (PAIR_SCALE if pair else STATUE_SCALE) * (1.0 + 0.35 * sin(bounce * PI))
	var top: float = -height - 10.0 - find.size.y * grow * 0.5
	var spots: Array[float] = [x]
	if pair:
		spots = [x - 26.0, x + 26.0]
	for spot: float in spots:
		_draw_find(find, Vector2(spot, top), grow)
	draw_set_transform(Vector2.ZERO)


func _draw_find(find: ThingKind, at: Vector2, grow: float) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * grow)
	for i: int in find.parts.size():
		var shape: PackedVector2Array = find.parts[i]
		var outline: PackedVector2Array = shape.duplicate()
		outline.append(shape[0])
		draw_colored_polygon(shape, find.colors[i])
		draw_polyline(outline, find.colors[i].darkened(0.45), 2.0)
	for i: int in find.lines.size():
		draw_polyline(find.lines[i], find.line_colors[i], 2.0)
