class_name FindInfo
extends Resource
## One kind of find (data/finds.tres): a perfectly ordinary lost thing that becomes a statue with a
## lasting bonus. Some come in pairs: the second one makes the statue bigger and its bonus too.

## Its drawing is `FindBook.kind(id)`.
@export var id: StringName
## How the player hears of it: "A single shoe".
@export var title: String
## One of `SkillNode.FACTORS` or `SkillNode.BONUSES`, like a skill tree node.
@export var effect: StringName = &"none"
## What its statue does with one found, and with both of a pair (the whole number, not the step).
@export var values: Array[float] = []
## One line per value, for the player: what the statue does now.
@export var hints: Array[String] = []


## How many of it there are to find: 2 for a pair.
func count() -> int:
	return values.size()


func is_factor() -> bool:
	return effect in SkillNode.FACTORS
