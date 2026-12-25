class_name BeltIntake
extends RefCounted
## How many things a second came to the home belts (they share one pile) and to each belt along a
## level lately (spec 08c §5): the belts are fitted to it. Not saved.

## The key of the home belts.
const HOME: int = -1

var _came: Dictionary[int, int] = {}
var _coming: Dictionary[int, float] = {}


## `count` things came to `belt`, to its pile or straight onto it.
func came(belt: Belt, count: int) -> void:
	came_to(_key(belt), count)


## The same for the home belts (`HOME`) or the belt along level `key`.
func came_to(key: int, count: int) -> void:
	_came[key] = _came.get(key, 0) + count


## Averages what came in the last `delta` seconds in, over about `over` seconds.
func tick(delta: float, over: float) -> void:
	var share: float = 1.0 - exp(-delta / over)
	for key: int in _came:
		_coming.get_or_add(key, 0.0)
	for key: int in _coming:
		_coming[key] = lerpf(_coming[key], _came.get(key, 0) / delta, share)
	_came.clear()


## Things a second that came to `belt` lately.
func coming(belt: Belt) -> float:
	return _coming.get(_key(belt), 0.0)


func _key(belt: Belt) -> int:
	return HOME if belt.home else belt.level
