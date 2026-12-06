class_name Foreman
extends RefCounted
## Decides who works on which level of the quarry (spec 06 §4, choice 5A: the game spreads the
## crew): smashers where the most can be taken, haulers after what lies there and where the
## smashers go; bears where the most can be taken, on the levels a lift reaches (they ride it). A
## few move at a time, each down the shaft or up it. Also keeps who stood where across saving.


## Spreads the smashers, haulers and bears over the open levels of `pit` a little more.
static func spread(
	pit: Pit,
	grid: MountainGrid,
	debris: Debris,
	smashers: Array[Smasher],
	haulers: Array[Hauler],
	reach_rows: int,
	bigs: Array[BigGremlin] = [],
	lifts: Lifts = null
) -> void:
	_spread_bears(pit, grid, bigs, reach_rows, lifts)
	if smashers.is_empty():
		return
	var levels: int = pit.levels()
	var strong: bool = smashers[0].is_strong()
	var work: PackedFloat32Array = []
	for level: int in levels:
		work.append(pit.work_at(grid, level, reach_rows, strong))
	var wanted: PackedInt32Array = Pit.share(work, smashers.size())
	send_to_levels(smashers, wanted, pit.rules.spread_moves)
	# A bear counts as a smasher here: what it knocks loose needs haulers too.
	for bear: BigGremlin in bigs:
		wanted[mini(bear.goal, levels - 1)] += 1
	var haul: PackedFloat32Array = []
	for level: int in levels:
		haul.append(debris.lying_on(level) + pit.rules.haul_per_smasher * wanted[level])
	send_to_levels(haulers, Pit.share(haul, haulers.size()), pit.rules.spread_moves)


## Every smasher or bear that found nothing to hit for `seconds` goes at once to the level with the
## most work for it per worker already there (spec 06 §7: nobody stands idle while there is
## something to do). Bears only go to levels a lift reaches (and the ground). One with nowhere
## better to go keeps waiting, and keeps counting: the guide shows a hint. Gives how many moved.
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
	# What each level holds for weak and for strong hands, worked out once.
	var work: Dictionary[bool, PackedFloat32Array] = {}
	var moved: int = 0
	for worker: Smasher in workers:
		if worker.idle_for < seconds or worker.level != worker.goal or worker.is_climbing():
			continue
		var strong: bool = worker.is_strong()
		if not work.has(strong):
			var each: PackedFloat32Array = []
			for level: int in levels:
				each.append(pit.work_at(grid, level, reach_rows, strong))
			work[strong] = each
		var best: int = -1
		var best_share: float = 0.0
		for level: int in levels:
			if level == worker.level or work[strong][level] <= 0.0:
				continue
			if worker is BigGremlin and level > 0 and (lifts == null or not lifts.reaches(level)):
				continue
			var share: float = work[strong][level] / (there[level] + 1)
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


## Bears go where the most heavy work is, but only to levels a lift stops at (and the ground).
static func _spread_bears(
	pit: Pit, grid: MountainGrid, bigs: Array[BigGremlin], reach_rows: int, lifts: Lifts
) -> void:
	if bigs.is_empty():
		return
	var work: PackedFloat32Array = []
	for level: int in pit.levels():
		var reached: bool = level == 0 or (lifts != null and lifts.reaches(level))
		work.append(pit.work_at(grid, level, reach_rows, true) if reached else 0.0)
	send_to_levels(bigs, Pit.share(work, bigs.size()), pit.rules.spread_moves)


## Sends up to `most` workers to other levels so that as many work on each as `wanted` says. The
## last hired go first (the first smasher and hauler stay where they are as long as they can).
static func send_to_levels(workers: Array, wanted: PackedInt32Array, most: int) -> void:
	var now: PackedInt32Array = []
	now.resize(wanted.size())
	now.fill(0)
	for worker: Gremlin in workers:
		worker.goal = mini(worker.goal, wanted.size() - 1)
		now[worker.goal] += 1
	for move: Vector2i in Pit.moves(now, wanted, most):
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
