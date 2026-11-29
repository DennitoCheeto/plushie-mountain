class_name Hands
extends Node2D
## Your hands: hold the mouse on a reachable thing, it wobbles, then pops loose.

signal grabbed(kind: ThingKind)
## The thing is gone from the mountain. `flyer` is its drawing, now the receiver's to animate.
signal pulled(kind: ThingKind, flyer: MeshInstance2D)
## The thing pointed at is buried; said once per press.
signal buried(at: Vector2)

const WOBBLE: float = 0.22
const WOBBLE_SPEED: float = 28.0
const HELD_SCALE: float = 1.15

var mountain: Mountain
var holding: bool = false
## Where the mouse points, in the world.
var pointer: Vector2 = Vector2.ZERO
var target: Vector2i = Mountain.NONE
## The id of the thing being pulled.
var target_id: int = -1
## 0..1 of the way to popping loose.
var progress: float = 0.0

var _held: MeshInstance2D
var _tilt: float = 0.0
var _complained: bool = false


func _init(new_mountain: Mountain) -> void:
	mountain = new_mountain


func press(point: Vector2) -> void:
	holding = true
	_complained = false
	pointer = point
	_aim()


func move(point: Vector2) -> void:
	pointer = point
	if holding:
		_aim()


func release() -> void:
	holding = false
	_drop()


## Every drawn frame, so the wobble is smooth on fast screens too.
func _process(delta: float) -> void:
	if not holding:
		return
	# The pointer may rest while the mountain changes under it.
	_aim()
	if target == Mountain.NONE:
		return
	progress += delta / mountain.grid.rules.pull_seconds
	_held.rotation = (
		_tilt + sin(progress * mountain.grid.rules.pull_seconds * WOBBLE_SPEED) * WOBBLE
	)
	if progress >= 1.0:
		_pop()


func _aim() -> void:
	var at: Vector2i = mountain.pick(pointer)
	if at != Mountain.NONE and not mountain.grid.is_reachable(at):
		if not _complained:
			_complained = true
			buried.emit(pointer)
		at = Mountain.NONE
	# The thing under the pointer can change while the pointer rests: what fell there is next.
	if at == target and (at == Mountain.NONE or mountain.grid.id_at(at) == target_id):
		return
	_drop()
	if at != Mountain.NONE and mountain.is_resting(mountain.grid.id_at(at)):
		_grab(at)


func _grab(at: Vector2i) -> void:
	target = at
	target_id = mountain.grid.id_at(at)
	progress = 0.0
	mountain.lift(target_id)
	var pose: Transform2D = ThingLook.pose(mountain.grid, target_id, at)
	_tilt = pose.get_rotation()
	_held = MeshInstance2D.new()
	_held.mesh = ThingLook.shape_of(mountain.grid, target_id).mesh()
	_held.material = ThingMesh.felt()
	_held.position = pose.origin
	_held.rotation = _tilt
	_held.scale = Vector2.ONE * HELD_SCALE
	add_child(_held)
	grabbed.emit(ThingLook.kind_of(mountain.grid, target_id))


func _drop() -> void:
	if target == Mountain.NONE:
		return
	target = Mountain.NONE
	target_id = -1
	_held.queue_free()
	_held = null
	mountain.put_back()


func _pop() -> void:
	var at: Vector2i = target
	var flyer: MeshInstance2D = _held
	var kind: ThingKind = ThingLook.kind_of(mountain.grid, target_id)
	target = Mountain.NONE
	target_id = -1
	_held = null
	remove_child(flyer)
	mountain.remove(at)
	pulled.emit(kind, flyer)
