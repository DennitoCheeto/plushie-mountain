class_name SoundGate
extends RefCounted
## Keeps many bumps from turning into noise: a pause per sound, and a cap on all of them together.

## Seconds before the same sound may play again.
const SAME_GAP: float = 0.09
## At most this many sounds within one window.
const PER_WINDOW: int = 4
const WINDOW: float = 0.25

var _last: Dictionary[StringName, float] = {}
var _recent: Array[float] = []


## True when `sound` may play at time `now` (seconds); remembers that it did.
func allow(sound: StringName, now: float) -> bool:
	if now - _last.get(sound, -INF) < SAME_GAP:
		return false
	while not _recent.is_empty() and now - _recent[0] >= WINDOW:
		_recent.remove_at(0)
	if _recent.size() >= PER_WINDOW:
		return false
	_last[sound] = now
	_recent.append(now)
	return true
