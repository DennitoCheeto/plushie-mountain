class_name SkillTree
extends RefCounted
## The skill tree the player is growing: which node has which level, which nodes are open, what
## the next level costs, and what all bought levels do together. A building
## (`SkillNode.build_seconds`) is put up by the builders first and only works once it stands.

## A level of this node was bought.
signal bought(id: StringName)
## A level of this building was finished and works now.
signal finished(id: StringName)

## A node opened just now: it can be bought from here on, and is marked as new until looked at.
signal opened(id: StringName)

## What the nodes of a branch look like on the map.
enum Seen { BOUGHT, OPEN, SILHOUETTE }


## A level of a building that is still being put up.
class Job:
	var id: StringName
	## Seconds of work left, at the builders' bare speed.
	var left: float


var rules: TreeRules
## The nodes that opened and that the player has not looked at yet (spec 08 §6, "NEW").
var fresh: Dictionary[StringName, bool] = {}
## Counts every change of a level, so that a drawing knows when it is out of date.
var revision: int = 0

var _levels: Dictionary[StringName, int] = {}
var _nodes: Dictionary[StringName, SkillNode] = {}
## Oldest first.
var _jobs: Array[Job] = []
## What `factor`, `bonus` and `levels_of` last worked out, by effect. Every gremlin asks every frame,
## and working it out walks the whole tree; cleared whenever a level is bought, built or loaded.
var _factors: Dictionary[StringName, float] = {}
var _bonuses: Dictionary[StringName, float] = {}
var _effect_levels: Dictionary[StringName, int] = {}


func _init(new_rules: TreeRules) -> void:
	rules = new_rules
	for node: SkillNode in rules.nodes:
		_nodes[node.id] = node


func node(id: StringName) -> SkillNode:
	return _nodes.get(id)


func ids() -> Array[StringName]:
	return _nodes.keys()


## Levels bought, including those still being built.
func level(id: StringName) -> int:
	if node(id) != null and node(id).branch == SkillNode.START:
		return 1
	return _levels.get(id, 0)


## Levels that work: bought and, for a building, standing.
func built(id: StringName) -> int:
	return level(id) - unbuilt(id)


## Levels of this building still being put up.
func unbuilt(id: StringName) -> int:
	var count: int = 0
	for job: Job in _jobs:
		count += int(job.id == id)
	return count


## Every level that works, of every node.
func built_levels() -> int:
	var total: int = 0
	for id: StringName in _levels:
		total += built(id)
	return total


## The era the base has reached (1: the camp). A new era starts when its building stands.
func era() -> int:
	return 1 + roundi(bonus(&"era"))


func is_bought(id: StringName) -> bool:
	return level(id) > 0


## True when it can be bought now or later in this era: its era is built and a node it needs is
## bought.
func is_open(id: StringName) -> bool:
	var each: SkillNode = node(id)
	if each == null or each.era > era():
		return false
	if each.needs.is_empty():
		return true
	for need: StringName in each.needs:
		if is_bought(need):
			return true
	return false


## How the node is shown: bought, open (name and price), or a dim silhouette further out.
func seen(id: StringName) -> Seen:
	if is_bought(id):
		return Seen.BOUGHT
	return Seen.OPEN if is_open(id) else Seen.SILHOUETTE


func is_maxed(id: StringName) -> bool:
	return node(id) == null or level(id) >= node(id).levels()


## What the next level costs, or -1 when every level is bought. A node from an earlier era costs
## more in a later one (`TreeRules.era_price_factors`).
func price(id: StringName) -> int:
	if is_maxed(id):
		return -1
	var each: SkillNode = node(id)
	return roundi(each.prices[level(id)] * rules.era_growth(each.era, era()))


func can_buy(id: StringName, diamonds: int) -> bool:
	return is_open(id) and not is_maxed(id) and diamonds >= price(id)


## Pays for the next level out of `stock`. False (and nothing changes) when that is not possible.
## A building's level is put up first (`tick`).
func buy(id: StringName, stock: Stock) -> bool:
	if not can_buy(id, stock.diamonds) or not stock.spend(price(id)):
		return false
	var open: Dictionary[StringName, bool] = _open_ids()
	_levels[id] = level(id) + 1
	_forget()
	look_at(id)
	if node(id).is_building():
		var job: Job = Job.new()
		job.id = id
		job.left = node(id).build_seconds
		_jobs.append(job)
	bought.emit(id)
	_announce(open)
	return true


## The player looked at this node: it is no longer marked as new.
func look_at(id: StringName) -> void:
	fresh.erase(id)


func _open_ids() -> Dictionary[StringName, bool]:
	var open: Dictionary[StringName, bool] = {}
	for id: StringName in ids():
		if is_open(id):
			open[id] = true
	return open


## Marks every node as new that is open now and was not in `before`.
func _announce(before: Dictionary[StringName, bool]) -> void:
	for id: StringName in _open_ids():
		if not before.has(id):
			fresh[id] = true
			opened.emit(id)


## The builders work for `delta` seconds; every building goes up at the same time.
func tick(delta: float) -> void:
	if _jobs.is_empty():
		return
	var work: float = delta / factor(&"build")
	var done: Array[StringName] = []
	for job: Job in _jobs:
		job.left -= work
		if job.left <= 0.0:
			done.append(job.id)
	if done.is_empty():
		return
	var open: Dictionary[StringName, bool] = _open_ids()
	_jobs = _jobs.filter(func(job: Job) -> bool: return job.left > 0.0)
	_forget()
	for id: StringName in done:
		finished.emit(id)
	_announce(open)


