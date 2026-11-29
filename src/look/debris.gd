class_name Debris
extends Node2D
## Things knocked loose: they fly towards home, bounce and stay lying until a hauler takes them.

const GRAVITY: float = 1700.0
## A thing that would bounce slower than this stays down.
const REST_BELOW: float = 130.0
const LYING_SCALE: float = 0.7


class Bit:
	var node: MeshInstance2D
	var speed: Vector2
	var spin: float
	var floor_y: float
	## It has touched the ground, so it is no longer falling from above.
	var landed: bool = false


var ground_y: float
## Nothing flies or lies further left than this.
var left_edge: float

var _flying: Array[Bit] = []
## In the order they came to rest.
var _lying: Array[MeshInstance2D] = []


func _init(new_ground_y: float, new_left_edge: float) -> void:
	ground_y = new_ground_y
	left_edge = new_left_edge


## Takes over the drawing of a thing that came loose (or was dropped).
func throw(node: MeshInstance2D) -> void:
	var bit: Bit = Bit.new()
	bit.node = node
	bit.speed = Vector2(randf_range(-520.0, -110.0), randf_range(-620.0, -150.0))
	bit.spin = randf_range(-9.0, 9.0)
	bit.floor_y = ground_y + randf_range(0.0, 30.0)
	node.scale = Vector2.ONE
	add_child(node)
	_flying.append(bit)


## Everything loose, in the air or on the ground.
func count() -> int:
	return _flying.size() + _lying.size()


func lying_count() -> int:
	return _lying.size()


## The thing that has been lying around the longest, or null.
func oldest_lying() -> MeshInstance2D:
	return null if _lying.is_empty() else _lying[0]


## Hands over up to `most` things lying within `reach` of `x`, oldest first. They are the caller's
## to show from now on.
func take(x: float, reach: float, most: int) -> Array[MeshInstance2D]:
	var taken: Array[MeshInstance2D] = []
	for node: MeshInstance2D in _lying:
		if taken.size() >= most:
			break
		if absf(node.position.x - x) <= reach:
			taken.append(node)
	for node: MeshInstance2D in taken:
		_lying.erase(node)
		remove_child(node)
	return taken


## A thing coming down at least `min_speed` fast with its middle within `reach` of `at`, that has not
## had its try at bonking yet; or null.
func falling_at(at: Vector2, reach: float, min_speed: float) -> MeshInstance2D:
	for bit: Bit in _flying:
		if bit.landed or bit.speed.y < min_speed or bit.node.has_meta(Bonks.SPENT):
			continue
		# From above: a thing below the head does not count.
		if bit.node.position.y <= at.y and bit.node.position.distance_to(at) <= reach:
			return bit.node
	return null


## The thing springs off the head it hit (nothing happens when it is not a loose one).
func bounce_off(node: MeshInstance2D) -> void:
	for bit: Bit in _flying:
		if bit.node == node:
			bit.speed = Vector2(randf_range(-160.0, 160.0), -520.0)
			bit.spin = randf_range(-12.0, 12.0)


func _process(delta: float) -> void:
	var still_flying: Array[Bit] = []
	for bit: Bit in _flying:
		if _move(bit, delta):
			still_flying.append(bit)
		else:
			_lying.append(bit.node)
	_flying = still_flying


## Moves one thing; false when it has come to rest.
func _move(bit: Bit, delta: float) -> bool:
	var node: MeshInstance2D = bit.node
	bit.speed.y += GRAVITY * delta
	node.position += bit.speed * delta
	node.rotation += bit.spin * delta
	node.scale = node.scale.move_toward(Vector2.ONE * LYING_SCALE, delta * 0.4)
	if node.position.x < left_edge:
		node.position.x = left_edge
		bit.speed.x = absf(bit.speed.x) * 0.5
	if node.position.y <= bit.floor_y or bit.speed.y <= 0.0:
		return true
	node.position.y = bit.floor_y
	bit.landed = true
	if bit.speed.y * 0.35 < REST_BELOW:
		node.scale = Vector2.ONE * LYING_SCALE
		return false
	bit.speed = Vector2(bit.speed.x * 0.6, -bit.speed.y * 0.35)
	bit.spin *= 0.5
	return true
