class_name SkillNode
extends Resource
## One node of the skill tree (data/skill_tree.tres): where it sits on the map, what opens it, what
## each level costs and what it does.

## The branches of the tree; `START` is the node in the middle that is owned from the start.
const BRANCHES: Array[StringName] = [&"start", &"base", &"smash", &"haul", &"crew", &"you"]
## What a node can do. Factors multiply (several nodes with one effect multiply together); bonuses
## add up. A level's number is in `values`.
const FACTORS: Array[StringName] = [
	&"press",
	&"tool",
	&"hit_things",
	&"walk",
	&"carry",
	&"helmet",
	&"daze",
	&"hire_price",
	&"pull",
	&"shockwave",
	&"stamina",
	&"rest",
	&"build",
	&"find_time",
	&"stomp",
	&"climb",
	&"lift_speed",
	&"belt_speed",
]
const BONUSES: Array[StringName] = [
	&"none",
	&"room",
	&"mega",
	&"fist",
	&"era",
	&"big_hit",
	&"levels",
	&"ladders",
	&"lifts",
	&"lift_load",
	&"belts",
	&"level_belts",
	&"belt_reach",
	&"crank_belt",
	&"belt_lanes",
	&"pipe",
]

@export var id: StringName
@export var title: String
## One of `BRANCHES`.
@export var branch: StringName = &"start"
## The era whose building opens this node (1: there from the start).
@export var era: int = 1
## Where it sits on the map; the start node is at (0, 0).
@export var spot: Vector2 = Vector2.ZERO
## It opens once any of these nodes is bought.
@export var needs: Array[StringName] = []
## What each level costs; how many prices there are is how many levels it has.
@export var prices: Array[int] = []
## One of `FACTORS` or `BONUSES`.
@export var effect: StringName = &"none"
## What it does at level 1, 2, ... (the whole number, not the step from the level before).
@export var values: Array[float] = []
## One line on what it does, for the player.
@export var hint: String = ""
## A big step (spec 06 §7, §8): what it opens, in a few words ("opens bears, the lift and belts").
## Empty for an ordinary node. The "Next" line picks from the big steps.
@export var opens: String = ""
## Its picture in the tree (spec 06 §8): a name of `PixelArt.TREE_ICON_NAMES`, or for a big step a
## name of `PixelArt.MILESTONE_NAMES` (what it opens).
@export var icon: StringName = &""
## A building: builder gremlins put up each level in this many seconds, and it only works once it
## stands. 0: it works the moment it is bought.
@export var build_seconds: float = 0.0
## A node added after this one that it now needs (e.g. the hand-cranked belt, #118, before the
## Conveyor belt): a save that has this node but not that one counts that one as bought.
@export var came_after: StringName = &""


func levels() -> int:
	return prices.size()


## A big step: drawn as a big milestone node with a gold frame (spec 06 §8).
func is_milestone() -> bool:
	return not opens.is_empty()


func is_building() -> bool:
	return build_seconds > 0.0


func is_factor() -> bool:
	return effect in FACTORS
