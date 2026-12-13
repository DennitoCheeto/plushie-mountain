class_name Effects
extends Node2D
## What a hit throws up, in pixel art (spec 05 §3): chips of square pixels that fly back from the
## mountain and fall, and a dust ring of pixels that grows and breaks up. Every pixel is a palette
## colour on the art grid; nothing glows. All of it is plain rectangles, drawn in one batch.

const RING_SECONDS: float = 0.35
const SPARK_GRAVITY: float = 900.0
## The chips that are not in the hit's own colour.
const SPARK: Color = Color("#feae34")
const DUST: Color = Color("#c0cbdc")
## A ring starts this far out and keeps at most this share of its pixels.
const RING_START: float = 14.0
const RING_KEEP: float = 0.85
## The chips of something big that bursts: how fast the fastest fly and how many art pixels across.
const BURST_POWER: float = 760.0
const BURST_PIXELS: int = 3


class Spark:
	var at: Vector2
	var speed: Vector2
	var life: float
	var color: Color
	## How many art pixels across.
	var pixels: int


class Ring:
	var at: Vector2
	var age: float = 0.0
	var color: Color
	var size: float
	## The share of a whole ring drawn (fewer pixels when a whole crowd hits at once).
	var share: float


var sparks: Array[Spark] = []
var rings: Array[Ring] = []


## Something was hit at `at`: chips fly back from the mountain and a ring goes out.
## `share` below 1 makes fewer chips and a thinner ring, for when a whole crowd hits at once.
func impact(at: Vector2, color: Color, size: float, share: float = 1.0) -> void:
	var own: Color = PixelDots.nearest(color)
	_burst(at, own, maxi(1, roundi(10 * share)), 620.0)
	_burst(at, SPARK, maxi(1, roundi(5 * share)), 460.0)
	var ring: Ring = Ring.new()
	ring.at = at
	ring.color = DUST if own == SPARK else own
	ring.size = size
	ring.share = clampf(share, 0.25, 1.0)
	rings.append(ring)


## Something big burst at `at`: `count` big chips of its colour fly up and out to both sides.
func burst(at: Vector2, color: Color, count: int) -> void:
	var first: int = sparks.size()
	_burst(at, PixelDots.nearest(color), count, BURST_POWER)
	for i: int in range(first, sparks.size()):
		var fast: float = sparks[i].speed.length()
		sparks[i].speed = Vector2.from_angle(randf_range(-PI, 0.0)) * fast
		sparks[i].pixels = BURST_PIXELS


func _burst(at: Vector2, color: Color, count: int, power: float) -> void:
	for i: int in count:
		var spark: Spark = Spark.new()
		spark.at = at
		var angle: float = randf_range(PI * 0.55, PI * 1.6)
		spark.speed = Vector2.from_angle(angle) * randf_range(0.25, 1.0) * power
		spark.life = randf_range(0.35, 0.9)
		spark.color = color
		spark.pixels = 1 + int(randf() < 0.35)
		sparks.append(spark)


func _process(delta: float) -> void:
	var left: Array[Spark] = []
	for spark: Spark in sparks:
		spark.life -= delta
		if spark.life > 0.0:
			spark.speed.y += SPARK_GRAVITY * delta
			spark.at += spark.speed * delta
			left.append(spark)
	sparks = left
	for ring: Ring in rings:
		ring.age += delta
	rings = rings.filter(func(ring: Ring) -> bool: return ring.age < RING_SECONDS)
	queue_redraw()


func _draw() -> void:
	var pixel: float = PixelArt.ART
	for ring: Ring in rings:
		var grown: float = ring.age / RING_SECONDS
		var radius: float = RING_START + ring.size * sqrt(grown)
		var keep: float = RING_KEEP * ring.share * (1.0 - grown)
		PixelDots.ring(self, ring.at, radius, ring.color, pixel, keep)
	for spark: Spark in sparks:
		# A chip shrinks to one pixel before it is gone.
		var pixels: int = spark.pixels if spark.life > 0.2 else 1
		# As `PixelDots.dot`, written out: thousands fly under the fist (#124).
		draw_rect(
			Rect2((spark.at / pixel).floor() * pixel, Vector2.ONE * (pixel * pixels)), spark.color
		)
