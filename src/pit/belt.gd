class_name Belt
extends RefCounted
## One conveyor belt (spec 06 §5). A home belt runs on the ground from the top of the shaft to the
## press; a belt along a level runs from near the level's work face back to the shaft. Both carry
## to the left: things go on at the right end (`right`), wait in a pile there while the belt is
## full, and come off at the left end (`left`). A wider belt (spec 07 §6) has two lanes side by
## side: each lane keeps its things `gap` apart, so it carries twice as much. Pure logic: `Belts`
## runs it, `Conveyors` draws it.

## A home belt (in `spot` 0, 1 or 2, each on longer legs above the one before), or a belt along
## `level`.
var home: bool = false
var spot: int = 0
var level: int = 0
## A home belt runs once it is laid all the way; a belt along a level once it is `belt_min_length`
## long, and the builders lengthen it while it runs.
var build: Pit.Build = Pit.Build.PUTTING_UP
## True while the builders lengthen a running belt along a level, to follow the face.
var extending: bool = false
## The world x of its ends.
var left: float = 0.0
var right: float = 0.0
## What lies on it, first put on first, how far each is from the left end and in which lane.
var things: Array = []
var at: PackedFloat32Array = []
var lane: PackedByteArray = []
## What waits at its right end for room on the belt, first dropped first (the home belts share
## `Belts.home_pile` instead).
var pile: Array = []
## Seconds since a hauler last worked on its level (a belt along a level nobody uses is taken down).
var unused: float = 0.0


func length() -> float:
	return right - left


## True while things go on and come off it.
func is_running() -> bool:
	return build == Pit.Build.UP


## Moves what lies on it `step` pixels to the left. What reaches the left end comes off when
## `can_unload` (it is returned), else it waits there and the rest of its lane close up behind it,
## never nearer than `gap`. Then the next things of `from` (the pile at its right end) go on, as many
## into each of the `lanes` as it made room for at the right end: a fast belt is as full after a long
## frame as after short ones.
func advance(step: float, gap: float, can_unload: bool, from: Array, lanes: int = 1) -> Array:
	var off: Array = []
	for i: int in at.size():
		at[i] -= step
	if can_unload:
		var i: int = 0
		while i < at.size():
			if at[i] <= 0.0:
				off.append(things.pop_at(i))
				at.remove_at(i)
				lane.remove_at(i)
			else:
				i += 1
	# The last thing of each lane so far, as it closes up.
	var last: PackedFloat32Array = []
	last.resize(maxi(lanes, 1))
	last.fill(-INF)
	for i: int in at.size():
		var each: int = mini(lane[i], last.size() - 1)
		at[i] = maxf(at[i], 0.0 if last[each] == -INF else last[each] + gap)
		last[each] = at[i]
	for each: int in last.size():
		# Right behind the one before if that just made room, else at the very end.
		var next: float = last[each] + gap
		if next <= length() - step:
			next = length()
		while next <= length() and not from.is_empty():
			things.append(from.pop_front())
			at.append(next)
			lane.append(each)
			next += gap
	return off
