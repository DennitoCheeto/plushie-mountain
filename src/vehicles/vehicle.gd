class_name Vehicle
extends Node2D
## What every vehicle has (spec 05 §5): its pixel-art parts on a rig that can bounce and shake, and
## far away, instead, a small block in its main colour. Its parts are measured in art pixels
## (`PixelArt.ART` world units each) from its spot on the road, facing the mountain.

## Driving, it bounces this many times a second.
const BOUNCE_FPS: float = 9.0

## The parts; hidden far away.
var _rig: Node2D = Node2D.new()
## Far away: a block `_dot_size` raccoon dots big in its main colour.
var _dot: Sprite2D = Sprite2D.new()
var _dot_size: Vector2 = Vector2.ONE
var _drawn_look: Gremlin.Look = Gremlin.Look.NEAR
var _time: float = 0.0
## How far it has rolled, in art pixels: its wheels or tracks turn with it.
var _rolled: float = 0.0


## Puts the rig and the far block in place; each vehicle calls it once it is in the world.
func _make_rig(colour: Color, dot_size: Vector2) -> void:
	_time = randf() * 9.0
	add_child(_rig)
	_dot.texture = Gremlin.square_texture()
	_dot.modulate = colour
	_dot.visible = false
	_dot_size = dot_size
	add_child(_dot)


## A part of the vehicle on the rig, at `at` (art pixels from its spot).
func _add_part(part: Sprite2D, at: Vector2) -> Sprite2D:
	part.position = at * PixelArt.ART
	_rig.add_child(part)
	return part


## Shows the parts near, the block far away.
func _check_look() -> void:
	if Gremlin.look != _drawn_look:
		_drawn_look = Gremlin.look
		_rig.visible = _drawn_look != Gremlin.Look.FAR
		_dot.visible = not _rig.visible
	if _dot.visible:
		_dot.scale = _dot_size * Gremlin.dot_size
		_dot.position = Vector2(0, -_dot.scale.y / 2.0)


## Which of `count` pictures that take turns `fps` times a second shows now.
func _beat(count: int, fps: float) -> int:
	return floori(_time * fps) % count


## The rig bounces up a pixel every other beat while it drives.
func _bounce(driving: bool) -> void:
	_rig.position.y = -PixelArt.ART if driving and _beat(2, BOUNCE_FPS) == 1 else 0.0


## Which wheel picture shows after rolling `_rolled`, a new one every `step` art pixels.
func _wheel_frame(step: float) -> int:
	return floori(_rolled / step) % 2


## Which of `count` sizes it is: how many of `sizes` (a level's number for each level) are smaller
## than `now`, never more than there are pictures.
static func size_picture(sizes: Array, now: float, count: int) -> int:
	var smaller: Dictionary[float, bool] = {}
	for each: Variant in sizes:
		if float(each) < now:
			smaller[float(each)] = true
	return mini(smaller.size(), count - 1)
