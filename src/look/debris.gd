class_name Debris
extends Node2D
## Things knocked loose: they fly towards home, bounce and fade (haulers will carry them later).

const GRAVITY: float = 1700.0


class Bit:
	var node: MeshInstance2D
	var speed: Vector2
	var spin: float
	var life: float
	var floor_y: float


var ground_y: float

var _bits: Array[Bit] = []


func _init(new_ground_y: float) -> void:
	ground_y = new_ground_y


## Takes over the drawing of a thing that came loose.
func throw(node: MeshInstance2D) -> void:
	var bit: Bit = Bit.new()
	bit.node = node
	bit.speed = Vector2(randf_range(-520.0, -110.0), randf_range(-620.0, -150.0))
	bit.spin = randf_range(-9.0, 9.0)
	bit.life = randf_range(1.4, 2.0)
	bit.floor_y = ground_y + randf_range(0.0, 30.0)
	add_child(node)
	_bits.append(bit)


func count() -> int:
	return _bits.size()


func _process(delta: float) -> void:
	for bit: Bit in _bits:
		var node: MeshInstance2D = bit.node
		bit.speed.y += GRAVITY * delta
		node.position += bit.speed * delta
		node.rotation += bit.spin * delta
		if node.position.y > bit.floor_y and bit.speed.y > 0.0:
			node.position.y = bit.floor_y
			bit.speed = Vector2(bit.speed.x * 0.6, -bit.speed.y * 0.35)
			bit.spin *= 0.5
		bit.life -= delta
		node.modulate.a = clampf(bit.life * 2.0, 0.0, 1.0)
		node.scale = Vector2.ONE * clampf(0.4 + bit.life * 0.6, 0.4, 1.0)
		if bit.life <= 0.0:
			node.queue_free()
	_bits = _bits.filter(func(bit: Bit) -> bool: return bit.life > 0.0)
