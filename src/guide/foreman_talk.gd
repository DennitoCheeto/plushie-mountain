class_name ForemanTalk
extends RefCounted
## What the Foreman says (spec 07 §9), as pure logic: the big moments of a game in the order he
## explains them, two or three short lines for each, and which ones he already explained. Each is
## said once; the list survives closing the game. `Mascot` shows him on the screen; the guide tells
## it what has happened so far (`Guide.happened`).

## The very start: punch, hire, haul home for diamonds.
const START: StringName = &"start"
const FIRST_FIND: StringName = &"first_find"
const FULL_PILE: StringName = &"full_pile"
## The skill tree, explained in the tree itself the first time it is opened (`Menus`).
const TREE: StringName = &"tree"
## A new kind arrives when the first one is hired or bought.
const KINDS: Dictionary[Upgrades.Item, StringName] = {
	Upgrades.Item.BIG: &"kind_bear",
	Upgrades.Item.CART: &"kind_cart",
	Upgrades.Item.GOLEM: &"kind_golem",
	Upgrades.Item.TRUCK: &"kind_truck",
	Upgrades.Item.DIGGER: &"kind_digger",
	Upgrades.Item.CATAPULT: &"kind_catapult",
}
## The machine levels he explains once they stand, and the moment of each (saves know it by that name).
const MACHINES: Dictionary[StringName, StringName] = {
	&"ladders_1": &"ladders",
	&"lift_1": &"lift",
	&"crank": &"crank_belt",
	&"motor": &"belt",
	&"along": &"level_belts",
	&"pipe_1": &"junk_pipe",
}

## His fixed lines; eras and depths are worked out (`lines`).
const LINES: Dictionary[StringName, Array] = {
	START:
	[
		"Hey, new boss! I'm the Foreman. See that mountain of junk? Hold the mouse on it to knock things loose.",
		"Hire raccoons in the Crew menu (C). Smashers dig, haulers carry, and they help each other out.",
		"Haulers bring the junk home to the press. The press turns it into diamonds!",
	],
	&"kind_bear":
	[
		"A bear! It smashes with both paws, harder than any raccoon.",
		"Bears ride the lift down to the deep places.",
	],
	&"kind_cart":
	[
		"Carts! They hold far more than those old wheelbarrows, and every hauler gets one.",
	],
	&"kind_golem":
	[
		"A golem! It jumps down the shaft and brings whole walls down.",
		"Is the pile full? Then golems stamp it into bundles. A hauler takes a bundle in one go.",
	],
	&"kind_truck":
	[
		"A truck! It drives big loads home to the press.",
		"More trucks and truck upgrades are in the Machines menu (M).",
	],
	&"kind_digger":
	[
		"A digger! It scoops up the junk at the face.",
		"It fills a truck, or tips its bucket onto a belt when no truck is free.",
	],
	&"kind_catapult":
	[
		"A catapult! It flings a daredevil raccoon into the mountain.",
		"Where it lands, a big slide comes down.",
	],
	&"ladders":
	[
		"More ladders in the shaft! The crew climbs up and down without waiting.",
	],
	&"lift":
	[
		"The lift stands! It carries loads up the shaft, and bears ride it too.",
		"Make it faster and bigger in the Machines menu (M).",
	],
	&"crank_belt":
	[
		"A belt! It runs from the shaft all the way home to the press.",
		"Haulers drop their loads on it and go straight back for more.",
		"It is slow, cranked by hand. A motor comes later.",
	],
	&"belt":
	[
		"The belt has a motor now: much faster!",
		"Faster, wider and more belts come next in the Machines menu (M).",
	],
	&"level_belts":
	[
		"Belts along every depth! Haulers down there only carry to the nearest belt.",
	],
	&"junk_pipe":
	[
		"The junk pipe! It sucks junk from the deepest lift stop up to the belts.",
	],
	TREE:
	[
		"The skill tree! Each coloured area makes one thing better. Its sign says which.",
		"A gold frame is a big step: it opens something new. Point at a node to read what it does.",
		"Turn the mouse wheel to zoom, hold the mouse to drag. The buttons on top jump to an area.",
	],
	FIRST_FIND:
	[
		"Something sparkles in the mountain! That's a find.",
		"Click it to send it home. It becomes a statue that helps the whole crew.",
	],
	FULL_PILE:
	[
		"A pile is full! Don't worry: the smashers help carry until it gets smaller.",
		"Every raccoon goes where the work is, so anyone you hire helps.",
		"The bar at the top shows what holds you back, and what to buy next.",
	],
}
const ERA_LINE: String = "The %s stands! Era %d begins."
const ERA_OPENS: String = "This %s."
const ERA_TREE: String = "New nodes are open in the Skill tree (T). Have a look!"
const LEVEL_LINE: String = "Depth %d of the pit is open!"
const LEVEL_MORE: String = "The crew climbs down the ladders and digs there too."
const LEVEL_DEEP: String = "The deeper, the more junk: send your crew down."
const LEVEL_GIANT: String = "A giant one, seven times as tall as the others! The crew rides the lift down."
const LEVEL_BOTTOM: String = "That's the very bottom, boss! Nothing under it but bare ground."

