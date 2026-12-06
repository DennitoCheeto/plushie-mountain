class_name Hands
extends Node2D
## Your hands: hold the mouse on a reachable thing, it shakes, then pops loose. A bought fist pulls
## faster and punches loose everything reachable in a circle around the pointer, shown as a ring of
## pixels. The held thing shakes sideways by whole art pixels and is lifted one, never turned.

signal grabbed(kind: ThingKind)
## The thing is gone from the mountain. `flyer` is its drawing, now the receiver's to animate.
signal pulled(kind: ThingKind, flyer: MeshInstance2D)
## The thing pointed at is buried; said once per press.
signal buried(at: Vector2)
## The thing pointed at is too heavy for hands: it only shakes. Said once per press.
signal too_heavy(at: Vector2)
## A punch knocked loose the circle of this radius around `at`.
signal punched(at: Vector2, radius: float)

## How far the held thing shakes to each side, in art pixels, and how fast.
const WOBBLE_PIXELS: float = 2.0
const WOBBLE_SPEED: float = 28.0
const HELD_LIFT: float = 1.0
## A heavy thing only shakes this much, a little faster.
const STUCK_PIXELS: float = 1.0
const STUCK_SPEED: float = 55.0
const RING: Color = Color("#2ce8f5")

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
## How close the view is; far out the ring's pixels grow, so that it never gets thinner than one
## screen pixel.
var zoom: float = 1.0:
	set(value):
		if value != zoom:
			zoom = value
			queue_redraw()

var _held: MeshInstance2D
## Where the held thing lies in the mountain; it shakes around this.
var _rest: Vector2
var _complained: bool = false
## The held thing is heavy: it shakes but never pops loose.
var _stuck: bool = false
var _shaken: float = 0.0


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


## Every drawn frame, so the shake keeps up on fast screens too.
func _process(delta: float) -> void:
	if not holding:
		return
	# The pointer may rest while the mountain changes under it.
	_aim()
	if target == Mountain.NONE:
		return
	if _stuck:
		_shaken += delta
		_shake(_shaken * STUCK_SPEED, STUCK_PIXELS)
		return
	progress += delta / pull_seconds()
	_shake(progress * pull_seconds() * WOBBLE_SPEED, WOBBLE_PIXELS)
	if progress >= 1.0:
		_pop()


## The reach of the fist around the pointer: a ring of pixels, broken while the mouse is up and
## whole while it is held.
func _draw() -> void:
	var radius: float = gear.fist_radius()
	if radius <= 0.0:
		return
	var pixel: float = maxf(PixelArt.ART, ceilf(1.0 / zoom))
	PixelDots.ring(self, pointer, radius, RING, pixel, 1.0 if holding else 0.35)


## Shows the held thing `pixels` art pixels to the side by `sin(phase)`, lifted `HELD_LIFT`.
func _shake(phase: float, pixels: float) -> void:
	var side: float = roundf(sin(phase) * pixels)
	_held.position = _rest + Vector2(side, -HELD_LIFT) * PixelArt.ART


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
	_rest = _held.position
	_shake(0.0, 0.0)
	add_child(_held)
	_stuck = mountain.grid.is_heavy(target_id)
	_shaken = 0.0
	if _stuck and not _complained:
		_complained = true
		too_heavy.emit(pointer)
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
	punched.emit(centre, radius)
	mountain.loosen(centre, radius, gear.fist_most(), pulled.emit)
