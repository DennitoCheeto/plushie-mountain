class_name Camp
extends Node2D
## The base in era 1: a striped tent, a campfire and a hand-cranked junk press. Haulers tip their
## load into the press at the doorstep (this node's position); it shakes, puffs and diamonds pop out
## of its chute. Everything is drawn in code.

const WARM: Color = Color("#ffbe5c")
const DIAMOND: Color = Color("#7ff3ff")
const DIAMOND_DARK: Color = Color("#2fb6d9")
const INK: Color = Color("#0b0a1d")
const CANVAS: Color = Color("#6a4fb0")
const STRIPE: Color = Color("#8f73d6")
const METAL: Color = Color("#4b4470")
const METAL_LIGHT: Color = Color("#7b72a8")
const WOOD: Color = Color("#7a5236")
## Where things stand, seen from the doorstep. New gremlins come out of the tent.
const TENT_X: float = -420.0
const FIRE_X: float = -250.0
const PRESS_X: float = -70.0
const DOOR_X: float = TENT_X + 10.0
## The press is drawn this much bigger than its numbers below; each bigger press (the skill tree)
## adds `PRESS_GROWTH` to that.
const PRESS_SCALE: float = 1.3
const PRESS_GROWTH: float = 0.16
## Where diamonds come out of the press, seen from the press.
const CHUTE: Vector2 = Vector2(-69.0, -27.0)
## Extra tents (the skill tree) stand along the road, this far apart, this big.
const TENTS_FROM: float = 300.0
const TENTS_APART: float = 170.0
const SMALL_TENT: float = 0.55
const PRESS_SECONDS: float = 0.6
## One press shows at most this many diamonds, and never more than `MOST_SHOWN` fly at once.
const MOST_PER_PRESS: int = 6
const MOST_SHOWN: int = 40
const DIAMOND_SECONDS: float = 1.6
const GRAVITY: float = 1100.0
const PUFF_SECONDS: float = 1.2


class Pop:
	var at: Vector2
	var speed: Vector2
	var age: float = 0.0
	var spin: float


class Puff:
	var at: Vector2
	var age: float = 0.0
	var size: float


var pops: Array[Pop] = []
var puffs: Array[Puff] = []
## How many bigger presses were bought; the press is drawn bigger with each.
var press_level: int = 0:
	set(value):
		press_level = value
		_press.scale = Vector2.ONE * press_scale()
## Extra tents standing along the road.
var tents: int = 0:
	set(value):
		tents = value
		_add_tents()

var _press: Node2D = Node2D.new()
var _tents: Array[Node2D] = []
var _wheel: Node2D = Node2D.new()
var _fire: Node2D = Node2D.new()
## Diamonds and puffs, drawn in front of the press; their glow is drawn additively.
var _bits: Node2D = Node2D.new()
var _shine: Node2D = Node2D.new()
var _fire_light: Sprite2D
var _press_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	var tent_light: Sprite2D = Glow.light(Color(WARM, 0.35), Vector2(360, 260))
	tent_light.position = Vector2(TENT_X, -60)
	add_child(tent_light)
	_fire_light = Glow.light(Color(WARM, 0.5), Vector2(420, 340))
	_fire_light.position = Vector2(FIRE_X, -40)
	add_child(_fire_light)
	var tent: Node2D = Node2D.new()
	tent.position.x = TENT_X
	tent.draw.connect(_draw_tent.bind(tent))
	add_child(tent)
	_fire.position.x = FIRE_X
	_fire.draw.connect(_draw_fire)
	add_child(_fire)
	_press.position.x = PRESS_X
	_press.scale = Vector2.ONE * press_scale()
	_press.draw.connect(_draw_press)
	add_child(_press)
	_wheel.position = Vector2(0, -66)
	_wheel.draw.connect(_draw_wheel)
	_press.add_child(_wheel)
	_bits.draw.connect(_draw_bits)
	add_child(_bits)
	_shine.material = Glow.additive()
	_shine.draw.connect(_draw_shine)
	add_child(_shine)


## A load went into the press and came out as `worth` diamonds.
func press(worth: int) -> void:
	_press_left = PRESS_SECONDS
	var puff: Puff = Puff.new()
	puff.at = Vector2(PRESS_X + 40.0, -260.0)
	puff.size = 40.0
	puffs.append(puff)
	var count: int = mini(worth, MOST_PER_PRESS)
	for i: int in count:
		if pops.size() >= MOST_SHOWN:
			break
		var pop: Pop = Pop.new()
		pop.at = chute()
		pop.speed = Vector2(randf_range(-170.0, -50.0), randf_range(-560.0, -320.0))
		# They come out one after the other.
		pop.age = -i * 0.08
		pop.spin = randf_range(-8.0, 8.0)
		pops.append(pop)


