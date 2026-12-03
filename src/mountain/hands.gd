class_name Hands
extends Node2D
## Your hands: hold the mouse on a reachable thing, it wobbles, then pops loose. A bought fist pulls
## faster and punches loose everything reachable in a circle around the pointer, shown as a ring.

signal grabbed(kind: ThingKind)
## The thing is gone from the mountain. `flyer` is its drawing, now the receiver's to animate.
signal pulled(kind: ThingKind, flyer: MeshInstance2D)
## The thing pointed at is buried; said once per press.
signal buried(at: Vector2)
## A punch knocked loose the circle of this radius around `at`.
signal punched(at: Vector2, radius: float)

const WOBBLE: float = 0.22
const WOBBLE_SPEED: float = 28.0
const HELD_SCALE: float = 1.15
const RING: Color = Color("#38f2c8")

var mountain: Mountain
var gear: Upgrades
var holding: bool = false
## Where the mouse points, in the world.
var pointer: Vector2 = Vector2.ZERO
var target: Vector2i = Mountain.NONE
## The id of the thing being pulled.
var target_id: int = -1
## 0..1 of the way to popping loose.
var progress: float = 0.0
## How close the view is; the ring keeps the same width on the screen at any zoom.
var zoom: float = 1.0:
	set(value):
		if value != zoom:
			zoom = value
			queue_redraw()

var _held: MeshInstance2D
var _tilt: float = 0.0
var _complained: bool = false


func _init(new_mountain: Mountain, new_gear: Upgrades) -> void:
	mountain = new_mountain
	gear = new_gear


func press(point: Vector2) -> void:
	holding = true
	_complained = false
	pointer = point
	_aim()
	queue_redraw()


func move(point: Vector2) -> void:
	pointer = point
	if holding:
		_aim()
	if gear.fist_radius() > 0.0:
		queue_redraw()


func release() -> void:
	holding = false
	_drop()
	queue_redraw()


## How long one pull takes with the fist bought so far.
func pull_seconds() -> float:
	return mountain.grid.rules.pull_seconds * gear.pull_factor()


## Every drawn frame, so the wobble is smooth on fast screens too.
func _process(delta: float) -> void:
	if not holding:
		return
	# The pointer may rest while the mountain changes under it.
	_aim()
	if target == Mountain.NONE:
		return
	progress += delta / pull_seconds()
	_held.rotation = _tilt + sin(progress * pull_seconds() * WOBBLE_SPEED) * WOBBLE
	if progress >= 1.0:
		_pop()


## The reach of the fist around the pointer: faint, and bright while the mouse is held.
func _draw() -> void:
	var radius: float = gear.fist_radius()
	if radius <= 0.0:
		return
	var alpha: float = 0.7 if holding else 0.25
	draw_arc(pointer, radius, 0.0, TAU, 48, Color(RING, alpha), 3.0 / zoom, true)
	draw_circle(pointer, radius, Color(RING, alpha * 0.12), true, -1.0, true)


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
	_held = mountain.copy_of(at)
	_tilt = _held.rotation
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
	var centre: Vector2 = mountain.grid.centre(at)
	target = Mountain.NONE
	target_id = -1
	_held = null
	remove_child(flyer)
	mountain.remove(at)
	pulled.emit(kind, flyer)
	_punch(centre)


## Everything reachable within the fist's reach of `centre` comes loose too, nearest first.
func _punch(centre: Vector2) -> void:
	var radius: float = gear.fist_radius()
	if radius <= 0.0:
		return
	var grid: MountainGrid = mountain.grid
	var cells: int = ceili(radius / grid.rules.cell)
	var middle: Vector2i = grid.cell_at(centre)
	punched.emit(centre, radius)
	for i: int in gear.fist_most():
		var best: Vector2i = Mountain.NONE
		var best_distance: float = radius
		for row: int in range(-cells, cells + 1):
			for column: int in range(-cells, cells + 1):
				var at: Vector2i = middle + Vector2i(column, row)
				if not grid.is_reachable(at):
					continue
				var distance: float = grid.centre(at).distance_to(centre)
				if distance <= best_distance:
					best = at
					best_distance = distance
		if best == Mountain.NONE:
			return
		var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(best))
		var flyer: MeshInstance2D = mountain.copy_of(best)
		mountain.remove(best)
		pulled.emit(kind, flyer)
