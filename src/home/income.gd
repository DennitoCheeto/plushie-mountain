class_name Income
extends RefCounted
## How many diamonds came in lately, so that a price the player cannot pay yet can say how long
## until they can ("in 40 s").

## Diamonds of the last this many seconds count.
const WINDOW: int = 60
## The line of the last minutes (`line`): a point is the mean of this many seconds, and it keeps this
## many points: ten minutes.
const POINT_SECONDS: int = 10
const POINTS: int = 60

## Diamonds that came in during each second of the window, the newest last.
var _seconds: Array[int] = [0]
var _part: float = 0.0
var _elapsed: float = 0.0
## Diamonds per second during each stretch of `POINT_SECONDS` that is over, the newest last.
var _points: PackedFloat32Array = []
## Diamonds and whole seconds of the stretch that runs now.
var _stretch: int = 0
var _stretch_seconds: int = 0


## Time passes.
func tick(delta: float) -> void:
	_elapsed += delta
	_part += delta
	while _part >= 1.0:
		_part -= 1.0
		_note_second()
		_seconds.append(0)
		if _seconds.size() > WINDOW:
			_seconds.pop_front()


## Diamonds came in.
func add(diamonds: int) -> void:
	_seconds[-1] += maxi(diamonds, 0)
	_stretch += maxi(diamonds, 0)


## One more second is over: after `POINT_SECONDS` of them the line gets its next point.
func _note_second() -> void:
	_stretch_seconds += 1
	if _stretch_seconds < POINT_SECONDS:
		return
	_points.append(_stretch / float(POINT_SECONDS))
	if _points.size() > POINTS:
		_points.remove_at(0)
	_stretch = 0
	_stretch_seconds = 0


## Diamonds per second over the last minutes, a point per `POINT_SECONDS`, the newest last.
func line() -> PackedFloat32Array:
	return _points


## Diamonds per second lately (0 before the first ones).
func rate() -> float:
	var total: int = 0
	for each: int in _seconds:
		total += each
	var span: float = minf(_elapsed, float(WINDOW))
	return 0.0 if total == 0 or span <= 0.0 else total / maxf(span, 1.0)


## Diamonds per second, short, next to the money: "+4/s", "+0.5/s" (a tenth when below 10),
## "+1.2K/s".
static func rate_words(per_second: float) -> String:
	var tenths: int = floori(per_second * 10.0 + 0.0001)
	if tenths < 100 and tenths % 10 != 0:
		return "+%d.%d/s" % [floori(tenths / 10.0), tenths % 10]
	return "+%s/s" % Short.number(floori(per_second + 0.0001))


## Seconds until `missing` more diamonds have come in at the recent rate; -1 when nothing comes in.
func seconds_until(missing: int) -> float:
	if missing <= 0:
		return 0.0
	var per_second: float = rate()
	return -1.0 if per_second <= 0.0 else missing / per_second


## How long until `missing` more diamonds are there: "in 40 s", "in 3 min", or a hint while no
## diamonds come in.
func wait_text(missing: int) -> String:
	return Income.wait_words(seconds_until(missing))


## "in 40 s", "in 3 min" (`seconds` -1: no diamonds come in).
static func wait_words(seconds: float) -> String:
	if seconds < 0.0:
		return "once haulers bring things home"
	# Only what can be paid this moment is "now": diamonds come in lumps, so a price a fraction of
	# a second away can still take a while (spec 08b §7, the golem's grey Buy button).
	if seconds == 0.0:
		return "now"
	if seconds < 90.0:
		return "in %d s" % ceili(seconds)
	if seconds < 90.0 * 60.0:
		return "in %d min" % roundi(seconds / 60.0)
	return "in %d h" % roundi(seconds / 3600.0)