## The depth whose floor is the bottom of the pit.
const LAST_LEVEL: int = 12

## False: he stays away (the settings switch). What happens meanwhile is not explained later.
var on: bool = true
## The moments he explained (or that happened while he was off).
var said: Dictionary[StringName, bool] = {}
## Set by loading a save from before the Foreman: on his first look, all that has already
## happened counts as said, so he does not explain a game the player already knows.
var catching_up: bool = false


## The moment of an era.
static func era_moment(era: int) -> StringName:
	return StringName("era_%d" % era)


## The moment of a depth of the pit.
static func level_moment(level: int) -> StringName:
	return StringName("level_%d" % level)


## The first of `happened` (in order) he has not explained yet; &"" when there is none or he is off.
func next(happened: Array[StringName]) -> StringName:
	if catching_up or not on:
		catching_up = false
		for each: StringName in happened:
			said[each] = true
		return &""
	for each: StringName in happened:
		if not said.has(each):
			return each
	return &""


## He explained it (or the player closed him while he did).
func say(moment: StringName) -> void:
	said[moment] = true


func has_said(moment: StringName) -> bool:
	return said.has(moment)


## What he says about a moment, line by line. `tree` names the eras and what they open.
static func lines(moment: StringName, tree: SkillTree = null) -> PackedStringArray:
	if LINES.has(moment):
		return PackedStringArray(LINES[moment])
	var name: String = String(moment)
	if name.begins_with("era_"):
		return _era_lines(int(name.trim_prefix("era_")), tree)
	if name.begins_with("level_"):
		var level: int = int(name.trim_prefix("level_"))
		return PackedStringArray([LEVEL_LINE % level, _level_line(level)])
	return PackedStringArray()


static func _level_line(level: int) -> String:
	var pit: PitRules = Balance.PIT_RULES
	if level == 1:
		return LEVEL_MORE
	if level < pit.giant_from:
		return LEVEL_DEEP
	return LEVEL_BOTTOM if level == LAST_LEVEL else LEVEL_GIANT


static func _era_lines(era: int, tree: SkillTree) -> PackedStringArray:
	var era_name: String = "" if tree == null else tree.rules.era_name(era)
	var said_lines: PackedStringArray = [ERA_LINE % [era_name.to_lower(), era]]
	# What the era's building opens, as the tree says it ("opens bears, carts, ...").
	if tree != null:
		for id: StringName in tree.ids():
			var each: SkillNode = tree.node(id)
			if each.effect == &"era" and each.era + 1 == era and not each.opens.is_empty():
				said_lines.append(ERA_OPENS % each.opens)
	said_lines.append(ERA_TREE)
	return said_lines


func to_save() -> Dictionary:
	return {"on": on, "said": PackedStringArray(said.keys())}


## `old_game`: the save is from before the Foreman (it has no "foreman"), so what already happened
## is not explained again.
func load_save(saved: Dictionary, old_game: bool = false) -> void:
	on = bool(saved.get("on", true))
	said.clear()
	for each: String in saved.get("said", PackedStringArray()):
		said[StringName(each)] = true
	catching_up = old_game