## True while anything is being built.
func is_building() -> bool:
	return not _jobs.is_empty()


## How far each level of this building that is being put up has come (0..1), oldest first.
func progress(id: StringName) -> Array[float]:
	var shares: Array[float] = []
	for job: Job in _jobs:
		if job.id == id:
			shares.append(clampf(1.0 - job.left / node(id).build_seconds, 0.0, 1.0))
	return shares


## Seconds until the oldest level of this building that is being put up stands; 0 for none.
func seconds_left(id: StringName) -> float:
	for job: Job in _jobs:
		if job.id == id:
			return job.left * factor(&"build")
	return 0.0


## Every built factor with this effect, multiplied together (1 when none is built).
func factor(effect: StringName) -> float:
	if _factors.has(effect):
		return _factors[effect]
	var total: float = 1.0
	for id: StringName in _levels:
		var each: SkillNode = node(id)
		if each.effect == effect and built(id) > 0:
			total *= each.values[built(id) - 1]
	_factors[effect] = total
	return total


## Every built bonus with this effect, added up (0 when none is built).
func bonus(effect: StringName) -> float:
	if _bonuses.has(effect):
		return _bonuses[effect]
	var total: float = 0.0
	for id: StringName in _levels:
		var each: SkillNode = node(id)
		if each.effect == effect and built(id) > 0:
			total += each.values[built(id) - 1]
	_bonuses[effect] = total
	return total


## What `bonus` will grow by once every building being put up stands.
func bonus_coming(effect: StringName) -> float:
	var total: float = 0.0
	for id: StringName in _levels:
		var each: SkillNode = node(id)
		if each.effect == effect and unbuilt(id) > 0:
			var now: float = 0.0 if built(id) == 0 else each.values[built(id) - 1]
			total += each.values[level(id) - 1] - now
	return total


## All built levels of nodes with this effect, e.g. how big the helmets are.
func levels_of(effect: StringName) -> int:
	if _effect_levels.has(effect):
		return _effect_levels[effect]
	var total: int = 0
	for id: StringName in _levels:
		if node(id).effect == effect:
			total += built(id)
	_effect_levels[effect] = total
	return total


## Open nodes that are not maxed: what the player could buy next in this era.
func next_ids() -> Array[StringName]:
	var next: Array[StringName] = []
	for id: StringName in ids():
		if is_open(id) and not is_maxed(id):
			next.append(id)
	return next


## The nodes buying `id` opens (spec 06 §8, a big step's hover list): those that need it, and for an
## era's building every node of the era it starts. In the tree's order.
func opened_by(id: StringName) -> Array[StringName]:
	var each: SkillNode = node(id)
	var opened: Array[StringName] = []
	if each == null:
		return opened
	for other: StringName in ids():
		var them: SkillNode = node(other)
		var next_era: bool = each.effect == &"era" and them.era == each.era + 1
		if other != id and (id in them.needs or next_era):
			opened.append(other)
	return opened


## Levels by node id (buildings still being put up included; see `jobs_to_save`).
func to_save() -> Dictionary:
	var saved: Dictionary = {}
	for id: StringName in _levels:
		saved[String(id)] = _levels[id]
	return saved


## Takes over levels saved by `to_save`; unknown nodes are skipped and no level goes past the last.
## Everything stands until `load_jobs` says otherwise.
func load_save(data: Dictionary) -> void:
	_levels.clear()
	_jobs.clear()
	fresh.clear()
	_forget()
	for key: Variant in data:
		set_level(StringName(str(key)), int(data[key]))


## The buildings still being put up: [id, seconds of work left] each, oldest first.
func jobs_to_save() -> Array:
	var saved: Array = []
	for job: Job in _jobs:
		saved.append([String(job.id), job.left])
	return saved


## Takes over what `jobs_to_save` saved, after `load_save`. Jobs of unknown nodes, of non-buildings
## or beyond the bought levels are skipped.
func load_jobs(data: Array) -> void:
	_jobs.clear()
	for entry: Variant in data:
		var pair: Array = entry if entry is Array else []
		if pair.size() != 2:
			continue
		var id: StringName = StringName(str(pair[0]))
		var each: SkillNode = node(id)
		if each == null or not each.is_building() or unbuilt(id) >= level(id):
			continue
		var job: Job = Job.new()
		job.id = id
		job.left = clampf(float(pair[1]), 0.001, each.build_seconds)
		_jobs.append(job)
	_forget()


## Takes over the saved names of `fresh`, after the levels and jobs. A save from before the marks has
## none: nothing is new then.
func load_fresh(data: PackedStringArray) -> void:
	fresh.clear()
	for id: String in data:
		if is_open(id) and not is_bought(id):
			fresh[StringName(id)] = true


## Sets a level directly (loading, old saves), within the node's levels.
func set_level(id: StringName, wanted: int) -> void:
	var each: SkillNode = node(id)
	if each == null or each.branch == SkillNode.START:
		return
	var clamped: int = clampi(wanted, 0, each.levels())
	if clamped > 0:
		_levels[id] = clamped
	else:
		_levels.erase(id)
	_forget()


func _forget() -> void:
	revision += 1
	_factors.clear()
	_bonuses.clear()
	_effect_levels.clear()
