class_name MachineStep
extends Resource
## One level of a machine (data/machines.tres): what it is called, what it costs and what it does.

## What a level can do. Factors multiply (several machines with one effect multiply together);
## bonuses add up. A new effect needs words in `MachineText` and someone who reads it.
const FACTORS: Array[StringName] = [&"climb", &"lift_speed", &"belt_speed"]
const BONUSES: Array[StringName] = [
	&"depths",
	&"ladders",
	&"lifts",
	&"lift_load",
	&"crank_belt",
	&"belts",
	&"belt_lanes",
	&"depth_belts",
	&"belt_reach",
	&"pipe",
]

## Its own name, unique among the steps of every machine: saves name what was bought by it, so steps
## can be added in between later.
@export var id: StringName
@export var title: String
## The era whose building opens this level (1: there from the start).
@export var era: int = 1
@export var price: int = 0
## One of `FACTORS` or `BONUSES`.
@export var effect: StringName
## What the machine does in all once it has this level (the whole number, not what the level adds).
@export var value: float = 1.0
## A big step (spec 06 §7): what it opens, in a few words. Empty for an ordinary one. The "Next" line
## picks from the big steps.
@export var opens: String = ""
## The builders work on it for this many seconds, and it only works once they are done. 0: it works
## the moment it is bought (what it allows may still have to be put up, like a lift or a belt).
@export var build_seconds: float = 0.0


func is_factor() -> bool:
	return effect in FACTORS
