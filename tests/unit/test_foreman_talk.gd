extends GutTest
## Spec 07 §9 (#122): what the Foreman says and when. Each big moment is explained once, in order,
## in two or three short lines the pixel font can write; switched off he says nothing, and a game
## from before him does not get explained again from the start.

const TREE_RULES: TreeRules = preload("res://data/skill_tree.tres")
## Every line fits the bubble in at most three rows of text.
const LONGEST_LINE: int = 110

var _talk: ForemanTalk


func before_each() -> void:
	_talk = ForemanTalk.new()


func test_he_starts_with_three_lines_punch_hire_and_haul_home_for_diamonds() -> void:
	assert_eq(_talk.next([ForemanTalk.START]), ForemanTalk.START)
	var start: PackedStringArray = ForemanTalk.lines(ForemanTalk.START)
	assert_eq(start.size(), 3)
	assert_string_contains(start[0], "knock things loose")
	assert_string_contains(start[1], "Hire raccoons")
	assert_string_contains(start[2], "diamonds")


func test_each_moment_is_explained_once_in_the_order_it_happened() -> void:
	var happened: Array[StringName] = [ForemanTalk.START, &"lift", ForemanTalk.FIRST_FIND]
	assert_eq(_talk.next(happened), ForemanTalk.START)
	assert_eq(_talk.next(happened), ForemanTalk.START, "not said until he said it")
	_talk.say(ForemanTalk.START)
	assert_eq(_talk.next(happened), &"lift")
	_talk.say(&"lift")
	_talk.say(ForemanTalk.FIRST_FIND)
	assert_eq(_talk.next(happened), &"", "nothing new")


func test_switched_off_he_says_nothing_and_what_happened_meanwhile_stays_unsaid() -> void:
	_talk.on = false
	assert_eq(_talk.next([ForemanTalk.START, &"lift"]), &"")
	_talk.on = true
	assert_eq(_talk.next([ForemanTalk.START, &"lift"]), &"", "no flood of old news")
	assert_eq(_talk.next([ForemanTalk.START, &"lift", &"junk_pipe"]), &"junk_pipe")


func test_a_game_from_before_him_is_not_explained_again_but_new_moments_are() -> void:
	_talk.load_save({}, true)
	var so_far: Array[StringName] = [ForemanTalk.START, ForemanTalk.era_moment(2), &"kind_bear"]
	assert_eq(_talk.next(so_far), &"", "the player knows this game already")
	assert_true(_talk.has_said(ForemanTalk.START))
	so_far.append(ForemanTalk.level_moment(3))
	assert_eq(_talk.next(so_far), &"level_3")


func test_what_he_said_and_the_switch_survive_saving() -> void:
	_talk.say(ForemanTalk.START)
	_talk.say(&"kind_golem")
	_talk.on = false
	var again: ForemanTalk = ForemanTalk.new()
	again.load_save(_talk.to_save())
	assert_false(again.on)
	assert_eq_deep(again.said, _talk.said)
	assert_false(again.catching_up)
	var fresh: ForemanTalk = ForemanTalk.new()
	fresh.load_save({})
	assert_true(fresh.on, "on unless switched off")


func test_an_era_names_its_building_and_what_it_opens() -> void:
	var tree: SkillTree = SkillTree.new(TREE_RULES)
	var two: PackedStringArray = ForemanTalk.lines(ForemanTalk.era_moment(2), tree)
	assert_eq(two[0], "The garage stands! Era 2 begins.")
	assert_eq(two[1], "This opens bears, carts, the lift and belts.")
	assert_string_contains(two[2], "Skill tree")
	var three: PackedStringArray = ForemanTalk.lines(ForemanTalk.era_moment(3), tree)
	assert_string_contains(three[1], "golems")


func test_a_new_level_says_its_number() -> void:
	assert_eq(ForemanTalk.lines(ForemanTalk.level_moment(4))[0], "Depth 4 of the pit is open!")
	var said: Dictionary[int, String] = {
		1: ForemanTalk.LEVEL_MORE,
		6: ForemanTalk.LEVEL_DEEP,
		7: ForemanTalk.LEVEL_GIANT,
		11: ForemanTalk.LEVEL_GIANT,
		12: ForemanTalk.LEVEL_BOTTOM,
	}
	for level: int in said:
		assert_eq(ForemanTalk.lines(ForemanTalk.level_moment(level))[1], said[level])
	var depths: int = Upgrades.new(Main.SHOP, TREE_RULES).machines.machine(&"shaft").steps.size()
	assert_eq(ForemanTalk.LAST_LEVEL, depths, "the last depth in the data is the bottom")


func test_every_moment_has_one_to_three_short_lines_the_pixel_font_can_write() -> void:
	var tree: SkillTree = SkillTree.new(TREE_RULES)
	var moments: Array[StringName] = []
	moments.assign(ForemanTalk.LINES.keys())
	for era: int in range(2, SkillTree.ERA_NAMES.size()):
		moments.append(ForemanTalk.era_moment(era))
	for level: int in range(1, ForemanTalk.LAST_LEVEL + 1):
		moments.append(ForemanTalk.level_moment(level))
	for moment: StringName in moments:
		var said: PackedStringArray = ForemanTalk.lines(moment, tree)
		assert_between(said.size(), 1, 3, moment)
		for each: String in said:
			assert_true(PixelFont.can_write(each), "%s: %s" % [moment, each])
			assert_lte(each.length(), LONGEST_LINE, "%s: %s" % [moment, each])


func test_every_kind_and_machine_he_explains_has_lines_and_exists() -> void:
	var machines: Machines = Upgrades.new(Main.SHOP, TREE_RULES).machines
	for item: Upgrades.Item in ForemanTalk.KINDS:
		assert_false(ForemanTalk.lines(ForemanTalk.KINDS[item]).is_empty(), str(item))
	for step: StringName in ForemanTalk.MACHINES:
		assert_not_null(machines.step_named(step), step)
		assert_false(ForemanTalk.lines(ForemanTalk.MACHINES[step]).is_empty(), step)
