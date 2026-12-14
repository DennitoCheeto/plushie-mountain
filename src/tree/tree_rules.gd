class_name TreeRules
extends Resource
## The skill tree (data/skill_tree.tres): every node, and the numbers its effects need.

@export var nodes: Array[SkillNode] = []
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
