class_name Machines
extends RefCounted
## The machines of the pit (spec 08 §5): which levels the shaft, the lift, the belts and the junk pipe
## have, what the next level costs, and what all levels do together. Each machine's levels are bought
## one by one, in the order of the data. A level the builders work on (`MachineStep.build_seconds`,
## the shaft) only works once they are done. The vehicles in the same menu are `Upgrades.Item`s.

## A level of this machine was bought.
signal leveled(id: StringName)
## The builders finished a level of this machine.
signal finished(id: StringName)

## The skill tree nodes that became machine levels (#148), for saves made before: the step each level
## of a node turned into.
const OLD_NODES: Dictionary[StringName, Array] = {
	&"level_1": [&"depth_1"],
	&"level_2": [&"depth_2"],
	&"level_3": [&"depth_3"],
	&"level_4": [&"depth_4"],
	&"level_5": [&"depth_5"],
	&"level_6": [&"depth_6"],
	&"ladders": [&"ladders_1", &"ladders_2"],
	&"quick_climb": [&"climb_1", &"climb_2"],
	&"lift": [&"lift_1", &"lift_2"],
	&"fast_lift": [&"winch_1", &"winch_2", &"winch_3"],
	&"big_platform": [&"platform_1", &"platform_2", &"platform_3"],
	&"crank_belt": [&"crank"],
	&"belt": [&"motor", &"belt_2", &"belt_3"],
	&"fast_belt": [&"rollers_1", &"rollers_2", &"rollers_3"],
	&"wide_belts": [&"wide"],
	&"level_belts": [&"along"],
	&"long_belts": [&"longer_1", &"longer_2"],
	&"junk_pipe": [&"pipe_1", &"pipe_2", &"pipe_3"],
}


## A level the builders still work on.
class Job:
	var step: StringName
	## Seconds of work left, at the builders' bare speed.
	var left: float


var rules: MachineRules
## Its era opens levels, its builders' speed and era prices count here too.
var tree: SkillTree

var _machines: Dictionary[StringName, Machine] = {}
var _steps: Dictionary[StringName, MachineStep] = {}
## The machine each step belongs to.
var _machine_of: Dictionary[StringName, StringName] = {}
## The steps bought, by their id. Normally the first ones of each machine; an old save can have gaps,
## which are then what is bought next.
var _owned: Dictionary[StringName, bool] = {}
## Oldest first.
var _jobs: Array[Job] = []
## What `factor` and `bonus` last worked out (every raccoon asks every frame); cleared whenever a
## level is bought, finished or loaded.
var _factors: Dictionary[StringName, float] = {}
var _bonuses: Dictionary[StringName, float] = {}


func _init(new_rules: MachineRules, new_tree: SkillTree) -> void:
	rules = new_rules
	tree = new_tree
	for each: Machine in rules.machines:
		if each.is_vehicle():
			continue
		_machines[each.id] = each
		for step: MachineStep in each.steps:
			_steps[step.id] = step
			_machine_of[step.id] = each.id


## The machine with levels of this name; null when there is none (a vehicle has no levels here).
func machine(id: StringName) -> Machine:
	return _machines.get(id)


func ids() -> Array[StringName]:
	return _machines.keys()


func step_named(step_id: StringName) -> MachineStep:
	return _steps.get(step_id)


## The machine this step is a level of; &"" when there is no such step.
func machine_of(step_id: StringName) -> StringName:
	return _machine_of.get(step_id, &"")


func owns(step_id: StringName) -> bool:
	return _owned.has(step_id)


## True when this step is bought and the builders are done with it.
func stands(step_id: StringName) -> bool:
	return owns(step_id) and not _is_job(step_id)


## How many levels it has, the ones still being built included.
func level(id: StringName) -> int:
	var count: int = 0
	for each: MachineStep in _machines[id].steps:
		count += int(owns(each.id))
	return count


## How many of its levels the builders still work on.
func unbuilt(id: StringName) -> int:
	return _jobs.filter(func(job: Job) -> bool: return machine_of(job.step) == id).size()


func is_maxed(id: StringName) -> bool:
	return next_step(id) == null


## The next level to buy: the first one that is not bought; null when every level is.
func next_step(id: StringName) -> MachineStep:
	for each: MachineStep in _machines[id].steps:
		if not owns(each.id):
			return each
	return null


## Junk pays this many times as much for the levels bought of the machines that make it pay more.
func pays_factor() -> float:
	var count: int = 0
	for each: Machine in _machines.values():
		if each.levels_pay:
			count += level(each.id)
	return pow(1.0 + rules.level_pays, count)


## The machines (and how many levels of each) it still needs before its first level; empty once it has
## one.
func missing(id: StringName) -> Dictionary[StringName, int]:
	var still: Dictionary[StringName, int] = {}
	if level(id) > 0:
		return still
	var needs: Dictionary[StringName, int] = _machines[id].needs
	for other: StringName in needs:
		if level(other) < needs[other]:
			still[other] = needs[other]
	return still


## True when its next level can be bought now or later in this era.
func is_open(id: StringName) -> bool:
	var next: MachineStep = next_step(id)
	return next != null and next.era <= tree.era() and missing(id).is_empty()


## What the next level costs, or -1 when every level is bought.
func price(id: StringName) -> int:
	var next: MachineStep = next_step(id)
	return -1 if next == null else step_price(next)


## What a level costs in this era: one left over from an earlier era costs more, like a tree node.
func step_price(each: MachineStep) -> int:
	return roundi(each.price * tree.rules.era_growth(each.era, tree.era()))


