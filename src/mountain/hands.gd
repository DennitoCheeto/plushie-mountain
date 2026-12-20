class_name Hands
extends Node2D
## Your fist (spec 06 §9): click or hold anywhere, and what can be taken inside the circle around
## the pointer comes off, nearest first. The thing nearest the pointer shakes for one pull, then the
## punch takes it and the rest of the circle, up to `Upgrades.fist_most`, two things deep. A quick click
## still lands its punch; holding punches again and again. With a heavy thing in the circle it hits that
## until it breaks; every fist level cracks it more (spec 08b §5). A circle with only buried things says
## so, and a click on empty air makes a small puff.
## The circle shows as a ring of pixels. The held thing shakes sideways by whole art pixels and is
## lifted one, never turned.
##
## Full punches cost stamina (spec 08 §4): with too little left a punch is weak (it takes longer and
## loosens less), and the fist rests whenever it does nothing. The bar under the pointer shows it.
##
## Pointed at a big pile the hand grabs instead (spec 08b §5, choice 2A): a handful flies onto the
## nearest belt or lift stop, or into the press when that is near. It costs stamina like a punch.

signal grabbed(kind: ThingKind)
## The thing is gone from the mountain. `flyer` is its drawing, now the receiver's to animate.
signal pulled(kind: ThingKind, flyer: MeshInstance2D)
## Everything in the circle is buried; said once per press.
signal buried(at: Vector2)
## It hits a big thing, which only cracks. Said once per press, and only the first few times.
signal too_heavy(at: Vector2)
## A word at the pointer: the fist is tired, or there is nowhere to throw a handful. Each is said the
## first few times only.
signal noted(at: Vector2, note: String)
## So many things it threw came down where they go home on their own.
signal threw(count: int)
## It threw these things (the ids of their kinds) into the press.
signal delivered(kinds: Array[StringName])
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
## Each note is said this often in a game.
const NOTE_TIMES: int = 3
const TIRED_NOTE: String = "Your fist is tired. Let go for a moment!"
const NOWHERE_NOTE: String = "Nowhere to throw it! A belt or a lift stop would take it."
## Grabbing, the hand reaches at most this far to each side, however wide the fist's circle is; its ring
## closes to this share of it.
const GRAB_REACH: float = 260.0
const GRAB_CLOSES: float = 0.45
const GRAB_RING: Color = Color("#feae34")

var mountain: Mountain
var gear: Upgrades
var debris: Debris
var crew: CrewRules
## Where a handful can go; without them only into the press.
var belts: Belts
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
## The hand closes around a handful of the pile under the pointer, on this level.
var grabbing: bool = false
var grab_level: int = 0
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
	if is_busy():
		# A punch is still on its way: this press only keeps the fist going.
		return
	_aim()
	if is_busy():
		return
	_complained = true
	if _is_on_pile(_level_at(pointer)):
		_note(NOWHERE_NOTE)
		return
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


## A punch or a grab is on its way.
func is_busy() -> bool:
	return grabbing or target != Mountain.NONE


## How long the pull on its way takes: a weak one takes longer, a handful too.
func _this_pull() -> float:
	if grabbing:
		return pull_seconds() * maxf(gear.rules.grab_pull, gear.rules.tired_pull if _weak else 1.0)
	return pull_seconds() * (gear.rules.tired_pull if _weak else 1.0)


## The most things the punch on its way takes.
func _this_most() -> int:
	return Smasher.roll(stamina.tired_most() if _weak else gear.fist_most())


## The most things a rested fist grabs at a pile at once, on average.
func grab_most() -> float:
	return gear.fist_most() * gear.rules.grab_times


## The cracks a punch leaves in a big thing: every fist level adds one.
func cracks() -> int:
	return mountain.grid.rules.hand_cracks + gear.tree.levels_of(&"fist")


## There is too little left for a full punch.
func is_tired() -> bool:
	return not stamina.is_enough(pull_seconds())


## The circle a punch takes from.
func radius() -> float:
	return gear.fist_radius()


## Every drawn frame, so the shake keeps up on fast screens too.
func _process(delta: float) -> void:
	_work(delta)
	if grabbing:
		# The ring closes.
		queue_redraw()
	if stamina.is_full() and not holding:
		_told = false
	bar.show_at(pointer, zoom, is_tired(), holding or not stamina.is_full())


