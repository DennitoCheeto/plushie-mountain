class_name CampRules
extends Resource
## Balance numbers of the base (data/camp_rules.tres): what each kind of thing is worth.

## Diamonds the press makes of one thing of this kind (`ThingKind.id`).
@export var worth: Dictionary[StringName, int] = {}
## For a thing whose kind is not in `worth`.
@export var default_worth: int = 1


func worth_of(kind: StringName) -> int:
	return worth.get(kind, default_worth)


## Diamonds the press makes of this load.
func worth_of_load(kinds: Array[StringName]) -> int:
	var total: int = 0
	for kind: StringName in kinds:
		total += worth_of(kind)
	return total
