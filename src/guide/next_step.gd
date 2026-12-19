class_name NextStep
extends RefCounted
## What to buy next, for every hint there is (spec 08b §4, one voice): the "Next" line, the line under the
## flow bar and the hint box all name what `pick` says. It is the next big step of the skill tree or the
## machines (spec 06 §7). Big steps are what opens something new (`SkillNode.opens`, `MachineStep.opens`:
## eras, depths, the lift, belts, the drill). The cheapest one this era allows is the goal; when it cannot
## be bought yet, the line names the node or machine on the way to it.


## The node or machine every hint names: the next big step, or what to buy first on the way to it. With
## no big step left, the cheapest there is to buy; &"" when nothing can be bought. A `crowded` crew needs
## room first: the next depth, when it can be dug.
static func pick(gear: Upgrades, crowded: bool = false) -> StringName:
	if crowded and gear.machines.is_open(Pit.SHAFT):
		return Pit.SHAFT
	var goal: StringName = big_step(gear)
	if goal != &"":
		var step: StringName = toward(gear, goal)
		if step != &"":
			return step
	var cheapest: StringName = &""
	for id: StringName in gear.tree.next_ids() + gear.machines.next_ids():
		if cheapest == &"" or price(gear, id) < price(gear, cheapest):
			cheapest = id
	return cheapest


## The cheapest big step this era allows that is not bought (or being built) yet: a node, or a level
## of a machine (`MachineStep.id`); &"" for none.
static func big_step(gear: Upgrades) -> StringName:
	var tree: SkillTree = gear.tree
	var best: StringName = &""
	var best_price: int = 0
	for id: StringName in tree.ids():
		var each: SkillNode = tree.node(id)
		if each.opens.is_empty() or each.era > tree.era():
			continue
		if tree.is_maxed(id) or tree.unbuilt(id) > 0:
			continue
		if best == &"" or tree.price(id) < best_price:
			best = id
			best_price = tree.price(id)
	for machine: StringName in gear.machines.ids():
		var step: MachineStep = _big_level(gear.machines, machine)
		if step == null:
			continue
		if best == &"" or gear.machines.step_price(step) < best_price:
			best = step.id
			best_price = gear.machines.step_price(step)
	return best


## The next level of a machine that opens something new and that this era allows; null for none.
static func _big_level(machines: Machines, id: StringName) -> MachineStep:
	for step: MachineStep in machines.machine(id).steps:
		if machines.owns(step.id):
			continue
		if step.era > machines.tree.era():
			return null
		if not step.opens.is_empty():
			return step
	return null


## The node or machine to buy on the way to `id` (a node, a machine or a level of one): itself when it
## is open, else the cheapest way through what it needs. &"" when the way is closed this era.
static func toward(gear: Upgrades, id: StringName) -> StringName:
	var machine: StringName = gear.machines.machine_of(id)
	if machine != &"" or is_machine(gear, id):
		return _toward_machine(gear, id if machine == &"" else machine)
	var tree: SkillTree = gear.tree
	var each: SkillNode = tree.node(id)
	if each == null or each.era > tree.era():
		return &""
	if tree.is_open(id):
		return &"" if tree.is_maxed(id) else id
	var best: StringName = &""
	for need: StringName in each.needs:
		var step: StringName = toward(gear, need)
		if step != &"" and (best == &"" or price(gear, step) < price(gear, best)):
			best = step
	return best


static func _toward_machine(gear: Upgrades, id: StringName) -> StringName:
	if gear.machines.is_open(id):
		return id
	for need: StringName in gear.machines.missing(id):
		var step: StringName = _toward_machine(gear, need)
		if step != &"":
			return step
	return &""


static func is_machine(gear: Upgrades, id: StringName) -> bool:
	return gear.machines.machine(id) != null


## What the next level of this node or machine costs.
static func price(gear: Upgrades, id: StringName) -> int:
	return gear.machines.price(id) if is_machine(gear, id) else gear.tree.price(id)


## Its name with the menu it is in, as both are written there.
static func title(gear: Upgrades, id: StringName) -> String:
	if is_machine(gear, id):
		return "Machines > %s" % gear.machines.machine(id).title
	return "%s > %s" % [Menus.TITLES[Menus.Page.TREE], gear.tree.node(id).title]


## What the line says after the price: what the step opens, or which big step it leads to.
static func words(gear: Upgrades, id: StringName) -> String:
	var opens: String = ""
	var hint: String = ""
	if is_machine(gear, id):
		opens = gear.machines.next_step(id).opens
		hint = MachineText.next(gear.machines, id)
	elif gear.tree.node(id) != null:
		opens = gear.tree.node(id).opens
		hint = gear.tree.node(id).hint
	if not opens.is_empty():
		return opens
	var goal: StringName = big_step(gear)
	if goal == &"" or goal == id:
		return hint
	var step: MachineStep = gear.machines.step_named(goal)
	return "on the way to " + (gear.tree.node(goal).title if step == null else step.title)
