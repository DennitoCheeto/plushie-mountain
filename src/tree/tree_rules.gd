class_name TreeRules
extends Resource
## The skill tree (data/skill_tree.tres): every node, and the numbers its effects need.

@export var nodes: Array[SkillNode] = []
## A mega hit knocks loose this many times as many things as a normal hit.
@export var mega_hit_times: int = 4
## With the shockwave, one punch knocks loose at most this many extra things.
@export var shockwave_most: int = 30
