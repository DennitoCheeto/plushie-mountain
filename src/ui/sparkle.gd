class_name Sparkle
extends Node2D
## Short-lived sparkles: confetti for a find, or a twinkle as a hint. Both in pixel art: the
## confetti is squares of palette colours on the art grid that vanish one by one, not fade.

const COLORS: Array[Color] = [
	Color("#fee761"), Color("#f6757a"), Color("#2ce8f5"), Color("#63c74d"), Color("#ffffff")
]
## Confetti squares are this many art pixels across.
const CONFETTI_PIXELS: int = 2
## A twinkle runs through these pictures of the sparkle sheet.
const TWINKLE: PackedInt32Array = [0, 1, 2, 1, 0, 1, 2, 1, 0, 1, 2, 3, 0]

var duration: float = 1.0
var is_hint: bool = false

var _age: float = 0.0
var _bits: PackedVector2Array = []


## Draws picture `frame` of the sparkle sheet on `canvas`, centred on `at`, `pixel` units per
## art pixel.
static func draw_frame(canvas: CanvasItem, at: Vector2, frame: int, pixel: float) -> void:
	var side: float = PixelArt.SPARKLE_FRAME
	var size: Vector2 = Vector2.ONE * side * pixel
	canvas.draw_texture_rect_region(
		PixelArt.texture(PixelArt.SPARKLE),
		Rect2(at - size / 2.0, size),
		Rect2(frame * side, 0, side, side)
	)


static func confetti(at: Vector2) -> Sparkle:
	var sparkle: Sparkle = Sparkle.new()
	sparkle.position = at
	sparkle.duration = 1.1
	for i: int in 36:
		sparkle._bits.append(Vector2.RIGHT.rotated(randf() * TAU) * randf_range(90.0, 330.0))
	return sparkle


static func twinkle(at: Vector2) -> Sparkle:
	var sparkle: Sparkle = Sparkle.new()
	sparkle.position = at
	sparkle.duration = 2.4
	sparkle.is_hint = true
	sparkle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sparkle


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var share: float = _age / duration
	if is_hint:
		# Grows from a dot to a star and back, three times.
		var frame: int = TWINKLE[mini(floori(share * TWINKLE.size()), TWINKLE.size() - 1)]
		draw_frame(self, Vector2.ZERO, frame, PixelArt.ART)
		return
	for i: int in _bits.size():
		# Each square is gone at its own time, the last ones at the end.
		if share > 0.5 + 0.5 * float(i) / _bits.size():
			continue
		var at: Vector2 = _bits[i] * _age + Vector2(0.0, 260.0 * _age * _age)
		PixelDots.dot(self, at, COLORS[i % COLORS.size()], PixelArt.ART, CONFETTI_PIXELS)
