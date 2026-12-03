class_name Statues
extends RefCounted
## Which finds came home and stand as statues, and what they do together: their factors multiply,
## their bonuses add up, just like the skill tree's. No drawing here (that is `Shrine`).

## One more of this kind came home.
signal added(kind: StringName)

var rules: FindRules
## Kinds in the order their first one came home; each stands on its own pedestal in this order.
var order: Array[StringName] = []

## How many of each kind came home (2: both of a pair).
var _levels: Dictionary[StringName, int] = {}


func _init(new_rules: FindRules = null) -> void:
	rules = new_rules if new_rules != null else FindRules.new()


## One more of this kind came home. Returns how many of it are home now, or 0 when it is unknown
## or every one of it is home already.
func add(kind: StringName) -> int:
	var info: FindInfo = rules.info(kind)
	if info == null or level(kind) >= info.count():
		return 0
	if not _levels.has(kind):
		order.append(kind)
	_levels[kind] = level(kind) + 1
	added.emit(kind)
	return _levels[kind]


func level(kind: StringName) -> int:
	return _levels.get(kind, 0)


## Every find that came home (a pair counts twice).
func count() -> int:
	var total: int = 0
	for kind: StringName in _levels:
		total += _levels[kind]
	return total


## The statues' factors of this effect, multiplied (1 when none has it).
func factor(effect: StringName) -> float:
	var total: float = 1.0
	for kind: StringName in _levels:
		var info: FindInfo = rules.info(kind)
		if info.effect == effect and info.is_factor():
			total *= info.values[_levels[kind] - 1]
	return total


## The statues' bonuses of this effect, added up (0 when none has it).
func bonus(effect: StringName) -> float:
	var total: float = 0.0
	for kind: StringName in _levels:
		var info: FindInfo = rules.info(kind)
		if info.effect == effect and not info.is_factor():
			total += info.values[_levels[kind] - 1]
	return total


## What the statue of this kind does now, for the player.
func hint(kind: StringName) -> String:
	var info: FindInfo = rules.info(kind)
	if info == null or level(kind) == 0:
		return ""
	return info.hints[level(kind) - 1]


func to_save() -> Dictionary:
	var levels: PackedInt32Array = []
	var kinds: PackedStringArray = []
	for kind: StringName in order:
		kinds.append(kind)
		levels.append(_levels[kind])
	return {"kinds": kinds, "levels": levels}


## Takes over statues saved by `to_save`; unknown kinds are skipped and no level goes past the last.
func load_save(data: Dictionary) -> void:
	order.clear()
	_levels.clear()
	var kinds: PackedStringArray = data.get("kinds", PackedStringArray())
	var levels: PackedInt32Array = data.get("levels", PackedInt32Array())
	for i: int in mini(kinds.size(), levels.size()):
		for times: int in levels[i]:
			add(StringName(kinds[i]))
