extends GutTest
## Spec 06 §7 (#92): the "Next" line picks the next big step of the tree and the machines (or what
## is on the way to it), and a hint shows only once its problem has lasted a while, goes away once it
## is fixed and comes back only when the problem has lasted that long again.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const GUIDE: GuideRules = preload("res://data/guide_rules.tres")

var _gear: Upgrades


func before_each() -> void:
	_gear = Upgrades.new(Main.SHOP, TREE)


func test_the_line_names_the_machine_with_the_cheapest_big_step() -> void:
	assert_eq(NextStep.big_step(_gear), &"depth_1", "Depth 1 is the first thing to save up for")
	assert_eq(NextStep.pick(_gear), &"shaft")
	assert_eq(NextStep.title(_gear, &"shaft"), "Machines > Shaft", "where, and what")
	assert_eq(NextStep.price(_gear, &"shaft"), _gear.machines.price(&"shaft"))
	assert_eq(NextStep.words(_gear, &"shaft"), "opens Depth 1 of the pit")


func test_the_line_names_what_is_on_the_way_to_a_big_step() -> void:
	# The lift is three levels further on its card: the line leads there level by level.
	GearKit.give(_gear, {"workshop": 1, "level_1": 1, "level_2": 1, "level_3": 1, "level_4": 1})
	GearKit.add(_gear, &"ladders")
	GearKit.add(_gear, &"crank_belt")
	GearKit.add(_gear, &"belt")
	assert_eq(NextStep.big_step(_gear), &"lift_1")
	assert_eq(NextStep.pick(_gear), &"lift")
	assert_eq(NextStep.words(_gear, &"lift"), "on the way to The lift")
	# The belts along the depths need the belt home first, and that needs the ladders.
	GearKit.give(_gear, {"workshop": 1, "factory": 1, "level_1": 1})
	assert_eq(NextStep.toward(_gear, &"along"), &"lift")
	GearKit.give(_gear, {"level_1": 1, "ladders": 1})
	assert_eq(NextStep.toward(_gear, &"along"), &"belt")
	GearKit.give(_gear, {})
	assert_eq(NextStep.toward(_gear, &"workshop"), &"tents", "a tree node as before")


func test_a_big_step_being_built_is_not_next_any_more() -> void:
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000
	assert_true(_gear.machines.level_up(&"shaft", stock))
	assert_eq(_gear.machines.unbuilt(&"shaft"), 1, "the builders are on it")
	assert_ne(NextStep.big_step(_gear), &"depth_1")


func test_the_garage_is_next_once_the_first_levels_are_open() -> void:
	var levels: Dictionary = {
		"big_mallet": 1, "level_1": 1, "level_2": 1, "ladders": 1, "crank_belt": 1, "tents": 1
	}
	levels["press"] = 1
	GearKit.give(_gear, levels)
	assert_eq(NextStep.pick(_gear), &"workshop")
	assert_eq(NextStep.title(_gear, &"workshop"), "Skill tree > The garage")
	assert_eq(NextStep.words(_gear, &"workshop"), "opens bears, carts, the lift and belts")


func test_with_no_big_step_left_the_cheapest_node_is_next() -> void:
	var all: Dictionary = {}
	for node: SkillNode in TREE.nodes:
		if not node.opens.is_empty():
			all[String(node.id)] = node.levels()
		for need: StringName in node.needs:
			all[String(need)] = maxi(1, all.get(String(need), 0))
	for node: StringName in Machines.OLD_NODES:
		all[String(node)] = Machines.OLD_NODES[node].size()
	all["fast_belt"] = 0
	GearKit.give(_gear, all)
	var steps: Dictionary = _gear.machines.to_save()
	for step: MachineStep in _gear.machines.machine(&"shaft").steps:
		if not step.id in steps["bought"]:
			steps["bought"].append(String(step.id))
	_gear.machines.load_save(steps)
	assert_eq(NextStep.big_step(_gear), &"", "every big step is bought")
	var picked: StringName = NextStep.pick(_gear)
	assert_ne(picked, &"", "something can still be bought")
	for id: StringName in _gear.tree.next_ids() + _gear.machines.next_ids():
		assert_lte(NextStep.price(_gear, picked), NextStep.price(_gear, id), "the cheapest")
	assert_eq(NextStep.words(_gear, &"belt"), "Greased rollers: belt speed x1.5")


func test_every_big_step_says_what_it_opens_in_letters_the_font_has() -> void:
	var steps: int = 0
	for node: SkillNode in TREE.nodes:
		if node.opens.is_empty():
			continue
		steps += 1
		assert_true(PixelFont.can_write(node.opens), node.id)
	for id: StringName in _gear.machines.ids():
		for step: MachineStep in _gear.machines.machine(id).steps:
			steps += int(not step.opens.is_empty())
			assert_true(PixelFont.can_write(step.opens), step.id)
	assert_gt(steps, 8, "eras, depths, the lift, belts and the drill are big steps")


func test_a_hint_waits_shows_goes_away_when_fixed_and_comes_back_only_after_the_wait() -> void:
	var hints: Hints = Hints.new(GUIDE)
	var crowded: Array[Hints.Problem] = [Hints.Problem.CROWDED]
	var none: Array[Hints.Problem] = []
	var wait: float = GUIDE.hint_seconds
	assert_eq(hints.tick(wait * 0.6, crowded), Hints.Problem.NONE, "a short jam does not nag")
	assert_eq(hints.tick(wait * 0.6, crowded), Hints.Problem.CROWDED)
	assert_eq(hints.tick(0.5, none), Hints.Problem.NONE, "fixed: gone at once")
	assert_eq(hints.tick(wait * 0.6, crowded), Hints.Problem.NONE, "back only after the wait")
	assert_eq(hints.tick(wait * 0.6, crowded), Hints.Problem.CROWDED)


## One voice (spec 08b §4): a crew without room needs the next depth first, whatever is saved up for.
func test_a_crowded_crew_needs_the_next_depth_first() -> void:
	var levels: Dictionary = {"level_1": 1, "level_2": 1, "ladders": 1, "crank_belt": 1}
	GearKit.give(_gear, levels)
	assert_ne(NextStep.pick(_gear), &"shaft", "the garage is the next big step")
	assert_ne(NextStep.pick(_gear, true), &"shaft", "no deeper in this era: the same step then")
	GearKit.give(_gear, levels.merged({"tents": 1, "press": 1, "workshop": 1}))
	assert_eq(NextStep.pick(_gear, true), &"shaft", "now the shaft can be dug on")
