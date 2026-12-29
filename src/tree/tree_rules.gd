class_name TreeRules
extends Resource
## The skill tree (data/skill_tree.tres): every node, and the numbers its effects need.

@export var nodes: Array[SkillNode] = []
## The named areas of the map (spec 08 §6), the left ones, the middle and the right ones each from top
## to bottom.
@export var areas: Array[TreeArea] = []
## What the first era is called; every later one has its name from the building that starts it.
@export var first_era: String = "Camp"
## A mega hit knocks loose this many times as many things as a normal hit.
@export var mega_hit_times: int = 4


## How many eras there are.
func eras() -> int:
	return 1 + nodes.filter(func(node: SkillNode) -> bool: return node.effect == &"era").size()


## What an era is called ("Garage"); "" for one that does not exist.
func era_name(era: int) -> String:
	if era == 1:
		return first_era
	for node: SkillNode in nodes:
		if node.effect == &"era" and node.era + 1 == era:
			return node.era_name
	return ""