func _work(delta: float) -> void:
	if grabbing:
		_work_grab(delta)
		return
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
	if holding and _grab_level_at(pointer) >= 0:
		# The pointer moved from the mountain onto a big pile.
		_kept = progress
		_drop()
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


## One frame of grabbing: the hand closes, then the handful flies. It lets go when the pile is gone or
## the pointer left it.
func _work_grab(delta: float) -> void:
	if not _is_on_pile(grab_level) or is_nan(_throw_x(grab_level)):
		_stop_grabbing()
		_look_again = 0.0
		return
	progress += delta / _this_pull()
	stamina.punch(delta, not _weak)
	if progress < 1.0:
		return
	_throw()
	_stop_grabbing()
	if holding:
		_aim()


func _stop_grabbing() -> void:
	_kept = minf(progress, 0.99) if progress < 1.0 else 0.0
	grabbing = false
	queue_redraw()


## How far to each side the hand reaches into a pile.
func grab_reach() -> float:
	return clampf(radius(), Debris.SPOT * 2.0, GRAB_REACH)


## The handful flies: oldest things first, to where it goes home on its own.
func _throw() -> void:
	var most: float = stamina.tired_most() if _weak else grab_most()
	var level: int = grab_level
	var things: Array[MeshInstance2D] = debris.take(
		pointer.x, grab_reach(), Smasher.roll(most), level
	)
	if things.is_empty():
		return
	var x: float = _throw_x(level)
	var over: float = mountain.grid.rules.cell
	var to: Vector2 = Vector2(x, debris.floor_of(level) - over)
	debris.toss(things, to, _on_landed.bind(level, x))


## The handful came down at `x`: the press, the belt or the lift stop there takes it. Where nothing does
## any more it falls and lies around again.
func _on_landed(things: Array[MeshInstance2D], level: int, x: float) -> void:
	if things.is_empty():
		return
	if level == 0 and x == crew.home_x:
		var kinds: Array[StringName] = []
		for node: MeshInstance2D in things:
			kinds.append(node.get_meta(Debris.KIND, &""))
			node.queue_free()
		threw.emit(kinds.size())
		delivered.emit(kinds)
	elif belts != null and _caught(level, x, things):
		threw.emit(things.size())
	else:
		for node: MeshInstance2D in things:
			debris.throw(node)


## Where a handful grabbed at the pointer on `level` goes: the nearest of the belts and the lift stop with
## room there, and the press when it is at most `CrewRules.throw_home_reach` away. NAN: nowhere.
func _throw_x(level: int) -> float:
	var best: float = NAN if belts == null else _catch_x(level, pointer.x)
	var home: float = absf(crew.home_x - pointer.x)
	if level == 0 and home <= crew.throw_home_reach:
		if is_nan(best) or home < absf(best - pointer.x):
			best = crew.home_x
	return best


## Where something thrown from `x` on `level` best comes down to go home on its own: the end of the
## nearest running belt or the lift stop, with room for more; NAN for none.
func _catch_x(level: int, x: float) -> float:
	var belt: Belt = belts.nearest(level, x, belts.all.filter(belts.is_full))
	var best: float = NAN if belt == null else belt.right
	var stop: float = belts.lifts.drop_x()
	if level > 0 and belts.lifts.takes(level) and (is_nan(best) or absf(stop - x) < absf(best - x)):
		best = stop
	return best


## Leaves `things` that came down at `x` on `level` on the belt or at the lift stop there. False when
## nothing takes them any more.
func _caught(level: int, x: float, things: Array[MeshInstance2D]) -> bool:
	var at: float = _catch_x(level, x)
	if is_nan(at):
		return false
	if level > 0 and at == belts.lifts.drop_x():
		belts.lifts.drop(level, things)
	else:
		belts.put(belts.nearest(level, x, belts.all.filter(belts.is_full)), things)
	return true


## The level whose pile could lie under `point`: what comes loose there lands on it.
func _level_at(point: Vector2) -> int:
	if debris.pit == null:
		return 0
	# A little under its floor line still means that level.
	return debris.pit.level_under(point.y - Debris.UNDER_PILE)


