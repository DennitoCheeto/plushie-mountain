class_name Sparkle
extends Node2D
## Short-lived sparkles: confetti for a find, or a soft twinkle as a hint.

const COLORS: Array[Color] = [
	Color("#ffd23f"), Color("#ff6b8a"), Color("#5ad1ff"), Color("#8dffb0"), Color.WHITE
]

var duration: float = 1.0
var is_hint: bool = false

var _age: float = 0.0
var _bits: PackedVector2Array = []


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
	return sparkle


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var share: float = _age / duration
	if is_hint:
		var size: float = 34.0 * absf(sin(share * PI * 3.0))
		draw_set_transform(Vector2.ZERO, share * PI)
		draw_colored_polygon(Shapes.star(size + 1.0, (size + 1.0) * 0.22, 4), Color("#fff6c4"))
		return
	for i: int in _bits.size():
		var at: Vector2 = _bits[i] * _age + Vector2(0.0, 260.0 * _age * _age)
		var color: Color = COLORS[i % COLORS.size()]
		color.a = 1.0 - share
		draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), color)
