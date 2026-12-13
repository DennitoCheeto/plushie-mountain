class_name PixelDots
extends RefCounted
## Effects drawn as square art pixels in palette colours (spec 05 §3): sparks, dust rings, confetti
## and the fist's reach. Nothing glows and nothing fades: a ring thins out by leaving pixels away.

static var _palette: Array[Color] = []
static var _nearest: Dictionary[Color, Color] = {}
## The directions of a ring's pixels, by how many it has (`_ring_of`).
static var _rings: Dictionary[int, PackedVector2Array] = {}


## The palette colour closest to `colour` (alpha dropped).
static func nearest(colour: Color) -> Color:
	var key: Color = Color(colour, 1.0)
	if _nearest.has(key):
		return _nearest[key]
	if _palette.is_empty():
		for code: String in PixelArt.PALETTE:
			_palette.append(Color(code))
	var best: Color = _palette[0]
	var best_distance: float = INF
	for each: Color in _palette:
		var distance: float = (
			Vector3(each.r - key.r, each.g - key.g, each.b - key.b).length_squared()
		)
		if distance < best_distance:
			best_distance = distance
			best = each
	_nearest[key] = best
	return best


## The corner of the pixel `at` lies in, on a grid of `pixel` world units.
static func snap(at: Vector2, pixel: float) -> Vector2:
	return (at / pixel).floor() * pixel


## A square pixel (or `pixels` of them across) on the grid at `at`.
static func dot(
	canvas: CanvasItem, at: Vector2, colour: Color, pixel: float, pixels: int = 1
) -> void:
	canvas.draw_rect(Rect2(snap(at, pixel), Vector2.ONE * pixel * pixels), colour)


## A ring one pixel wide. `keep` (0..1) is the share of its pixels drawn, picked like a dither, so
## that a fading ring breaks up instead of turning see-through.
static func ring(
	canvas: CanvasItem,
	centre: Vector2,
	radius: float,
	colour: Color,
	pixel: float,
	keep: float = 1.0
) -> void:
	var count: int = maxi(8, ceili(TAU * radius / pixel))
	var directions: PackedVector2Array = _ring_of(count)
	var size: Vector2 = Vector2.ONE * pixel
	var last: Vector2 = Vector2.INF
	for i: int in count:
		# A fixed scatter (golden ratio), so the same pixels drop out frame after frame.
		if fmod(i * 0.618034, 1.0) >= keep:
			continue
		var at: Vector2 = ((centre + directions[i] * radius) / pixel).floor() * pixel
		if at == last:
			continue
		last = at
		canvas.draw_rect(Rect2(at, size), colour)


## `count` directions all the way round, kept: a punch draws a hundred rings every frame (#124).
static func _ring_of(count: int) -> PackedVector2Array:
	if not _rings.has(count):
		var directions: PackedVector2Array = []
		for i: int in count:
			directions.append(Vector2.from_angle(TAU * i / count))
		_rings[count] = directions
	return _rings[count]
