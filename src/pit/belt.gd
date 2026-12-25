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
## What lies on it, side by side.
var lanes: Array[BeltLane] = []
## What waits at its right end for room on the belt, first dropped first (the home belts share
## `Belts.home_pile` instead).
var pile: Array = []
## How fast it runs now, in pixels a second, and on how many lanes it takes things: it follows what
## comes to it (`Belts`, spec 08c §5). `run` is how far its band has moved in all. None of it is saved.
var speed: float = 0.0
var wide: int = 1
var run: float = 0.0
## Seconds since a hauler last worked on its level (a belt along a level nobody uses is taken down).
var unused: float = 0.0


func length() -> float:
	return right - left


## How many things lie on it.
func count() -> int:
	var all: int = 0
	for each: BeltLane in lanes:
		all += each.count()
	return all


## What lies on it, lane by lane, the one nearest the left end first. Slow on a long belt, as `spots`
## and `lanes_used`: for saving and tests.
func things() -> Array:
	var all: Array = []
	for each: BeltLane in lanes:
		all.append_array(each.things())
	return all


## How far each of `things` is from the left end.
func spots() -> PackedFloat32Array:
	var all: PackedFloat32Array = []
	for each: BeltLane in lanes:
		all.append_array(each.spots())
	return all


## The lane each of `things` lies in.
func lanes_used() -> PackedByteArray:
	var all: PackedByteArray = []
	for i: int in lanes.size():
		var one: PackedByteArray = []
		one.resize(lanes[i].count())
		one.fill(i)
		all.append_array(one)
	return all


## How many lanes show: those it takes things on, and any that still carry some.
func lanes_shown() -> int:
	var shown: int = wide
	for i: int in range(shown, lanes.size()):
		if lanes[i].count() > 0:
			shown = i + 1
	return shown


## Lays a thing on it, `at` from the left end, behind the others of its lane.
func put(thing: Variant, at: float, lane: int = 0) -> void:
	_need_lanes(lane + 1)
	lanes[lane].put(thing, at)


## Sets a thing down on it `at` from the left end, in the first of `lane_count` lanes with room there
## (`BeltLane.has_room`). False when none has.
func set_down(thing: Variant, at: float, gap: float, lane_count: int) -> bool:
	if at < 0.0 or at > length():
		return false
	_need_lanes(lane_count)
	for i: int in lane_count:
		if lanes[i].has_room(at, gap):
			lanes[i].set_down(thing, at)
			return true
	return false


## True while things go on and come off it.
func is_running() -> bool:
	return build == Pit.Build.UP


## Moves what lies on it `step` pixels to the left. What reaches the left end comes off when
## `can_unload` (it is returned), else it waits there and the rest of its lane close up behind it,
## never nearer than `gap`. Then the next things of `from` (the pile at its right end) go on, as many
## into each lane as it made room for at the right end: a fast belt is as full after a long
## frame as after short ones.
func advance(step: float, gap: float, can_unload: bool, from: Array, lane_count: int = 1) -> Array:
	_need_lanes(lane_count)
	var off: Array = []
	for each: BeltLane in lanes:
		each.move(step, gap, can_unload, off)
	for i: int in lane_count:
		var lane: BeltLane = lanes[i]
		# Right behind the one before if that just made room, else at the very end.
		var next: float = -INF if lane.count() == 0 else lane.at(lane.count() - 1) + gap
		if next <= length() - step:
			next = length()
		while next <= length() and not from.is_empty():
			lane.put(from.pop_front(), next)
			next += gap
	return off


func _need_lanes(wanted: int) -> void:
	while lanes.size() < wanted:
		lanes.append(BeltLane.new())
