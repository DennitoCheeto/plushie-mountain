class_name NextStep
extends RefCounted
## The "Next" line under the counter (spec 06 §7): the next big step of the skill tree. Big steps
## are the nodes that open something new (`SkillNode.opens`: eras, levels, the lift, belts, the
## drill). The cheapest one this era allows is the goal; when it cannot be bought yet, the line
## names the node on the way to it.


## The node the line names: the next big step, or the node to buy first on the way to it. With no
## big step left, the cheapest node that can still be bought; &"" when nothing can.
static func pick(tree: SkillTree) -> StringName:
	var goal: StringName = big_step(tree)
	if goal != &"":
		var step: StringName = toward(tree, goal)
		if step != &"":
			return step
	var cheapest: StringName = &""
	for id: StringName in tree.next_ids():
		if cheapest == &"" or tree.price(id) < tree.price(cheapest):
			cheapest = id
	return cheapest


## The cheapest big step this era allows that is not bought (or being built) yet; &"" for none.
static func big_step(tree: SkillTree) -> StringName:
	var best: StringName = &""
	for id: StringName in tree.ids():
		var each: SkillNode = tree.node(id)
		if each.opens.is_empty() or each.era > tree.era():
			continue
		if tree.is_maxed(id) or tree.unbuilt(id) > 0:
			continue
		if best == &"" or tree.price(id) < tree.price(best):
			best = id
	return best


## The node to buy on the way to `id`: itself when it is open, else the cheapest way through what
## it needs. &"" when the way is closed this era.
static func toward(tree: SkillTree, id: StringName) -> StringName:
	var each: SkillNode = tree.node(id)
	if each == null or each.era > tree.era():
		return &""
	if tree.is_open(id):
		return &"" if tree.is_maxed(id) else id
	var best: StringName = &""
	for need: StringName in each.needs:
		var step: StringName = toward(tree, need)
		if step != &"" and (best == &"" or tree.price(step) < tree.price(best)):
			best = step
	return best


## What the line says after the price: what the step opens, or which big step it leads to.
static func words(tree: SkillTree, id: StringName) -> String:
	var each: SkillNode = tree.node(id)
	if each == null:
		return ""
	if not each.opens.is_empty():
		return each.opens
	var goal: StringName = big_step(tree)
	if goal != &"" and goal != id:
		return "on the way to " + tree.node(goal).title
	return each.hint
