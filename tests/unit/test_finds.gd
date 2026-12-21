extends GutTest
## Spec 04 §8: about 20 ordinary finds, some in pairs; each statue is a real step (at least 10%)
## and the statues add up; they are drawn as finds and are saved.

const FINDS: FindRules = preload("res://data/finds.tres")
## Every statue is at least this much of a step.
const SMALLEST_STEP: float = 1.1

var _statues: Statues


func before_each() -> void:
	_statues = Statues.new(FINDS)


func test_about_twenty_finds_some_in_pairs() -> void:
	assert_between(FINDS.order.size(), 18, 22)
	var pairs: int = 0
	for info: FindInfo in FINDS.kinds:
		assert_not_null(FindBook.kind(info.id), info.id + " has a drawing")
		assert_false(info.title.is_empty(), info.id)
		assert_eq(info.hints.size(), info.count(), info.id + ": a hint for every value")
		assert_true(info.count() == 1 or info.count() == 2, info.id)
		assert_true(info.effect in SkillNode.FACTORS or info.effect in SkillNode.BONUSES, info.id)
		assert_eq(FINDS.order.count(info.id), info.count(), info.id + " turns up as often")
		if info.count() == 2:
			pairs += 1
	assert_gte(pairs, 3, "some come in pairs")
	for id: StringName in FINDS.order:
		assert_not_null(FINDS.info(id), id)


func test_finds_never_look_like_junk() -> void:
	var junk: Array[StringName] = []
	for kind: ThingKind in ThingBook.junk():
		junk.append(kind.id)
	for kind: ThingKind in FindBook.all():
		assert_false(kind.id in junk, kind.id)


func test_every_statue_is_a_real_step() -> void:
	for info: FindInfo in FINDS.kinds:
		var last: float = 1.0 if info.is_factor() else 0.0
		for value: float in info.values:
			if info.is_factor():
				var step: float = value / last if value > last else last / value
				assert_gte(step, SMALLEST_STEP - 0.001, "%s: %s after %s" % [info.id, value, last])
			else:
				assert_gt(value, last, info.id)
			last = value


func test_statues_add_up_and_the_second_of_a_pair_is_bigger() -> void:
	assert_eq(_statues.factor(&"walk"), 1.0)
	assert_eq(_statues.add(&"shoe"), 1)
	assert_almost_eq(_statues.factor(&"walk"), 1.15, 0.0001)
	assert_eq(_statues.add(&"skate"), 1)
	assert_almost_eq(_statues.factor(&"walk"), 1.15 * 1.12, 0.0001, "factors multiply")
	assert_eq(_statues.add(&"shoe"), 2)
	assert_almost_eq(_statues.factor(&"walk"), 1.4 * 1.12, 0.0001, "both shoes")
	assert_eq(_statues.add(&"shoe"), 0, "there are only two")
	assert_eq(_statues.add(&"gnome"), 1)
	assert_eq(_statues.add(&"toothbrush"), 1)
	assert_almost_eq(_statues.factor(&"hit_things"), 1.15, 0.0001)
	assert_almost_eq(_statues.factor(&"carry"), 1.15, 0.0001)
	assert_eq(_statues.count(), 5, "both shoes count")
	assert_eq_deep(
		_statues.order, [&"shoe", &"skate", &"gnome", &"toothbrush"] as Array[StringName]
	)
	assert_string_contains(_statues.hint(&"shoe"), "Both shoes")


func test_statues_make_the_crew_stronger() -> void:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE, FINDS)
	var walk: float = gear.walk_factor()
	var press: float = gear.press_factor()
	var carry: int = gear.carry(3)
	var bonk: float = gear.bonk_factor()
	var changed: Array[int] = [0]
	gear.changed.connect(func() -> void: changed[0] += 1)
	for kind: StringName in [&"shoe", &"duck", &"toothbrush", &"odd_sock"]:
		assert_gt(gear.statues.add(kind), 0)
	assert_gt(gear.walk_factor(), walk)
	assert_gt(gear.press_factor(), press)
	assert_gt(gear.carry(3), carry)
	assert_lt(gear.bonk_factor(), bonk)
	assert_eq(changed[0], 4)


func test_sharp_eyes_make_finds_turn_up_sooner() -> void:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE, FINDS)
	assert_eq(gear.factor(&"find_time"), 1.0)
	gear.tree.set_level(&"sharp_eyes", 1)
	assert_lt(gear.factor(&"find_time"), 1.0)


func test_statues_are_saved_in_order() -> void:
	for kind: StringName in [&"duck", &"shoe", &"shoe", &"die"]:
		_statues.add(kind)
	var again: Statues = Statues.new(FINDS)
	again.load_save(_statues.to_save())
	assert_eq_deep(again.order, _statues.order)
	assert_eq(again.level(&"shoe"), 2)
	assert_eq(again.count(), 4)
	again.load_save({})
	assert_eq(again.count(), 0, "an old save has no statues")


func test_a_find_is_drawn_as_a_find() -> void:
	var rules: MountainRules = MountainRules.new()
	rules.columns = 20
	rules.rows = 10
	var grid: MountainGrid = MountainGrid.new(rules)
	var id: int = grid.id_at(Vector2i(3, 2))
	var junk: StringName = ThingLook.kind_of(grid, id).id
	grid.finds[id] = &"duck"
	assert_eq(ThingLook.kind_of(grid, id).id, &"duck")
	grid.finds.erase(id)
	assert_eq(ThingLook.kind_of(grid, id).id, junk, "the others stay as they were")
