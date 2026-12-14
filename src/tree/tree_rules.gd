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
## Spec 07 §7: a node costs this many times its price in data in era 1, 2, 3, ... (the last counts
## for any later era), divided by the factor of its own era: a node left over from an earlier era
## costs more once the yard has grown, like hires do, so the tree never comes in heaps.
@export var era_price_factors: Array[float] = [1.0]


## The price factor of `era` (`era_price_factors`).
func era_price_factor(era: int) -> float:
	if era_price_factors.is_empty():
		return 1.0
	return era_price_factors[clampi(era - 1, 0, era_price_factors.size() - 1)]


## How many times dearer something from era `own` is in era `now`; never cheaper.
func era_growth(own: int, now: int) -> float:
	return maxf(1.0, era_price_factor(now) / era_price_factor(own))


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
