class_name BeltLane
extends RefCounted
## One lane of a conveyor belt (`Belt`): the things lying on it, the one nearest the left end first.
## A belt to the far end of the mountain holds thousands (spec 08 §5), so nothing here looks at every
## one each frame: they all move as one (`run` is how far the lane has moved in all, `_marks` where on
## it each thing was put), and only those that closed up before a left end that takes nothing
## (`_closed`, the first ones, each a gap behind the one before) are kept apart.

## Taken-off things are dropped from the front of the lists once there are this many.
const TIDY: int = 256

## Things taken off this lane in all: a thing's number on the lane is this plus its index, as long as
## it lies there.
var taken: int = 0
var run: float = 0.0

var _things: Array = []
var _marks: PackedFloat64Array = []
## Where in the lists the first thing is: the ones before it were taken off.
var _first: int = 0
var _closed: int = 0
## The first closed-up thing's mark, and the gap between them.
var _front: float = 0.0
var _gap: float = 0.0


## How long a lane along `path` is (the junk pipe's, which bends).
static func length_of(path: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


func count() -> int:
	return _things.size() - _first


## The thing at `index`, 0 nearest the left end.
func thing(index: int) -> Variant:
	return _things[_first + index]


## How far the thing at `index` is from the left end.
func at(index: int) -> float:
	if index < _closed:
		return _front - run + index * _gap
	return _marks[_first + index] - run


## The first index at least `from` from the left end (`count` when there is none).
func first_from(from: float) -> int:
	var low: int = 0
	var high: int = count()
	while low < high:
		@warning_ignore("integer_division")
		var middle: int = (low + high) / 2
		if at(middle) < from:
			low = middle + 1
		else:
			high = middle
	return low


func things() -> Array:
	return _things.slice(_first)


## Where every thing lies, as `things` gives them.
func spots() -> PackedFloat32Array:
	var all: PackedFloat32Array = []
	all.resize(count())
	for i: int in all.size():
		all[i] = at(i)
	return all


## Lays a thing on it, `at` from the left end, behind all the others.
func put(new_thing: Variant, new_at: float) -> void:
	_things.append(new_thing)
	_marks.append(new_at + run)


## True when a thing can be set down `new_at` from the left end between the others: at least `gap` from
## both neighbours and behind those closed up before a left end that takes nothing (spec 08b §4).
func has_room(new_at: float, gap: float) -> bool:
	var index: int = first_from(new_at)
	if index < _closed or new_at < 0.0:
		return false
	if index > 0 and at(index - 1) > new_at - gap:
		return false
	return index >= count() or at(index) >= new_at + gap


## Sets a thing down `new_at` from the left end, between the others (`has_room` must be true).
func set_down(new_thing: Variant, new_at: float) -> void:
	var index: int = _first + first_from(new_at)
	_things.insert(index, new_thing)
	_marks.insert(index, new_at + run)


## Moves everything `step` to the left. What reaches the left end is added to `off` when `can_unload`;
## else it stops there and the rest close up behind it, `gap` apart.
func move(step: float, gap: float, can_unload: bool, off: Array) -> void:
	_gap = gap
	run += step
	if can_unload:
		while count() > 0 and at(0) <= 0.0:
			off.append(_take())
		return
	if count() == 0:
		return
	if _closed == 0 and at(0) <= 0.0:
		_closed = 1
		_front = run
	if _closed > 0:
		_front = maxf(_front, run)
		while _closed < count() and at(_closed) <= at(_closed - 1) + gap:
			_closed += 1


func _take() -> Variant:
	var first: Variant = _things[_first]
	_things[_first] = null
	_first += 1
	taken += 1
	if _closed > 0:
		_closed -= 1
		_front += _gap
	if _first >= TIDY and _first * 2 >= _things.size():
		_things = _things.slice(_first)
		_marks = _marks.slice(_first)
		_first = 0
	return first