## True while the press is shaking.
func is_pressing() -> bool:
	return _press_left > 0.0


func press_scale() -> float:
	return PRESS_SCALE + PRESS_GROWTH * press_level


## Where diamonds come out of the press, and where they land.
func chute() -> Vector2:
	return Vector2(PRESS_X, 0.0) + CHUTE * press_scale()


## The extra tents standing now.
func tent_count() -> int:
	return _tents.size()


## Puts up the tents still missing, each with a puff, as if it was just pitched.
func _add_tents() -> void:
	while _tents.size() < tents:
		var tent: Node2D = Node2D.new()
		tent.position.x = TENTS_FROM + _tents.size() * TENTS_APART
		tent.scale = Vector2.ONE * SMALL_TENT
		tent.draw.connect(_draw_tent.bind(tent))
		add_child(tent)
		move_child(tent, 0)
		_tents.append(tent)
		var puff: Puff = Puff.new()
		puff.at = Vector2(tent.position.x, -60.0)
		puff.size = 60.0
		puffs.append(puff)


func _process(delta: float) -> void:
	_time += delta
	_press_left = maxf(_press_left - delta, 0.0)
	var shake: float = _press_left / PRESS_SECONDS
	_press.position = Vector2(PRESS_X + randf_range(-3.0, 3.0) * shake, -6.0 * shake)
	_wheel.rotation += delta * (0.6 + 9.0 * shake)
	for pop: Pop in pops:
		pop.age += delta
		if pop.age > 0.0:
			pop.speed.y += GRAVITY * delta
			pop.at += pop.speed * delta
			# They land on the ground and slide a little.
			if pop.at.y > -8.0:
				pop.at.y = -8.0
				pop.speed = Vector2(pop.speed.x * 0.5, -pop.speed.y * 0.3)
	pops = pops.filter(func(pop: Pop) -> bool: return pop.age < DIAMOND_SECONDS)
	for puff: Puff in puffs:
		puff.age += delta
		puff.at += Vector2(12.0, -60.0) * delta
	puffs = puffs.filter(func(puff: Puff) -> bool: return puff.age < PUFF_SECONDS)
	var flicker: float = 0.5 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 23.0)
	_fire_light.modulate.a = flicker
	_fire.queue_redraw()
	_bits.queue_redraw()
	_shine.queue_redraw()


func _draw_tent(on: Node2D) -> void:
	var left: Vector2 = Vector2(-130, 0)
	var right: Vector2 = Vector2(130, 0)
	var top: Vector2 = Vector2(0, -190)
	var outline: PackedVector2Array = [
		left + Vector2(-6, 2), top + Vector2(0, -8), right + Vector2(6, 2)
	]
	on.draw_colored_polygon(outline, INK)
	on.draw_colored_polygon([left, top, right], CANVAS)
	# Stripes running down from the top.
	for share: float in [-0.66, -0.2, 0.26, 0.72]:
		var foot: Vector2 = Vector2(share * 130.0, 0)
		var foot2: Vector2 = foot + Vector2(28, 0)
		on.draw_colored_polygon([top, foot, foot2], STRIPE)
	# The open flap, lit from inside.
	on.draw_colored_polygon([Vector2(-48, 0), Vector2(0, -118), Vector2(48, 0)], INK)
	on.draw_colored_polygon([Vector2(-40, 0), Vector2(0, -104), Vector2(40, 0)], WARM)
	on.draw_colored_polygon([Vector2(40, 0), Vector2(0, -110), Vector2(70, -8)], STRIPE)
	# A little flag on the pole.
	on.draw_line(top, top + Vector2(0, -40), INK, 5.0)
	on.draw_colored_polygon(
		[top + Vector2(2, -40), top + Vector2(38, -32), top + Vector2(2, -24)], Color("#ff6b8a")
	)


func _draw_fire() -> void:
	# Logs and a ring of stones.
	_fire.draw_line(Vector2(-34, -6), Vector2(30, -18), WOOD, 12.0)
	_fire.draw_line(Vector2(-30, -18), Vector2(34, -6), WOOD.darkened(0.2), 12.0)
	for x: float in [-44.0, -24.0, 0.0, 24.0, 44.0]:
		_fire.draw_circle(Vector2(x, -4), 10.0, METAL_LIGHT, true, -1.0, true)
	# Three flames that sway.
	for i: int in 3:
		var phase: float = _time * (7.0 + i * 2.3) + i * 2.0
		var height: float = 62.0 - i * 14.0 + 10.0 * sin(phase)
		var sway: float = 6.0 * sin(phase * 0.7)
		var width: float = 24.0 - i * 6.0
		var colour: Color = [Color("#ff7a2f"), Color("#ffb347"), Color("#fff0a8")][i]
		var flame: PackedVector2Array = [
			Vector2(-width, -14),
			Vector2(-width * 0.5, -14 - height * 0.5),
			Vector2(sway, -14 - height),
			Vector2(width * 0.5, -14 - height * 0.5),
			Vector2(width, -14),
		]
		_fire.draw_colored_polygon(flame, colour)


