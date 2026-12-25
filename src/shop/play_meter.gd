class_name PlayMeter
extends RefCounted
## What spec 08c §10 measures in the running game, added up while a bot plays it (`tools/play.gd`):
## how full the home belts are once they have a motor, how long junk waits at a machine without a
## break, how often a machine grew, and how many smashers carry while their pile is not full.

## Junk waits at a machine when more lies there than it carries in this many seconds.
const HELD_AFTER: float = 2.0

var belts: Belts
var lifts: Lifts

## Steps the machines grew by themselves.
var grown: int = 0
## The longest junk waited at one machine without a break, in seconds.
var longest_held: float = 0.0

var _motor_seconds: float = 0.0
var _filled: float = 0.0
var _smasher_seconds: float = 0.0
var _carrying: float = 0.0
## How long junk waits at each machine now, in seconds, by its name.
var _held: Dictionary[String, float] = {}


func _init(new_belts: Belts, new_lifts: Lifts) -> void:
	belts = new_belts
	lifts = new_lifts
	belts.pit.growth.grown.connect(_on_grown)


func _on_grown(_kind: StringName) -> void:
	grown += 1


## One frame; `smashers` are all smashers and big gremlins.
func tick(delta: float, smashers: Array[Smasher]) -> void:
	_measure_belts(delta)
	_note_held("home belt", belts.home_pile.size(), belts.home_per_second(), delta)
	for belt: Belt in belts.all:
		if not belt.home:
			var name: String = "belt %d" % belt.level
			_note_held(name, belt.pile.size(), belts.per_second(), delta)
	_note_held("lift", lifts.waiting(), lifts.per_second() + belts.pipe_rate(), delta)
	for smasher: Smasher in smashers:
		_smasher_seconds += delta
		if smasher.state == Smasher.State.CARRY and not smasher.is_face_full():
			_carrying += delta


## The share of the room on the running home belts that is taken, averaged over the time they had a
## motor; -1 while they never had one.
func belt_fill() -> float:
	return _filled / _motor_seconds if _motor_seconds > 0.0 else -1.0


## The share of the smashers that carry while the pile at their face is not full, averaged.
func carrying_share() -> float:
	return _carrying / _smasher_seconds if _smasher_seconds > 0.0 else 0.0


func _measure_belts(delta: float) -> void:
	if not belts.has_motor or not belts.home_running():
		return
	var things: int = 0
	var room: float = 0.0
	for belt: Belt in belts.all:
		if belt.home and belt.is_running():
			things += belt.count()
			room += belt.length() / belts.pit.rules.belt_gap * belts.lanes()
	if room > 0.0:
		_motor_seconds += delta
		_filled += minf(1.0, things / room) * delta


func _note_held(name: String, waiting: int, rate: float, delta: float) -> void:
	if rate <= 0.0 or waiting <= rate * HELD_AFTER:
		_held[name] = 0.0
		return
	_held[name] = _held.get(name, 0.0) + delta
	longest_held = maxf(longest_held, _held[name])
