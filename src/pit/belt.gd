class_name Belt
extends RefCounted
## One conveyor belt (spec 06 §5). A home belt runs on the ground from the top of the shaft to the
## press; a belt along a level runs from near the level's work face back to the shaft. Both carry
## to the left: things go on at the right end (`right`), wait in a pile there while the belt is
## full, and come off at the left end (`left`). Pure logic: `Belts` runs it, `Conveyors` draws it.

## A home belt (in `spot` 0 or 1, the second on legs above the first), or a belt along `level`.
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
## What lies on it, leftmost first, and how far each is from the left end.
var things: Array = []
var at: PackedFloat32Array = []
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
## `can_unload` (it is returned), else it waits there and the rest close up behind it, never
## nearer than `gap`. Then the next thing of `from` (the pile at its right end) goes on once there
## is room there.
func advance(step: float, gap: float, can_unload: bool, from: Array) -> Array:
	var off: Array = []
	for i: int in at.size():
		at[i] -= step
	while can_unload and not at.is_empty() and at[0] <= 0.0:
		off.append(things.pop_front())
		at.remove_at(0)
	for i: int in at.size():
		at[i] = maxf(at[i], 0.0 if i == 0 else at[i - 1] + gap)
	if not from.is_empty() and (at.is_empty() or at[at.size() - 1] <= length() - gap):
		things.append(from.pop_front())
		at.append(length())
	return off
