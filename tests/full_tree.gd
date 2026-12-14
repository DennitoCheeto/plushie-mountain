class_name FullTree
extends RefCounted
## For tests and the speed check: the skill tree as it may be many eras from now (spec 08 §6 "Room to
## grow"). Made from data alone: the real nodes, a building that starts an era 4, and test nodes that go
## on growing each area outwards.

const ERA_FOUR: StringName = &"test_machine_hall"
const ERA_FOUR_NAME: String = "Machine age"
## The outermost step the real nodes take beside the base and above it, and how far the test nodes
## spread across their way out.
const BESIDE: int = 4
const ABOVE: int = 6
const ACROSS: int = 5


## The real tree with every area filled up to `per_area` nodes.
static func rules(per_area: int) -> TreeRules:
	# A list of its own, or the test nodes would end up in the game's tree.
	var made: TreeRules = (load("res://data/skill_tree.tres") as TreeRules).duplicate()
	made.nodes = made.nodes.duplicate()
	made.areas = made.areas.duplicate()
	for area: TreeArea in made.areas:
		fill(made, area, per_area)
	return made


## Adds test nodes to `area` until it has `per_area`.
static func fill(made: TreeRules, area: TreeArea, per_area: int) -> void:
	var have: int = 0
	var last: StringName = &"camp"
	for node: SkillNode in made.nodes:
		if node.branch == area.id:
			have += 1
			last = node.id
	if area.side == 0:
		made.nodes.append(_hall())
		last = ERA_FOUR
		have += 2  # The camp stands here too.
	for i: int in maxi(per_area - have, 0):
		var node: SkillNode = SkillNode.new()
		node.id = StringName("test_%s_%d" % [area.id, i])
		node.title = "Wonderful test %d" % i
		node.branch = area.id
		node.era = 4
		node.needs = [last]
		node.prices = [888_000, 888_000]
		node.effect = &"none"
		node.values = [1.0, 2.0]
		node.hint = "Only for tests."
		node.icon = &"hammer"
		var out: int = floori(float(i) / ACROSS)
		var across: int = i % ACROSS
		node.cell = Vector2(BESIDE + 1 + out, across)
		if area.side == 0:
			node.cell = Vector2(across - floori(ACROSS / 2.0), ABOVE + 1.4 + out)
		made.nodes.append(node)
		last = node.id


## The building that starts era 4, a milestone.
static func _hall() -> SkillNode:
	var hall: SkillNode = SkillNode.new()
	hall.id = ERA_FOUR
	hall.title = "Machine hall"
	hall.branch = &"base"
	hall.era = 3
	hall.needs = [&"furnace"]
	hall.prices = [500_000]
	hall.effect = &"era"
	hall.values = [1.0]
	hall.hint = "Era 4."
	hall.opens = "opens the test nodes"
	hall.icon = &"drill"
	hall.build_seconds = 10.0
	hall.era_name = ERA_FOUR_NAME
	hall.cell = Vector2(0, ABOVE)
	return hall
