class_name MachineRules
extends Resource
## The Machines menu (data/machines.tres): every card, in the order shown. A new machine is a new
## entry here.

@export var machines: Array[Machine] = []
## Spec 08b §8 (PO, 2026-12-22): every level of a machine whose `levels_pay` also makes junk pay this
## much more at the press: machines keep up by themselves, so a level alone brings little more home.
@export var level_pays: float = 0.0
