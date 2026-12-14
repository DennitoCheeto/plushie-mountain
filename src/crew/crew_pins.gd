class_name CrewPins
extends RefCounted
## How many raccoons of a kind the player pinned to each level of the quarry (spec 07 §10, choice
## 3A): "4 haulers on Level 3". Pinned raccoons stay on their level; the `Foreman` spreads the rest
## as before. Golems pick their level themselves (`Foreman.spread_golems`), so only these kinds can be
## pinned.

const KINDS: Array[StringName] = [&"smasher", &"hauler", &"big_gremlin"]

## Per kind, the count pinned on level 0, 1, 2, ... (missing levels: none).
var _counts: Dictionary[StringName, PackedInt32Array] = {}


## How many of `kind` are pinned on `level`.
func at(kind: StringName, level: int) -> int:
	var counts: PackedInt32Array = _counts.get(kind, PackedInt32Array())
	return counts[level] if level >= 0 and level < counts.size() else 0


## How many of `kind` are pinned on any level.
func total(kind: StringName) -> int:
	var sum: int = 0
	for count: int in _counts.get(kind, PackedInt32Array()):
		sum += count
	return sum


## The pins of `kind` on the first `levels` levels (0 where none).
func of(kind: StringName, levels: int) -> PackedInt32Array:
	var counts: PackedInt32Array = []
	for level: int in levels:
		counts.append(at(kind, level))
	return counts


## True when one more of `kind` (of which there are `have`) can be pinned.
func can_add(kind: StringName, have: int) -> bool:
	return total(kind) < have


## Pins one more (`by` 1) or one less (`by` -1) of `kind` on `level`. Never below none, and never
## more of a kind than the `have` there are. False when nothing changed.
func change(kind: StringName, level: int, by: int, have: int) -> bool:
	if not kind in KINDS or level < 0 or by == 0:
		return false
	var now: int = at(kind, level)
	if now + by < 0 or (by > 0 and total(kind) + by > have):
		return false
	var counts: PackedInt32Array = _counts.get(kind, PackedInt32Array())
	if counts.size() <= level:
		counts.resize(level + 1)
	counts[level] = now + by
	_counts[kind] = counts
	return true


## There are only `have` of `kind` now (one was sent away): pins come off the deepest levels until
## they fit.
func fit(kind: StringName, have: int) -> void:
	var counts: PackedInt32Array = _counts.get(kind, PackedInt32Array())
	var over: int = total(kind) - maxi(have, 0)
	for level: int in range(counts.size() - 1, -1, -1):
		if over <= 0:
			break
		var off: int = mini(over, counts[level])
		counts[level] -= off
		over -= off
	_counts[kind] = counts


func to_save() -> Dictionary:
	var saved: Dictionary = {}
	for kind: StringName in _counts:
		if total(kind) > 0:
			saved[String(kind)] = _counts[kind]
	return saved


## A save without pins (before spec 07 §10) pins nothing.
func load_save(data: Dictionary) -> void:
	_counts.clear()
	for kind: StringName in KINDS:
		var counts: PackedInt32Array = PackedInt32Array(data.get(String(kind), PackedInt32Array()))
		for level: int in counts.size():
			counts[level] = maxi(counts[level], 0)
		_counts[kind] = counts