func can_level(id: StringName, diamonds: int) -> bool:
	return is_open(id) and diamonds >= price(id)


## Pays for the next level out of `stock`. False (and nothing changes) when that is not possible.
func level_up(id: StringName, stock: Stock) -> bool:
	if not can_level(id, stock.diamonds) or not stock.spend(price(id)):
		return false
	var next: MachineStep = next_step(id)
	_owned[next.id] = true
	if next.build_seconds > 0.0:
		_add_job(next.id, next.build_seconds)
	_forget()
	leveled.emit(id)
	return true


## The builders work for `delta` seconds, on every level at the same time.
func tick(delta: float) -> void:
	if _jobs.is_empty():
		return
	var work: float = delta / tree.factor(&"build")
	var done: Array[Job] = []
	for job: Job in _jobs:
		job.left -= work
		if job.left <= 0.0:
			done.append(job)
	for job: Job in done:
		_jobs.erase(job)
	if not done.is_empty():
		_forget()
	for job: Job in done:
		finished.emit(machine_of(job.step))


## True while the builders work on any level.
func is_building() -> bool:
	return not _jobs.is_empty()


## The step the builders work on the longest; &"" for none.
func oldest_job() -> StringName:
	return &"" if _jobs.is_empty() else _jobs[0].step


## How far the oldest level of this machine the builders work on has come (0..1), or -1 for none.
func progress(id: StringName) -> float:
	for job: Job in _jobs:
		if machine_of(job.step) == id:
			return clampf(1.0 - job.left / step_named(job.step).build_seconds, 0.0, 1.0)
	return -1.0


## Seconds until the oldest level of this machine the builders work on stands; 0 for none.
func seconds_left(id: StringName) -> float:
	for job: Job in _jobs:
		if machine_of(job.step) == id:
			return job.left * tree.factor(&"build")
	return 0.0


## Every standing factor with this effect, multiplied over the machines (1 when there is none).
func factor(effect: StringName) -> float:
	if not _factors.has(effect):
		var total: float = 1.0
		for id: StringName in _machines:
			var last: MachineStep = standing_effects(id).get(effect)
			total *= 1.0 if last == null else last.value
		_factors[effect] = total
	return _factors[effect]


## Every standing bonus with this effect, added up over the machines (0 when there is none).
func bonus(effect: StringName) -> float:
	if not _bonuses.has(effect):
		var total: float = 0.0
		for id: StringName in _machines:
			var last: MachineStep = standing_effects(id).get(effect)
			total += 0.0 if last == null else last.value
		_bonuses[effect] = total
	return _bonuses[effect]


## Per effect, the last level of this machine that stands: it says the whole value.
func standing_effects(id: StringName) -> Dictionary[StringName, MachineStep]:
	var last: Dictionary[StringName, MachineStep] = {}
	for each: MachineStep in _machines[id].steps:
		if stands(each.id):
			last[each.effect] = each
	return last


## The machines whose next level can be bought now or later in this era.
func next_ids() -> Array[StringName]:
	return ids().filter(is_open)


## What was bought, by step, and what the builders still work on: [step, seconds of work left] each,
## oldest first.
func to_save() -> Dictionary:
	var bought: PackedStringArray = []
	for each: StringName in _owned:
		bought.append(String(each))
	var building: Array = []
	for job: Job in _jobs:
		building.append([String(job.step), job.left])
	return {"bought": bought, "building": building}


## Takes over what `to_save` saved; unknown steps and broken entries are skipped.
func load_save(data: Dictionary) -> void:
	_owned.clear()
	_jobs.clear()
	for each: Variant in data.get("bought", PackedStringArray()):
		_own(StringName(str(each)))
	for entry: Variant in data.get("building", []):
		_load_job(entry, "")
	_forget()


## Takes over a save from before the Machines menu (#148): the tree nodes that became machine levels
## (`OLD_NODES`), with their levels, and what the builders were working on.
func load_old(nodes: Dictionary, building: Array = []) -> void:
	_owned.clear()
	_jobs.clear()
	for node: StringName in OLD_NODES:
		var became: Array = OLD_NODES[node]
		for i: int in mini(int(nodes.get(String(node), 0)), became.size()):
			_own(became[i])
	# Saves from before #118 have the motor without the hand crank it now comes after.
	if owns(&"motor"):
		_own(&"crank")
	for entry: Variant in building:
		_load_job(entry, "level_")
	_forget()


func _own(step_id: StringName) -> void:
	if _steps.has(step_id):
		_owned[step_id] = true


## Puts the builders back on a step: [its id, seconds left]. With `old` only the old tree's nodes whose
## names begin with it count.
func _load_job(entry: Variant, old: String) -> void:
	var pair: Array = entry if entry is Array else []
	if pair.size() != 2:
		return
	var id: StringName = StringName(str(pair[0]))
	if not old.is_empty():
		if not OLD_NODES.has(id) or not String(id).begins_with(old):
			return
		id = OLD_NODES[id][0]
	if owns(id) and not _is_job(id) and step_named(id).build_seconds > 0.0:
		_add_job(id, clampf(float(pair[1]), 0.001, step_named(id).build_seconds))


func _add_job(step_id: StringName, left: float) -> void:
	var job: Job = Job.new()
	job.step = step_id
	job.left = left
	_jobs.append(job)


func _is_job(step_id: StringName) -> bool:
	return _jobs.any(func(job: Job) -> bool: return job.step == step_id)


func _forget() -> void:
	_factors.clear()
	_bonuses.clear()
