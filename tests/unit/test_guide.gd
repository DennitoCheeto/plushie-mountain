extends GutTest
## Spec 06 §7 (#92): the "Next" line picks the next big step of the tree (or the node on the way to
## it), and a hint shows only once its problem has lasted a while, goes away once it is fixed and
## comes back only when the problem has lasted that long again.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const GUIDE: GuideRules = preload("res://data/guide_rules.tres")

var _tree: SkillTree


func before_each() -> void:
	_tree = SkillTree.new(TREE)


func test_the_line_names_the_node_on_the_way_to_the_cheapest_big_step() -> void:
	assert_eq(NextStep.big_step(_tree), &"level_1", "Level 1 is the first thing to save up for")
	assert_eq(NextStep.pick(_tree), &"big_mallet", "Big mallets open the way to it")
	assert_eq(NextStep.words(_tree, &"big_mallet"), "on the way to Level 1")
	_tree.load_save({"big_mallet": 1})
	assert_eq(NextStep.pick(_tree), &"level_1")
	assert_eq(NextStep.words(_tree, &"level_1"), "opens level 1 of the pit")


func test_a_big_step_being_built_is_not_next_any_more() -> void:
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000
	_tree.load_save({"big_mallet": 1})
	assert_true(_tree.buy(&"level_1", stock))
	assert_gt(_tree.unbuilt(&"level_1"), 0, "the builders are on it")
	assert_ne(NextStep.pick(_tree), &"level_1")
	assert_ne(NextStep.big_step(_tree), &"level_1")


func test_the_garage_is_next_once_the_first_levels_are_open() -> void:
	_tree.load_save({"big_mallet": 1, "level_1": 1, "level_2": 1, "tents": 1, "press": 1})
	assert_eq(NextStep.pick(_tree), &"workshop")
	assert_eq(NextStep.words(_tree, &"workshop"), "opens bears, carts, the lift and belts")


func test_with_no_big_step_left_the_cheapest_node_is_next() -> void:
	var all: Dictionary = {}
	for node: SkillNode in TREE.nodes:
		if not node.opens.is_empty():
			all[String(node.id)] = node.levels()
		for need: StringName in node.needs:
			all[String(need)] = maxi(1, all.get(String(need), 0))
	_tree.load_save(all)
	assert_eq(NextStep.big_step(_tree), &"", "every big step is bought")
	var picked: StringName = NextStep.pick(_tree)
	assert_ne(picked, &"", "something can still be bought")
	for id: StringName in _tree.next_ids():
		assert_lte(_tree.price(picked), _tree.price(id), "the cheapest")


func test_every_big_step_says_what_it_opens_in_letters_the_font_has() -> void:
	var steps: int = 0
	for node: SkillNode in TREE.nodes:
		if node.opens.is_empty():
			continue
		steps += 1
		assert_true(PixelFont.can_write(node.opens), node.id)
	assert_gt(steps, 8, "eras, levels, the lift, belts and the drill are big steps")


func test_a_hint_waits_shows_goes_away_when_fixed_and_comes_back_only_after_the_wait() -> void:
	var hints: Hints = Hints.new(GUIDE)
	var heavy: Array[Hints.Problem] = [Hints.Problem.HEAVY]
	var none: Array[Hints.Problem] = []
	var wait: float = GUIDE.hint_seconds
	assert_eq(hints.tick(wait * 0.6, heavy), Hints.Problem.NONE, "a short jam does not nag")
	assert_eq(hints.tick(wait * 0.6, heavy), Hints.Problem.HEAVY)
	assert_eq(hints.tick(0.5, none), Hints.Problem.NONE, "fixed: gone at once")
	assert_eq(hints.tick(wait * 0.6, heavy), Hints.Problem.NONE, "back only after the wait")
	assert_eq(hints.tick(wait * 0.6, heavy), Hints.Problem.HEAVY)


func test_one_hint_at_a_time_the_most_important_first() -> void:
	var hints: Hints = Hints.new(GUIDE)
	var both: Array[Hints.Problem] = [Hints.Problem.HAULING, Hints.Problem.HEAVY]
	assert_eq(hints.tick(GUIDE.hint_seconds, both), Hints.Problem.HEAVY)
	var hauling: Array[Hints.Problem] = [Hints.Problem.HAULING]
	assert_eq(hints.tick(0.5, hauling), Hints.Problem.HAULING, "the next one, once that is fixed")


func test_every_hint_and_the_line_use_letters_the_font_has() -> void:
	for text: String in [
		Guide.HEAVY_TEXT,
		Guide.HEAVY_LOCKED_TEXT,
		Guide.CROWDED_TEXT,
		Guide.HAULING_TEXT,
		Guide.BELT_TEXT
	]:
		assert_true(PixelFont.can_write(text), text)
