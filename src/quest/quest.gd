class_name Quest
extends RefCounted
## What is still missing, and how long since the last find.

var wanted: Array[ThingKind] = []
var hint_seconds: float = 60.0

var _found: Array[StringName] = []
var _since_find: float = 0.0


func _init(new_wanted: Array[ThingKind], new_hint_seconds: float) -> void:
	wanted = new_wanted
	hint_seconds = new_hint_seconds


func is_missing(id: StringName) -> bool:
	if id in _found:
		return false
	return wanted.any(func(kind: ThingKind) -> bool: return kind.id == id)


func find(id: StringName) -> void:
	if is_missing(id):
		_found.append(id)
		_since_find = 0.0


func is_found(id: StringName) -> bool:
	return id in _found


func is_complete() -> bool:
	return _found.size() == wanted.size()


func tick(delta: float) -> void:
	_since_find += delta


func needs_hint() -> bool:
	return not is_complete() and _since_find >= hint_seconds
