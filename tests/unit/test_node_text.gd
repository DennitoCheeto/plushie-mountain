extends GutTest
## Spec 07 §8 (#120): a tree node's box says in words what it does now and what its next level does.

const TREE: TreeRules = preload("res://data/skill_tree.tres")

var _tree: SkillTree


func before_each() -> void:
	_tree = SkillTree.new(TREE)


func test_every_level_of_every_node_has_words_the_font_can_write() -> void:
	for id: StringName in _tree.ids():
		var each: SkillNode = _tree.node(id)
		for level: int in range(1, each.levels() + 1):
			var text: String = NodeText.value(each, level)
			assert_false(text.is_empty(), "%s level %d" % [id, level])
			assert_ne(text, each.hint, "%s says its own number, not the hint again" % id)
			assert_true(PixelFont.can_write(text), "%s: %s" % [id, text])


func test_now_is_nothing_until_a_level_stands_and_next_is_the_level_after() -> void:
	assert_eq(NodeText.now(_tree, &"press"), "nothing yet")
	assert_eq(NodeText.next(_tree, &"press"), "the press pays x1.5")
	_tree.set_level(&"press", 1)
	assert_eq(NodeText.now(_tree, &"press"), "the press pays x1.5")
	assert_eq(NodeText.next(_tree, &"press"), "the press pays x2")
	_tree.set_level(&"press", 3)
	assert_eq(NodeText.now(_tree, &"press"), "the press pays x2.5")
	assert_eq(NodeText.next(_tree, &"press"), "all bought")


func test_shares_bonuses_and_counts_read_naturally() -> void:
	_tree.set_level(&"cheap_hires", 1)
	assert_eq(NodeText.now(_tree, &"cheap_hires"), "hires cost 75%")
	assert_eq(NodeText.next(_tree, &"baskets"), "a load is x1.25 as big")
	assert_eq(NodeText.next(_tree, &"harder_hits"), "a hit knocks loose x1.3 as much")
	assert_eq(NodeText.next(_tree, &"tents"), "room for 4 more raccoons")
	assert_eq(NodeText.next(_tree, &"workshop"), "era 2: Garage")
	assert_eq(NodeText.next(_tree, &"factory"), "era 3: Factory")
	assert_eq(NodeText.next(_tree, &"level_1"), "Level 1 is dug")
	_tree.set_level(&"lift", 1)
	assert_eq(NodeText.next(_tree, &"lift"), "2 lifts")
