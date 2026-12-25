class_name BeltLoader
extends RefCounted
## Spec 08b §4 (A4, A6, #183): how junk gets onto the belts along the depths besides the heap at their
## start: haulers set their loads down on the band beside them, and where a belt reaches its face a
## share of what is knocked loose falls straight onto it. Pure logic; `Belts.loader`.

## A load set down beside a belt goes onto its band at most this far from where it is set down.
const SET_DOWN_REACH: float = 160.0

## The belts it loads (weak: they own this loader).
var belts: Belts:
	get:
		return _belts.get_ref() as Belts
## Things knocked loose that fell straight onto a belt at the face in all (`catch`).
var caught: int = 0

## Per level, the share of a thing still due to fall onto the belt there (`catch`).
var _catch_due: Dictionary[int, float] = {}
## `belts`, held weakly.
var _belts: WeakRef


func _init(new_belts: Belts) -> void:
	_belts = weakref(new_belts)


## `things` are set down on the band of `belt` near the world x `at`, where there is room, at most
## `SET_DOWN_REACH` away; what finds no room there goes onto the heap at its start.
func set_down(belt: Belt, things: Array, at: float) -> void:
	var gap: float = belts.pit.rules.belt_gap
	var from: float = clampf(at - belt.left, 0.0, belt.length())
	var rest: Array = []
	var step: int = 0
	for thing: Variant in things:
		var placed: bool = false
		while not placed and step * gap <= SET_DOWN_REACH:
			# Outwards from where it is set down: here, a gap ahead, a gap behind, two ahead ...
			var offset: float = ceilf(step / 2.0) * gap * (1.0 if step % 2 == 1 else -1.0)
			placed = belt.set_down(thing, from + offset, gap, belt.wide)
			if not placed:
				step += 1
		if not placed:
			rest.append(thing)
	belts.intake.came(belt, things.size() - rest.size())
	if not rest.is_empty():
		belts.put(belt, rest)
	belt.unused = 0.0


## The running belt along `level` (a depth, not home) that `x` is beside, from its left end to `reach`
## past its start; null for none, or when what it carries cannot go on at the shaft.
func beside(level: int, x: float, reach: float = 0.0) -> Belt:
	var belt: Belt = _running(level)
	return belt if belt != null and x >= belt.left and x <= belt.right + reach else null


## Where the belt along `level` reaches its face, the heap lies on it: true when it ends at most
## `belt_face_gap` and `belt_extend_at` before the face (it is about to be lengthened).
func reaches_face(level: int) -> bool:
	var belt: Belt = _running(level)
	if belt == null:
		return false
	var rules: PitRules = belts.pit.rules
	var face: float = belts.pit.face_x(belts.grid, level)
	return belt.right >= face - rules.belt_face_gap - rules.belt_extend_at


## A thing knocked loose on `level` lands at the world x `x`. Where the belt reaches its face and `x`
## is over its band (or just past its start), a share (`PitRules.belt_catch`) falls onto the band, the
## others lie in the heap. True when this one was caught: it is the belt's now.
func catch(level: int, x: float, thing: Variant) -> bool:
	var rules: PitRules = belts.pit.rules
	if rules.belt_catch <= 0.0 or not reaches_face(level):
		return false
	var belt: Belt = beside(level, x, rules.belt_face_gap)
	if belt == null or belts.is_full(belt):
		return false
	var due: float = _catch_due.get(level, 0.0) + rules.belt_catch
	_catch_due[level] = due
	if due < 1.0:
		return false
	_catch_due[level] = due - 1.0
	caught += 1
	set_down(belt, [thing], x)
	return true


## The running belt along the depth `level` whose things can go on at the shaft, or null.
func _running(level: int) -> Belt:
	if level < 1 or not belts.lifts.reaches(level):
		return null
	var belt: Belt = belts.level_belt(level)
	return belt if belt != null and belt.is_running() else null