func _draw_press() -> void:
	# The hopper leans to the right, over the doorstep where the haulers tip their load.
	var hopper: PackedVector2Array = [
		Vector2(-30, -132), Vector2(30, -132), Vector2(110, -200), Vector2(-10, -200)
	]
	_press.draw_colored_polygon(_grown(hopper, 6.0), INK)
	_press.draw_colored_polygon(hopper, METAL_LIGHT)
	_press.draw_rect(Rect2(-62, -138, 124, 138).grow(6.0), INK)
	_press.draw_rect(Rect2(-62, -138, 124, 138), METAL)
	_press.draw_rect(Rect2(-62, -138, 124, 14), METAL_LIGHT)
	# The chute on the left, glowing a little.
	_press.draw_rect(Rect2(-80, -40, 22, 26), INK)
	_press.draw_rect(Rect2(-76, -36, 14, 18), DIAMOND_DARK)
	for x: float in [-50.0, 50.0]:
		for y: float in [-112.0, -14.0]:
			_press.draw_circle(Vector2(x, y), 4.0, METAL_LIGHT, true, -1.0, true)
	# The crank handle sticks out of the wheel's middle.
	_press.draw_circle(Vector2(0, -66), 40.0, INK, true, -1.0, true)


func _draw_wheel() -> void:
	_wheel.draw_circle(Vector2.ZERO, 34.0, WOOD, true, -1.0, true)
	_wheel.draw_circle(Vector2.ZERO, 26.0, METAL, true, -1.0, true)
	for i: int in 4:
		var spoke: Vector2 = Vector2.from_angle(i * PI / 2.0) * 30.0
		_wheel.draw_line(-spoke, spoke, WOOD, 7.0)
	_wheel.draw_circle(Vector2.ZERO, 7.0, METAL_LIGHT, true, -1.0, true)
	_wheel.draw_line(Vector2(30, 0), Vector2(30, -26), WOOD, 8.0)
	_wheel.draw_circle(Vector2(30, -26), 7.0, WARM, true, -1.0, true)


func _draw_bits() -> void:
	for puff: Puff in puffs:
		var share: float = puff.age / PUFF_SECONDS
		var radius: float = puff.size * (0.6 + share)
		var smoke: Color = Color(0.55, 0.52, 0.7, 0.45 * (1.0 - share))
		_bits.draw_circle(puff.at, radius, smoke, true, -1.0, true)
	for pop: Pop in pops:
		if pop.age < 0.0:
			continue
		var fade: float = minf(1.0, (DIAMOND_SECONDS - pop.age) * 3.0)
		var turn: float = sin(pop.age * pop.spin)
		_bits.draw_colored_polygon(_diamond(pop.at, 13.0, turn), Color(DIAMOND_DARK, fade))
		_bits.draw_colored_polygon(_diamond(pop.at, 8.0, turn), Color(DIAMOND, fade))


func _draw_shine() -> void:
	var soft: Texture2D = Glow.soft()
	for pop: Pop in pops:
		if pop.age < 0.0:
			continue
		var fade: float = minf(1.0, (DIAMOND_SECONDS - pop.age) * 3.0)
		var box: Rect2 = Rect2(pop.at - Vector2(36, 36), Vector2(72, 72))
		_shine.draw_texture_rect(soft, box, false, Color(DIAMOND, 0.6 * fade))
	var at: Vector2 = chute() + _press.position - Vector2(PRESS_X, 0.0)
	var chute: Rect2 = Rect2(at - Vector2(40, 40), Vector2(80, 80))
	_shine.draw_texture_rect(soft, chute, false, Color(DIAMOND, 0.25))


## A cut gem: four points around `at`, narrower as it turns.
static func _diamond(at: Vector2, size: float, turn: float) -> PackedVector2Array:
	var wide: float = size * (0.35 + 0.65 * absf(turn))
	return [
		at + Vector2(0, -size), at + Vector2(wide, 0), at + Vector2(0, size), at + Vector2(-wide, 0)
	]


## The polygon pushed out from its middle by `by` pixels, for an outline.
static func _grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in shape:
		middle += point
	middle /= shape.size()
	var grown: PackedVector2Array = []
	for point: Vector2 in shape:
		grown.append(point + (point - middle).normalized() * by)
	return grown
