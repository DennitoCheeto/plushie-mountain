class_name Growth
extends RefCounted
## Machines keep up by themselves (spec 08b §4, choice 1A): a belt, lift stop or pipe that runs full
## grows. The builders add a lane to the belts (and, once every belt has as many lanes as fit, one
## more belt home), a bigger platform to the lifts, a stronger pump to the junk pipe. Each step takes
## them `PitRules.grow_seconds`; what grew stays. Who decides that a machine is full asks for a step
## (`want`): in the game `Belts` (what waits at it), in the balance model `Balance` (it carries less
## than comes to it). `Belts` and `Lifts` count the steps into what they carry. Pure logic.

## A step of one kind stands.
signal grown(kind: StringName)

## One more lane on every belt.
const LANE: StringName = &"lane"
## One more belt home (once every belt has `most_lanes`).
const BELT: StringName = &"belt"
## A bigger platform on every lift.
const PLATFORM: StringName = &"platform"
## A stronger pump in the junk pipe.
const PUMP: StringName = &"pump"
const KINDS: Array[StringName] = [LANE, BELT, PLATFORM, PUMP]

var rules: PitRules
## The steps that stand, by kind.
var steps: Dictionary[StringName, int] = {LANE: 0, BELT: 0, PLATFORM: 0, PUMP: 0}
## The steps the builders work on, by kind: how much of it stands (0..1).
var jobs: Dictionary[StringName, float] = {}
## How long what waited still rushes through, in seconds (`rush`). Not saved.
var rush_left: float = 0.0


func _init(new_rules: PitRules) -> void:
	rules = new_rules


## How many steps of `kind` stand.
func of(kind: StringName) -> int:
	return steps.get(kind, 0)


## What `PLATFORM` or `PUMP` steps multiply their machine's load or rate by.
func factor(kind: StringName) -> float:
	return pow(rules.grow_factor, of(kind))


## The builders start a step of `kind`, unless they already work on one.
func want(kind: StringName) -> void:
	if kind in KINDS and not jobs.has(kind):
		jobs[kind] = 0.0


## What the belts grow next, with `lanes` lanes each and `home` belts home: a lane while there is room
## for one, then one more belt home; &"" when every spot has a belt with all its lanes.
func belt_step(lanes: int, home: int) -> StringName:
	if lanes < clampi(rules.most_lanes, 1, Belts.MOST_LANES):
		return LANE
	if home > 0 and home < rules.belt_spots:
		return BELT
	return &""


## True while the builders work on a step of `kind` (any kind when none is given).
func is_growing(kind: StringName = &"") -> bool:
	return not jobs.is_empty() if kind == &"" else jobs.has(kind)


## A limit was lifted while `waiting` things waited: they rush through (spec 08b §3), unless they are
## too few to see.
func rush(waiting: int) -> void:
	if waiting >= rules.rush_from:
		rush_left = rules.rush_seconds


func is_rushing() -> bool:
	return rush_left > 0.0


## How many times as fast as usual the belts, lifts and pipe run now. What their signs and the balance
## model say they carry is without it.
func pace() -> float:
	return rules.rush_factor if is_rushing() else 1.0


## The rush goes on for `delta` seconds at most; it ends once nothing waits any more.
func tick_rush(delta: float, waiting: int) -> void:
	rush_left = maxf(0.0, rush_left - delta) if waiting > 0 else 0.0


## The builders work on; `build` is the tree's `build` factor (below 1: they are quicker).
func tick(delta: float, build: float = 1.0) -> void:
	for kind: StringName in jobs.keys():
		jobs[kind] += delta / (rules.grow_seconds * build)
		if jobs[kind] >= 1.0:
			jobs.erase(kind)
			steps[kind] = of(kind) + 1
			grown.emit(kind)


## What grew and what is being grown: [steps of each of `KINDS`, then how far each one's job is
## (-1: none)].
func to_save() -> Array:
	var saved: Array = []
	for kind: StringName in KINDS:
		saved.append(of(kind))
	for kind: StringName in KINDS:
		saved.append(jobs.get(kind, -1.0))
	return saved


## Takes over what `to_save` saved; a save from before spec 08b has nothing: nothing grew yet.
func load_save(saved: Variant) -> void:
	jobs.clear()
	for kind: StringName in KINDS:
		steps[kind] = 0
	var values: Array = saved if saved is Array else []
	if values.size() != 2 * KINDS.size():
		return
	for i: int in KINDS.size():
		steps[KINDS[i]] = maxi(int(values[i]), 0)
		var job: float = float(values[KINDS.size() + i])
		if job >= 0.0:
			jobs[KINDS[i]] = minf(job, 0.99)
