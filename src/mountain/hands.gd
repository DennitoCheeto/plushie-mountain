class_name Hands
extends Node2D
## Your fist (spec 06 §9): click or hold anywhere, and what can be taken inside the circle around
## the pointer comes off, nearest first. The thing nearest the pointer shakes for one pull, then the
## punch takes it and the rest of the circle, up to `Upgrades.fist_most`. A quick click still lands
## its punch; holding punches again and again. A circle with only heavy things shakes the nearest one
## ("Too heavy!"), one with only buried things says so, and a click on empty air makes a small puff.
## The circle shows as a ring of pixels. The held thing shakes sideways by whole art pixels and is
## lifted one, never turned.
##
## Full punches cost stamina (spec 08 §4): with too little left a punch is weak (it takes longer and
## loosens less), and the fist rests whenever it does nothing. The bar under the pointer shows it.
## While far too much lies around, punches are weak as well, and cost nothing.

signal grabbed(kind: ThingKind)
## The thing is gone from the mountain. `flyer` is its drawing, now the receiver's to animate.
signal pulled(kind: ThingKind, flyer: MeshInstance2D)
## Everything in the circle is buried; said once per press.
signal buried(at: Vector2)
## The thing pointed at is too heavy for hands: it only shakes. Said once per press.
signal too_heavy(at: Vector2)
## From now on it punches weakly, and why: it is tired, or too much lies around. Each is said the
## first few times only.
signal weakened(at: Vector2, note: String)
## A full punch knocked loose the circle of this radius around `at`.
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
## `weakened` says each note this often in a game.
const NOTE_TIMES: int = 3
const TIRED_NOTE: String = "Your fist is tired. Let go for a moment!"
const FULL_NOTE: String = "Too much lies around! Let the haulers catch up."

var mountain: Mountain
var gear: Upgrades
var debris: Debris
var crew: CrewRules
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

var stamina: Stamina
var bar: StaminaBar

var _held: MeshInstance2D
## Where the held thing lies in the mountain; it shakes around this.
var _rest: Vector2
var _complained: bool = false
## The held thing is heavy: it shakes but never pops loose.
var _stuck: bool = false
var _shaken: float = 0.0
var _look_again: float = 0.0
## The punch on its way is a weak one: there was too little stamina left for a full one.
var _weak: bool = false
## How far the punch was whose thing slid away: the next thing gets it. Else a tired fist's slow
## punches hardly ever land where much slides.
var _kept: float = 0.0
## How often each note was said, and whether one was since the fist was last rested.
var _said: Dictionary[String, int] = {}
var _told: bool = false


func _init(
	new_mountain: Mountain, new_gear: Upgrades, new_debris: Debris, new_crew: CrewRules
) -> void:
	mountain = new_mountain
	crew = new_crew
	debris = new_debris
	gear = new_gear
	stamina = Stamina.new(gear)
	bar = StaminaBar.new(stamina)
	add_child(bar)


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


## How long one full pull takes with the fist bought so far.
func pull_seconds() -> float:
	return mountain.grid.rules.pull_seconds * gear.pull_factor()


## How long the pull on its way takes: a weak one takes longer.
func _this_pull() -> float:
	return pull_seconds() * (gear.rules.tired_pull if _weak else 1.0)


## The most things the punch on its way takes.
func _this_most() -> int:
	return Smasher.roll(stamina.tired_most() if _weak else gear.fist_most())


## There is too little left for a full punch.
func is_tired() -> bool:
	return not stamina.is_enough(pull_seconds())


## Far too much lies around for full punches: more than the crew's piles may hold, on all levels.
func is_crowded() -> bool:
	var limit: int = Smasher.pile_limit_of(crew, gear)
	var beyond: int = 0
	for level: int in Pit.levels_of(gear):
		beyond += maxi(0, debris.loose_on(level) - limit)
	return beyond >= crew.fist_extra


## The circle a punch takes from.
func radius() -> float:
	return gear.fist_radius()


## Every drawn frame, so the shake keeps up on fast screens too.
func _process(delta: float) -> void:
	_work(delta)
	if stamina.is_full() and not holding:
		_told = false
	bar.show_at(pointer, zoom, is_tired() or is_crowded(), holding or not stamina.is_full())


func _work(delta: float) -> void:
	if target != Mountain.NONE and (_moved_away() or not _still_there()):
		# The pointer moved on, or the thing slid away or was buried: aim again.
		_kept = progress
		_drop()
		_look_again = 0.0
	if target == Mountain.NONE:
		stamina.rest(delta)
		if not holding:
			_kept = 0.0
			return
		# Held over nothing that can be reached: look again now and then for what slides in.
		_look_again -= delta
		if _look_again <= 0.0:
			_look_again = LOOK_AGAIN
			_aim()
		return
	progress += delta / _this_pull()
	stamina.punch(delta, not _weak)
	if _stuck:
		_shaken += delta
		_shake(_shaken * STUCK_SPEED, STUCK_PIXELS)
	else:
		_shake(progress * _this_pull() * WOBBLE_SPEED, WOBBLE_PIXELS)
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
	_wind_up()
	progress = _kept
	_kept = 0.0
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


## The next punch starts: a full one while there is enough stamina for it.
func _wind_up() -> void:
	progress = 0.0
	_weak = is_tired() or is_crowded()
	if not _weak or _told:
		return
	_told = true
	var note: String = TIRED_NOTE if is_tired() else FULL_NOTE
	_said[note] = _said.get(note, 0) + 1
	if _said[note] <= NOTE_TIMES:
		weakened.emit(pointer, note)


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
	var most: int = _this_most()
	if _stuck:
		if not mountain.crack(target, mountain.grid.rules.hand_cracks):
			if mountain.loosen(pointer, radius(), most, pulled.emit) > 0:
				_say_punched()
			_wind_up()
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
	_say_punched()
	mountain.loosen(pointer, radius(), most - 1, pulled.emit)


## A weak punch sends out no shockwave.
func _say_punched() -> void:
	if not _weak:
		punched.emit(pointer, radius())
