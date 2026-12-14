class_name GearKit
extends RefCounted
## For tests: what was bought, tree nodes and machine levels alike, as {name: how many levels}.
## A machine's levels go by the names of the tree nodes they once were (`Machines.OLD_NODES`):
## "level_2" is Depth 2, "lift" the lift and the second one.

## How long a hauler loads in tests that are about something else (the game: `CrewRules.load_seconds`).
const QUICK_LOAD: float = 14.0


## Exactly this is bought, and everything stands.
static func give(gear: Upgrades, bought: Dictionary) -> void:
	gear.tree.load_save(bought)
	gear.machines.load_old(bought)


## What is bought now, as `give` takes it.
static func bought(gear: Upgrades) -> Dictionary:
	var all: Dictionary = gear.tree.to_save()
	for node: StringName in Machines.OLD_NODES:
		if level(gear, node) > 0:
			all[String(node)] = level(gear, node)
	return all


## How many of the levels this old node became are bought.
static func level(gear: Upgrades, node: StringName) -> int:
	return Machines.OLD_NODES[node].filter(gear.machines.owns).size()


## The next of the levels this old node became is bought as well, whatever else the machine has: for a
## test that looks at one kind of level. The builders still have to dig a depth.
static func add(gear: Upgrades, node: StringName) -> void:
	var step: MachineStep = gear.machines.step_named(Machines.OLD_NODES[node][level(gear, node)])
	var saved: Dictionary = gear.machines.to_save()
	saved["bought"].append(String(step.id))
	if step.build_seconds > 0.0:
		saved["building"].append([String(step.id), step.build_seconds])
	gear.machines.load_save(saved)
	gear.changed.emit()
