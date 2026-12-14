class_name Foreman
extends RefCounted
## Decides who works on which level of the quarry (spec 06 §4, choice 5A: the game spreads the
## crew): smashers where the most can be taken, haulers after what lies there and where the
## smashers go; bears where the most can be taken, on the levels a lift reaches (they ride it). A
## few move at a time, each down the shaft or up it. What the player pinned to a level stays there
## (spec 07 §10). Golems go where they find the most to do (`spread_golems`). Also keeps who stood where
## across saving.

## A golem moves only to a level that gives it this many times as much to do.
const GOLEM_STAYS: float = 2.0


## Spreads the smashers, haulers and bears over the open levels of `pit` a little more. What the
## player pinned (`pins`) goes to its level first and stays there; the rest are spread where the
## work is, counting the pinned ones as already there.
static func spread(
	pit: Pit,
	grid: MountainGrid,
	debris: Debris,
	smashers: Array[Smasher],
	haulers: Array[Hauler],
	reach_rows: int,
	bigs: Array[BigGremlin] = [],
	lifts: Lifts = null,
	pins: CrewPins = null,
	golems: Array[Golem] = []
) -> void:
	if pins == null:
		pins = CrewPins.new()
	var levels: int = pit.levels()
	var reached: PackedInt32Array = []
	for level: int in levels:
		reached.append(int(level == 0 or (lifts != null and lifts.reaches(level))))
	var bear_pins: PackedInt32Array = pins.of(&"big_gremlin", levels)
	for level: int in levels:
		bear_pins[level] *= reached[level]
	_spread_bears(pit, grid, bigs, reach_rows, reached, bear_pins)
	spread_golems(pit, golems, pit.rules.spread_moves)
	if smashers.is_empty():
		return
	var slack: float = pit.depths.slack(levels)
	var work: PackedFloat32Array = []
	for level: int in levels:
		work.append(pit.work_at(grid, level, reach_rows))
	var wanted: PackedInt32Array = _spread_with_pins(
		smashers, work, pins.of(&"smasher", levels), pit.rules.spread_moves, slack
	)
	# A bear and a golem count as smashers here: what they knock loose needs haulers too.
	for bear: BigGremlin in bigs:
		wanted[mini(bear.goal, levels - 1)] += 1
	for golem: Golem in golems:
		wanted[mini(golem.goal, levels - 1)] += 1
	var haul: PackedFloat32Array = []
	for level: int in levels:
		haul.append(debris.lying_on(level) + pit.rules.haul_per_smasher * wanted[level])
	_spread_with_pins(haulers, haul, pins.of(&"hauler", levels), pit.rules.spread_moves, slack)


## Pins `pinned` of `workers` to each level (`pin`), then spreads the others by `weights` so that,
## with the pinned ones, each level gets its share. Gives how many work on each level then.
static func _spread_with_pins(
	workers: Array,
	weights: PackedFloat32Array,
	pinned: PackedInt32Array,
	most: int,
	slack: float = 0.0
) -> PackedInt32Array:
	var levels: int = weights.size()
	pin(workers, pinned)
	var free: Array = workers.filter(func(worker: Gremlin) -> bool: return worker.pinned < 0)
	var there: PackedInt32Array = []
	there.resize(levels)
	there.fill(0)
	for worker: Gremlin in workers:
		if worker.pinned >= 0:
			there[worker.pinned] += 1
	# Each level's share of the whole crew, less who is pinned there already.
	var target: PackedInt32Array = Pit.share(weights, workers.size())
	var still: PackedFloat32Array = []
	var any: bool = false
	for level: int in levels:
		still.append(maxf(0.0, target[level] - there[level]))
		any = any or still[level] > 0.0
	var wanted: PackedInt32Array = Pit.share(still if any else weights, free.size())
	send_to_levels(free, wanted, most, slack)
	for level: int in levels:
		wanted[level] += there[level]
	return wanted


## Pins as many `workers` to each level as `pinned` says (sets their `pinned` and `goal`); every
## other worker is free. Who was pinned there stays; then one already going there; then the last
## hired.
static func pin(workers: Array, pinned: PackedInt32Array) -> void:
	var need: PackedInt32Array = pinned.duplicate()
	for worker: Gremlin in workers:
		var level: int = worker.pinned
		if level >= 0 and level < need.size() and need[level] > 0:
			need[level] -= 1
			worker.goal = level
		else:
			worker.pinned = -1
	for level: int in need.size():
		for going_there: bool in [true, false]:
			for i: int in range(workers.size() - 1, -1, -1):
				if need[level] <= 0:
					break
				var worker: Gremlin = workers[i]
				if worker.pinned >= 0 or (going_there and worker.goal != level):
					continue
				worker.pinned = level
				worker.goal = level
				need[level] -= 1


