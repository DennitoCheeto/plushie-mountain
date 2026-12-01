class_name Effects
extends Node2D
## Glowing sparks, shock rings, impact flashes and drifting motes (all drawn additively).
## Everything is a soft texture drawn as a rectangle, so that all of it is drawn in one batch: lines
## and arcs each cost a draw call of their own, which a big crew hitting all the time made slow.

const RING_SECONDS: float = 0.35
const MOTES: int = 70
const SPARK_GRAVITY: float = 900.0
## The motes fill this much of the world above the ground, and repeat to the sides.
const MOTE_TILE: Vector2 = Vector2(1920, 940)
const MOST_MOTE_TILES: int = 4


class Spark:
	var at: Vector2
	var speed: Vector2
	var life: float
	var color: Color
	var size: float


class Ring:
	var at: Vector2
	var age: float = 0.0
	var color: Color
	var size: float


var sparks: Array[Spark] = []
var rings: Array[Ring] = []
## The part of the world on screen.
var view: Rect2 = Rect2(Vector2.ZERO, MOTE_TILE)

## x, y and a 0..1 number that makes each mote different.
var _motes: Array[Vector3] = []
var _time: float = 0.0


func _ready() -> void:
	material = Glow.additive()
	for i: int in MOTES:
		_motes.append(Vector3(randf() * MOTE_TILE.x, randf() * MOTE_TILE.y, randf()))


## Something was hit at `at`: sparks fly back from the mountain and a ring goes out.
## `share` below 1 makes fewer sparks, for when a whole crowd hits at once.
func impact(at: Vector2, color: Color, size: float, share: float = 1.0) -> void:
	_burst(at, color, maxi(1, roundi(12 * share)), 620.0)
	_burst(at, Color("#ffd977"), maxi(1, roundi(5 * share)), 460.0)
	var ring: Ring = Ring.new()
	ring.at = at
	ring.color = color
	ring.size = size
	rings.append(ring)


func _burst(at: Vector2, color: Color, count: int, power: float) -> void:
	for i: int in count:
		var spark: Spark = Spark.new()
		spark.at = at
		var angle: float = randf_range(PI * 0.55, PI * 1.6)
		spark.speed = Vector2.from_angle(angle) * randf_range(0.25, 1.0) * power
		spark.life = randf_range(0.35, 0.9)
		spark.color = color
		spark.size = randf_range(3.0, 8.0)
		sparks.append(spark)


func _process(delta: float) -> void:
	_time += delta
	for spark: Spark in sparks:
		spark.speed.y += SPARK_GRAVITY * delta
		spark.at += spark.speed * delta
		spark.life -= delta
	sparks = sparks.filter(func(spark: Spark) -> bool: return spark.life > 0.0)
	for ring: Ring in rings:
		ring.age += delta
	rings = rings.filter(func(ring: Ring) -> bool: return ring.age < RING_SECONDS)
	queue_redraw()


func _dot(at: Vector2, radius: float, color: Color) -> void:
	var rect: Rect2 = Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	draw_texture_rect(Glow.soft(), rect, false, color)


func _draw() -> void:
	# All rings first and then all soft dots: a change of texture ends a batch.
	for ring: Ring in rings:
		var share: float = ring.age / RING_SECONDS
		var radius: float = 14.0 + ring.size * sqrt(share)
		var edge: Color = Color(ring.color, 0.7 * (1.0 - share))
		var box: Rect2 = Rect2(ring.at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
		draw_texture_rect(Glow.ring(), box, false, edge)
	# The motes repeat every `MOTE_TILE` along the ground. Zoomed far out they would be specks.
	var first: int = floori(view.position.x / MOTE_TILE.x)
	var last: int = floori(view.end.x / MOTE_TILE.x)
	if last - first >= MOST_MOTE_TILES:
		last = first - 1
	for tile: int in range(first, last + 1):
		for mote: Vector3 in _motes:
			var at: Vector2 = Vector2(
				tile * MOTE_TILE.x + mote.x + sin(_time * 0.3 + mote.z * 20.0) * 30.0,
				fposmod(mote.y - _time * (6.0 + mote.z * 14.0), MOTE_TILE.y)
			)
			var shine: float = 0.18 + 0.2 * sin(_time * 1.5 + mote.z * 40.0)
			_dot(at, 4.0 + mote.z * 7.0, Color(0.6, 0.75, 1.0, shine))
	for ring: Ring in rings:
		var share: float = ring.age / RING_SECONDS
		var flash: float = maxf(0.0, 0.6 - share * 1.6)
		_dot(ring.at, ring.size * 1.3, Color(ring.color.lightened(0.5), flash))
	for spark: Spark in sparks:
		var alpha: float = minf(1.0, spark.life * 3.0)
		_dot(spark.at, spark.size * 3.2, Color(spark.color, alpha * 0.75))
		# A bright core and a fading dot behind it, for the streak.
		var core: Color = Color(spark.color.lightened(0.6), alpha)
		_dot(spark.at, spark.size * 0.9, core)
		_dot(spark.at - spark.speed * 0.02, spark.size * 0.6, Color(core, alpha * 0.5))
