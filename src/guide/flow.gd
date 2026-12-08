class_name Flow
extends RefCounted
## The chain from the mountain to the press (spec 07 §2.3, §8): dig, carry, lift, belt, press. How
## many things a second each link passed lately, measured from the game's own running totals, and
## which link is the limit right now.

enum Link { DIG, CARRY, LIFT, BELT, PRESS }

## What the flow bar calls each link.
const NAMES: PackedStringArray = ["Dig", "Carry", "Lift", "Belt", "Press"]

## Rates count the last this many seconds.
var window: float

## When each sample was taken (seconds since the first) and the totals then, oldest first.
var _times: PackedFloat64Array = []
var _totals: Array[PackedInt64Array] = []
var _clock: float = 0.0


func _init(new_window: float) -> void:
	window = maxf(new_window, 0.1)


## `seconds` passed since the last sample; `totals` holds, for each `Link`, how many things it has
## passed in all. Only the differences count, so a total may start anywhere (a loaded save).
func sample(seconds: float, totals: PackedInt64Array) -> void:
	_clock += maxf(seconds, 0.0)
	_times.append(_clock)
	_totals.append(totals.duplicate())
	# Keep the newest sample that is at least `window` old, and everything after it.
	while _times.size() > 2 and _clock - _times[1] >= window:
		_times.remove_at(0)
		_totals.remove_at(0)


## Things a second `link` passed over the last `window` seconds (0 until two samples are there).
func rate(link: Link) -> float:
	if _times.size() < 2:
		return 0.0
	var span: float = _times[-1] - _times[0]
	if span <= 0.0:
		return 0.0
	var first: PackedInt64Array = _totals[0]
	var last: PackedInt64Array = _totals[-1]
	if link >= first.size() or link >= last.size():
		return 0.0
	return maxf(0.0, float(last[link] - first[link])) / span


## The limit: of the links in use, the one furthest along the chain with things waiting in front of
## it (a jam further up only grows because of it). With nothing waiting anywhere, the chain keeps
## up with the digging, so digging is the limit.
static func limit(in_use: Array[bool], waiting: Array[bool]) -> Link:
	for link: int in range(Link.PRESS, Link.DIG, -1):
		if link < in_use.size() and link < waiting.size() and in_use[link] and waiting[link]:
			return link as Link
	return Link.DIG


## "40/s", "0.5/s", "1.2K/s".
static func words(per_second: float) -> String:
	return Income.rate_words(per_second).trim_prefix("+")