## Sends golems where a golem finds the most to do (`Golem.work_on`, spec 08 §4), each to share that with
## those already there. It is a long walk along a level, so one only leaves for a level that gives it
## `GOLEM_STAYS` times as much. Gives how many moved, at most `most`.
static func spread_golems(pit: Pit, golems: Array[Golem], most: int) -> int:
	if golems.is_empty():
		return 0
	var work: PackedFloat32Array = []
	var there: PackedInt32Array = []
	for level: int in pit.levels():
		work.append(golems[0].work_on(level))
		there.append(0)
	for golem: Golem in golems:
		golem.goal = mini(golem.goal, there.size() - 1)
		there[golem.goal] += 1
	var moved: int = 0
	for i: int in range(golems.size() - 1, -1, -1):
		var golem: Golem = golems[i]
		if moved >= most:
			break
		if not golem.can_move():
			continue
		var best: int = golem.goal
		var best_share: float = work[best] / there[best] * GOLEM_STAYS
		for level: int in there.size():
			var share: float = work[level] / (there[level] + 1)
			if level != golem.goal and share > best_share:
				best = level
				best_share = share
		if best == golem.goal:
			continue
		there[golem.goal] -= 1
		there[best] += 1
		golem.goal = best
		moved += 1
	return moved


## Every smasher or bear that found nothing to hit for `seconds` goes at once to the level with the
## most work for it per worker already there (spec 06 §7: nobody stands idle while there is
## something to do). Pinned ones stay (spec 07 §10). Bears only go to levels a lift reaches (and
## the ground). One with nowhere better to go keeps waiting, and keeps counting: the guide shows a
## hint. Gives how many moved.
static func move_idle(
	pit: Pit,
	grid: MountainGrid,
	workers: Array[Smasher],
	reach_rows: int,
	seconds: float,
	lifts: Lifts = null
) -> int:
	var levels: int = pit.levels()
	var there: PackedInt32Array = []
	there.resize(levels)
	there.fill(0)
	for worker: Smasher in workers:
		there[mini(worker.goal, levels - 1)] += 1
	# What each level holds, worked out once (when someone is idle).
	var work: PackedFloat32Array = []
	var moved: int = 0
	for worker: Smasher in workers:
		if (
			worker.pinned >= 0
			or worker.idle_for < seconds
			or worker.level != worker.goal
			or worker.is_climbing()
		):
			continue
		if work.is_empty():
			for level: int in levels:
				work.append(pit.work_at(grid, level, reach_rows))
		var best: int = -1
		var best_share: float = 0.0
		for level: int in levels:
			if level == worker.level or work[level] <= 0.0:
				continue
			if worker is BigGremlin and level > 0 and (lifts == null or not lifts.reaches(level)):
				continue
			var share: float = work[level] / (there[level] + 1)
			if share > best_share:
				best_share = share
				best = level
		if best < 0:
			continue
		there[mini(worker.goal, levels - 1)] -= 1
		there[best] += 1
		worker.goal = best
		worker.idle_for = 0.0
		moved += 1
	return moved


## Bears go where the most heavy work is, but only to levels a lift stops at (`reached`, and the
## ground); pinned ones stay on their level.
static func _spread_bears(
	pit: Pit,
	grid: MountainGrid,
	bigs: Array[BigGremlin],
	reach_rows: int,
	reached: PackedInt32Array,
	pinned: PackedInt32Array
) -> void:
	if bigs.is_empty():
		return
	var work: PackedFloat32Array = []
	for level: int in pit.levels():
		work.append(pit.work_at(grid, level, reach_rows) * reached[level])
	_spread_with_pins(bigs, work, pinned, pit.rules.spread_moves)


## Sends up to `most` workers to other levels so that as many work on each as `wanted` says. The
## last hired go first (the first smasher and hauler stay where they are as long as they can). A level
## that lacks no more than `slack` of its share gets nobody.
static func send_to_levels(
	workers: Array, wanted: PackedInt32Array, most: int, slack: float = 0.0
) -> void:
	var now: PackedInt32Array = []
	now.resize(wanted.size())
	now.fill(0)
	for worker: Gremlin in workers:
		worker.goal = mini(worker.goal, wanted.size() - 1)
		now[worker.goal] += 1
	for move: Vector2i in Pit.moves(now, wanted, most, slack):
		for i: int in range(workers.size() - 1, -1, -1):
			var worker: Gremlin = workers[i]
			if worker.goal == move.x:
				worker.goal = move.y
				break


## Where each worker stands and where it is going: [level, goal] each, for a save.
static func levels_of(workers: Array) -> PackedInt32Array:
	var levels: PackedInt32Array = []
	for worker: Gremlin in workers:
		levels.append_array([worker.level, worker.goal])
	return levels


## Puts each worker back on the level it stood on, sent where it was going (`levels_of`), on no
## level deeper than `deepest`. A raccoon that was climbing starts its climb again from the level
## it left.
static func put_on_levels(workers: Array, levels: PackedInt32Array, deepest: int) -> void:
	for i: int in mini(workers.size(), floori(levels.size() / 2.0)):
		var worker: Gremlin = workers[i]
		worker.put_on(clampi(levels[2 * i], 0, deepest))
		worker.goal = clampi(levels[2 * i + 1], 0, deepest)