func _is_on_pile(level: int) -> bool:
	return debris.is_pile_at(pointer, level)


## The level whose big pile lies under `point` and can be thrown somewhere; -1 for none: then the fist
## punches. Big is what the crew calls big too (`CrewRules.help_from`, spec 08b §4).
func _grab_level_at(point: Vector2) -> int:
	var level: int = _level_at(point)
	var big: float = Smasher.pile_limit_of(crew, gear) * crew.help_from
	if debris.loose_on(level) < big or not debris.is_pile_at(point, level):
		return -1
	return -1 if is_nan(_throw_x(level)) else level


func _start_grabbing(level: int) -> void:
	_drop()
	grab_level = level
	grabbing = true
	_wind_up()
	progress = _kept
	_kept = 0.0


## The reach of the fist around the pointer: a ring of pixels, broken while the mouse is up and
## whole while it is held. Around a pile it is orange, and closes like a hand.
func _draw() -> void:
	var pixel: float = maxf(PixelArt.ART, ceilf(1.0 / zoom))
	if grabbing:
		var closed: float = lerpf(1.0, GRAB_CLOSES, clampf(progress, 0.0, 1.0))
		PixelDots.ring(self, pointer, grab_reach() * closed, GRAB_RING, pixel, 1.0)
		return
	PixelDots.ring(self, pointer, radius(), RING, pixel, 1.0 if holding else 0.35)


## Shows the held thing `pixels` art pixels to the side by `sin(phase)`, lifted `HELD_LIFT`.
func _shake(phase: float, pixels: float) -> void:
	var side: float = roundf(sin(phase) * pixels)
	_held.position = _rest + Vector2(side, -HELD_LIFT) * PixelArt.ART


## The shaking thing still lies where it was and the fist still gets at it.
func _still_there() -> bool:
	return mountain.grid.id_at(target) == target_id and mountain.grid.is_in_fist_reach(target)


## While held, the shaking thing has left the circle (the pointer moved on).
func _moved_away() -> bool:
	if not holding or target == Mountain.NONE:
		return false
	var reach: float = radius() + mountain.grid.rules.cell
	return mountain.grid.centre(target).distance_to(pointer) > reach


## A big pile under the pointer is grabbed, else the mountain is punched; a small pile with nothing to
## punch around it is grabbed too.
func _aim() -> void:
	var pile: int = _grab_level_at(pointer)
	if pile >= 0:
		_start_grabbing(pile)
		return
	var at: Vector2i = mountain.aim(pointer, radius())
	var level: int = _level_at(pointer)
	if at == Mountain.NONE and _is_on_pile(level) and not is_nan(_throw_x(level)):
		_start_grabbing(level)
		return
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
		if _may_say(&"heavy"):
			too_heavy.emit(pointer)
	grabbed.emit(ThingLook.kind_of(mountain.grid, target_id))


## The next punch starts: a full one while there is enough stamina for it.
func _wind_up() -> void:
	progress = 0.0
	_weak = is_tired()
	if not _weak or _told:
		return
	_told = true
	_note(TIRED_NOTE)


func _note(note: String) -> void:
	if _may_say(note):
		noted.emit(pointer, note)


## True the first `NOTE_TIMES` times it is asked for this note.
func _may_say(note: String) -> bool:
	_said[note] = _said.get(note, 0) + 1
	return _said[note] <= NOTE_TIMES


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
## else the fist gets at in the circle, nearest the pointer first.
func _pop() -> void:
	var most: int = _this_most()
	if _stuck:
		if not mountain.crack(target, cracks()):
			if mountain.loosen(pointer, radius(), most, pulled.emit, false, true) > 0:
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
	if mountain.remove(at, true):
		pulled.emit(kind, flyer)
	else:
		# Never throw a thing that stays in the mountain: it would come home twice.
		flyer.queue_free()
		mountain.put_back()
	_say_punched()
	mountain.loosen(pointer, radius(), most - 1, pulled.emit, false, true)


## A weak punch sends out no shockwave.
func _say_punched() -> void:
	if not _weak:
		punched.emit(pointer, radius())
