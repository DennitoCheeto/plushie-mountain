class_name FindRules
extends Resource
## Balance numbers of the finds (data/finds.tres): every kind, the order they turn up in and how
## often.

@export var kinds: Array[FindInfo] = []
## The finds in the order they turn up; the second of a pair is its id once more.
@export var order: Array[StringName] = []
## Seconds until the first find sparkles, and between one leaving the mountain and the next one
## (the skill tree's "find_time" factor shortens both).
@export var first_seconds: float = 240.0
@export var every_seconds: float = 210.0
## A find turns up on top of a column this many columns behind the foot of the mountain, so that
## it is out of the smashers' reach for a while and easy to spot.
@export var columns_from: int = 4
@export var columns_to: int = 11


## The kind with this id, or null.
func info(id: StringName) -> FindInfo:
	for each: FindInfo in kinds:
		if each.id == id:
			return each
	return null
