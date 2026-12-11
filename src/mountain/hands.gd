class_name Hands
extends Node2D
## Your fist (spec 06 §9): click or hold anywhere, and what can be taken inside the circle around
## the pointer comes off, nearest first. The thing nearest the pointer shakes for one pull, then the
## punch takes it and the rest of the circle, up to `Upgrades.fist_most`. A quick click still lands
## its punch; holding punches again and again. A circle with only heavy things shakes the nearest one
## ("Too heavy!"), one with only buried things says so, and a click on empty air makes a small puff.
## The circle shows as a ring of pixels. The held thing shakes sideways by whole art pixels and is
## lifted one, never turned.

signal grabbed(kind: ThingKind)
## The thing is gone from the mountain. `flyer` is its drawing, now the receiver's to animate.
signal pulled(kind: ThingKind, flyer: MeshInstance2D)
## Everything in the circle is buried; said once per press.
signal buried(at: Vector2)
## The thing pointed at is too heavy for hands: it only shakes. Said once per press.
signal too_heavy(at: Vector2)
## A punch knocked loose the circle of this radius around `at`.
signal punched(at: Vector2, radius: float)
## A click on empty air.
signal puffed(at: Vector2)

## How far the held thing shakes to each side, in art pixels, and how fast.
const WOBBLE_PIXELS: float = 2.0
const WOBBLE_SPEED: float = 28.0
const HELD_LIFT: float = 1.0
## A heavy thing only shakes this much, a little faster.
const STUCK_PIXELS: float = 1.0
const STUCK_SPEED: float = 55.0
const RING: Color = Color("#2ce8f5")
## While held with nothing to take (or only something heavy), the circle is looked through again
## this often, for things that slide into it.
const LOOK_AGAIN: float = 0.1

var mountain: Mountain
var gear: Upgrades
## The mouse button is down.
var holding: bool = false
## Where the mouse points, in the world.
var pointer: Vector2 = Vector2.ZERO
## The thing shaking before the punch (or a heavy one shaking for nothing).
var target: Vector2i = Mountain.NONE
## The id of the thing being pulled.
var target_id: int = -1
## 0..1 of the way to the punch.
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
var _look_again: float = 0.0


func _init(new_mountain: Mountain, new_gear: Upgrades) -> void:
	mountain = new_mountain
	gear = new_gear


func press(point: Vector2) -> void:
	holding = true
	_complained = false
	pointer = point
	queue_redraw()
	if target != Mountain.NONE:
		# A punch is still on its way: this press only keeps the fist going.
		return
	_aim()
	if target != Mountain.NONE:
		return
	_complained = true
	if mountain.has_any(pointer, radius()):
		buried.emit(pointer)
	else:
		puffed.emit(pointer)


func move(point: Vector2) -> void:
	pointer = point
	queue_redraw()


## Letting go: a punch on its way still lands, then the fist rests.
func release() -> void:
	holding = false
	queue_redraw()


## How long one pull takes with the fist bought so far.
func pull_seconds() -> float:
	return mountain.grid.rules.pull_seconds * gear.pull_factor()


## The circle a punch takes from.
func radius() -> float:
	return gear.fist_radius()


## Every drawn frame, so the shake keeps up on fast screens too.
func _process(delta: float) -> void:
	if target != Mountain.NONE and (_moved_away() or not _still_there()):
		# The pointer moved on, or the thing slid away or was buried: aim again.
		_drop()
		_look_again = 0.0
	if target == Mountain.NONE:
		if not holding:
			return
		# Held over nothing that can be reached: look again now and then for what slides in.
		_look_again -= delta
		if _look_again <= 0.0:
			_look_again = LOOK_AGAIN
			_aim()
		return
	progress += delta / pull_seconds()
	if _stuck:
		_shaken += delta
		_shake(_shaken * STUCK_SPEED, STUCK_PIXELS)
	else:
		_shake(progress * pull_seconds() * WOBBLE_SPEED, WOBBLE_PIXELS)
	if progress < 1.0:
		return
	_pop()
	if holding:
		_aim()
	else:
		_drop()


## The reach of the fist around the pointer: a ring of pixels, broken while the mouse is up and
## whole while it is held.
func _draw() -> void:
	var pixel: float = maxf(PixelArt.ART, ceilf(1.0 / zoom))
	PixelDots.ring(self, pointer, radius(), RING, pixel, 1.0 if holding else 0.35)


## Shows the held thing `pixels` art pixels to the side by `sin(phase)`, lifted `HELD_LIFT`.
func _shake(phase: float, pixels: float) -> void:
	var side: float = roundf(sin(phase) * pixels)
	_held.position = _rest + Vector2(side, -HELD_LIFT) * PixelArt.ART


## The shaking thing still lies where it was and can still be reached.
func _still_there() -> bool:
	return mountain.grid.id_at(target) == target_id and mountain.grid.is_reachable(target)


## While held, the shaking thing has left the circle (the pointer moved on).
func _moved_away() -> bool:
	if not holding or target == Mountain.NONE:
		return false
	var reach: float = radius() + mountain.grid.rules.cell
	return mountain.grid.centre(target).distance_to(pointer) > reach


func _aim() -> void:
	var at: Vector2i = mountain.aim(pointer, radius())
	if at == target and (at == Mountain.NONE or mountain.grid.id_at(at) == target_id):
		return
	_drop()
	if at != Mountain.NONE:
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
	_look_again = LOOK_AGAIN
	if _stuck and not _complained:
		_complained = true
		too_heavy.emit(pointer)
	grabbed.emit(ThingLook.kind_of(mountain.grid, target_id))


func _drop() -> void:
	if target == Mountain.NONE:
		return
	target = Mountain.NONE
	target_id = -1
	_stuck = false
	_held.queue_free()
	_held = null
	mountain.put_back()


## The punch lands: the shaking thing comes off (a heavy one stays and shakes on), and with it what
## else hands can take in the circle, nearest the pointer first.
func _pop() -> void:
	if _stuck:
		progress = 0.0
		var hits: int = mountain.grid.rules.hand_cracks
		if not mountain.crack(target, hits):
			if mountain.loosen(pointer, radius(), gear.fist_most(), pulled.emit) > 0:
				punched.emit(pointer, radius())
			return
		# The punch broke it: it comes off as junk, like any light thing.
		_stuck = false
		remove_child(_held)
		_held.free()
		_held = mountain.copy_of(target)
		add_child(_held)
	var at: Vector2i = target
	var flyer: MeshInstance2D = _held
	var kind: ThingKind = ThingLook.kind_of(mountain.grid, target_id)
	target = Mountain.NONE
	target_id = -1
	_held = null
	remove_child(flyer)
	if mountain.remove(at):
		pulled.emit(kind, flyer)
	else:
		# Never throw a thing that stays in the mountain: it would come home twice.
		flyer.queue_free()
		mountain.put_back()
	punched.emit(pointer, radius())
	mountain.loosen(pointer, radius(), gear.fist_most() - 1, pulled.emit)
