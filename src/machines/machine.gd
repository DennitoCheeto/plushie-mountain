class_name Machine
extends Resource
## One card of the Machines menu (data/machines.tres, spec 08 §5). Either a machine with levels
## (`steps`, bought one by one), or a vehicle, whose prices and levels are in data/shop_rules.tres.

@export var id: StringName
@export var title: String
## One line on what it is for.
@export var line: String = ""
## A name `Picture` knows.
@export var picture: StringName
## The machines it needs before its first level, and how many levels of each.
@export var needs: Dictionary[StringName, int] = {}
## Its levels, in the order they are bought.
@export var steps: Array[MachineStep] = []
## Each of its levels also makes junk pay more (`MachineRules.level_pays`).
@export var levels_pay: bool = false

@export_group("Vehicle")
## What buying one more buys, and what the next level for all of them buys: names of `Upgrades.Item`.
## Empty for a machine with `steps`; a vehicle without `level_item` only has levels (the carts).
@export var item: String = ""
@export var level_item: String = ""
## "You have 2 `plural`", and what the button says once no more can be bought.
@export var plural: String = ""
@export var full: String = "Every level bought"


func is_vehicle() -> bool:
	return not item.is_empty()
