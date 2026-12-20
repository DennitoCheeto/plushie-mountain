extends GutTest
## Spec 07 §6 (#117): big (heavy) things crack with every hit and break into normal junk; a long
## fall cracks them too; cracks survive saving.

var _rules: MountainRules
var _grid: MountainGrid


func before_each() -> void:
	_rules = MountainRules.new()
	_rules.columns = 8
	_rules.rows = 40
	# Everything from column 1 on is heavy.
	_rules.heavy_per_mille = 1000
	_rules.heavy_first_column = 1
	_grid = MountainGrid.new(_rules)


func test_hits_add_up_until_it_breaks_into_normal_junk() -> void:
	var id: int = _top_of(1)
	assert_true(_grid.is_heavy(id))
	assert_true(ThingLook.kind_of(_grid, id).heavy)
	for i: int in _rules.heavy_hits - 1:
		assert_false(_grid.crack(id, 1), "not yet")
	assert_almost_eq(_grid.crack_share(id), (_rules.heavy_hits - 1.0) / _rules.heavy_hits, 0.001)
	assert_true(_grid.crack(id, 1), "the last crack breaks it")
	assert_false(_grid.is_heavy(id), "junk now: anyone takes it")
	assert_true(_grid.broken.has(id))
	assert_false(ThingLook.kind_of(_grid, id).heavy, "drawn and pressed as normal junk")
	assert_true(ThingLook.big_kind_of(_grid, id).heavy, "it was a big thing")
	assert_false(_grid.cracks.has(id))
	assert_false(_grid.crack(id, 5), "a broken thing does not crack again")


func test_a_strong_hit_breaks_it_in_a_few() -> void:
	var id: int = _top_of(2)
	var hits: int = 0
	while not _grid.crack(id, 4):
		hits += 1
	assert_eq(hits + 1, ceili(_rules.heavy_hits / 4.0))


func test_light_things_do_not_crack() -> void:
	var id: int = _top_of(0)
	assert_false(_grid.is_heavy(id))
	assert_false(_grid.crack(id, 100))
	assert_true(_grid.cracks.is_empty())
	assert_true(_grid.broken.is_empty())


func test_the_clock_takes_more_cracks() -> void:
	_rules.clock_column = 3
	_grid = MountainGrid.new(_rules)
	var clock: int = _grid.clock_id
	assert_false(_grid.crack(clock, _rules.heavy_hits), "a big thing would break here")
	assert_true(_grid.crack(clock, _rules.clock_hits - _rules.heavy_hits))
	assert_eq(ThingLook.kind_of(_grid, clock).id, &"clock", "still the clock")


func test_a_long_fall_cracks_a_big_thing() -> void:
	# Dig away the front columns: the first tall one stands as a cliff, and what slides off it
	# falls far.
	_rules.columns = 30
	_grid = MountainGrid.new(_rules)
	var cliff: int = 0
	while _grid.height(cliff) <= _rules.fall_crack_rows + 2 * _rules.max_step:
		cliff += 1
	for column: int in cliff:
		while _grid.height(column) > _grid.floor_row(column):
			assert_true(_grid.remove(Vector2i(column, _grid.height(column) - 1)))
	var fell: Dictionary[int, int] = {}
	for wave: int in 500:
		if _grid.is_settled():
			break
		_grid.settle_step()
		fell.merge(_grid.fell_cracked)
	assert_false(fell.is_empty(), "something fell far")
	for id: int in fell:
		assert_true(_grid.cracks.has(id) or _grid.broken.has(id), "it cracked")


func test_cracks_and_breaks_survive_saving() -> void:
	var cracked: int = _top_of(1)
	var broke: int = _top_of(2)
	_grid.crack(cracked, 5)
	_grid.crack(broke, _rules.heavy_hits)
	var again: MountainGrid = MountainGrid.new(_rules)
	assert_true(again.load_save(_grid.to_save()))
	assert_eq(again.cracks, _grid.cracks)
	assert_eq(again.broken, _grid.broken)
	assert_true(again.is_heavy(cracked))
	assert_false(again.is_heavy(broke))


func test_a_save_from_before_cracks_loads_with_none() -> void:
	_grid.crack(_top_of(1), 5)
	var old: Dictionary = _grid.to_save()
	for key: String in ["crack_ids", "crack_hits", "broken"]:
		old.erase(key)
	var again: MountainGrid = MountainGrid.new(_rules)
	assert_true(again.load_save(old))
	assert_true(again.cracks.is_empty())
	assert_true(again.broken.is_empty())


func test_crack_lines_grow_with_the_cracks() -> void:
	assert_eq(CrackMarks.lines_for(0.0), 0)
	assert_eq(CrackMarks.lines_for(0.01), 1, "the first hit shows")
	assert_eq(CrackMarks.lines_for(0.99), CrackMarks.LINES)
	var few: Array[Vector2i] = CrackMarks.pixels_of(_grid, Vector2i(2, 3), 1)
	var many: Array[Vector2i] = CrackMarks.pixels_of(_grid, Vector2i(2, 3), CrackMarks.LINES)
	assert_gt(many.size(), few.size())
	assert_eq(few, CrackMarks.pixels_of(_grid, Vector2i(2, 3), 1), "the same lines every frame")


func _top_of(column: int) -> int:
	return _grid.id_at(Vector2i(column, _grid.height(column) - 1))


## Spec 08b §5 (#181): every fist level cracks more; with the top fist a big thing takes 3 punches.
func test_every_fist_level_adds_a_crack_and_the_top_fist_needs_three_punches() -> void:
	var rules: MountainRules = Main.RULES
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	var mountain: Mountain = autofree(Mountain.new(rules))
	var debris: Debris = autofree(Debris.new(0.0, 0.0))
	var hands: Hands = autofree(Hands.new(mountain, gear, debris, Main.CREW))
	assert_eq(hands.cracks(), rules.hand_cracks, "bare hands")
	var last: int = hands.cracks()
	var bought: Dictionary = {}
	for node: String in ["strong_fist", "giant_fist", "small_quake", "quake_fist"]:
		for level: int in (
			Main.TREE.nodes.filter(func(n: SkillNode) -> bool: return n.id == node)[0].prices.size()
		):
			bought[node] = level + 1
			gear.tree.load_save(bought)
			assert_eq(hands.cracks(), last + 1, "%s %d" % [node, level + 1])
			last = hands.cracks()
	assert_eq(ceili(float(rules.heavy_hits) / last), 3, "punches with the top fist")


## Before #181 a big thing took 12 hits: what was half broken then is half broken now.
func test_cracks_of_an_older_save_count_for_as_much_as_they_did() -> void:
	var id: int = _top_of(1)
	_grid.crack(id, 1)
	var old: Dictionary = _grid.to_save()
	old.erase("heavy_hits")
	old["crack_hits"] = PackedInt32Array([6])
	var again: MountainGrid = MountainGrid.new(_rules)
	assert_true(again.load_save(old))
	assert_almost_eq(again.crack_share(id), 0.5, 0.001)
	var twice: MountainGrid = MountainGrid.new(_rules)
	assert_true(twice.load_save(again.to_save()))
	assert_eq(twice.cracks, again.cracks, "converted once only")
