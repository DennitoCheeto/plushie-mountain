class_name SkillTree
extends RefCounted
## The skill tree the player is growing: which node has which level, which nodes are open, what
## the next level costs, and what all bought levels do together.

## A level of this node was bought.
signal bought(id: StringName)

## What the nodes of a branch look like on the map.
enum Seen { BOUGHT, OPEN, SILHOUETTE }

## What each era's base is called.
const ERA_NAMES: Array[String] = ["", "Camp", "Workshop", "Factory", "Machine age"]

var rules: TreeRules

var _levels: Dictionary[StringName, int] = {}
var _nodes: Dictionary[StringName, SkillNode] = {}


func _init(new_rules: TreeRules) -> void:
	rules = new_rules
	for node: SkillNode in rules.nodes:
		_nodes[node.id] = node


func node(id: StringName) -> SkillNode:
	return _nodes.get(id)


func ids() -> Array[StringName]:
	return _nodes.keys()


func level(id: StringName) -> int:
	if node(id) != null and node(id).branch == &"start":
		return 1
	return _levels.get(id, 0)


## The era the base has reached (1: the camp).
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


## What the next level costs, or -1 when every level is bought.
func price(id: StringName) -> int:
	if is_maxed(id):
		return -1
	return node(id).prices[level(id)]


func can_buy(id: StringName, diamonds: int) -> bool:
	return is_open(id) and not is_maxed(id) and diamonds >= price(id)


## Pays for the next level out of `stock`. False (and nothing changes) when that is not possible.
func buy(id: StringName, stock: Stock) -> bool:
	if not can_buy(id, stock.diamonds) or not stock.spend(price(id)):
		return false
	_levels[id] = level(id) + 1
	bought.emit(id)
	return true


## Every bought factor with this effect, multiplied together (1 when none is bought).
func factor(effect: StringName) -> float:
	var total: float = 1.0
	for id: StringName in _levels:
		var each: SkillNode = node(id)
		if each.effect == effect and level(id) > 0:
			total *= each.values[level(id) - 1]
	return total


## Every bought bonus with this effect, added up (0 when none is bought).
func bonus(effect: StringName) -> float:
	var total: float = 0.0
	for id: StringName in _levels:
		var each: SkillNode = node(id)
		if each.effect == effect and level(id) > 0:
			total += each.values[level(id) - 1]
	return total


## All bought levels of nodes with this effect, e.g. how big the helmets are.
func levels_of(effect: StringName) -> int:
	var total: int = 0
	for id: StringName in _levels:
		if node(id).effect == effect:
			total += level(id)
	return total


## Open nodes that are not maxed: what the player could buy next in this era.
func next_ids() -> Array[StringName]:
	var next: Array[StringName] = []
	for id: StringName in ids():
		if is_open(id) and not is_maxed(id):
			next.append(id)
	return next


## Levels by node id.
func to_save() -> Dictionary:
	var saved: Dictionary = {}
	for id: StringName in _levels:
		saved[String(id)] = _levels[id]
	return saved


## Takes over levels saved by `to_save`; unknown nodes are skipped and no level goes past the last.
func load_save(data: Dictionary) -> void:
	_levels.clear()
	for key: Variant in data:
		set_level(StringName(str(key)), int(data[key]))


## Sets a level directly (loading, old saves), within the node's levels.
func set_level(id: StringName, wanted: int) -> void:
	var each: SkillNode = node(id)
	if each == null or each.branch == &"start":
		return
	var clamped: int = clampi(wanted, 0, each.levels())
	if clamped > 0:
		_levels[id] = clamped
	else:
		_levels.erase(id)
