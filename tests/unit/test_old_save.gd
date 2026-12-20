extends GutTest
## Spec 06 §11 (#98): a save from before the pit (a 400 x 120 mountain, no pit) becomes one of the
## big world: the old mountain as it was dug stands in the big one, every old thing keeps its cell,
## and what was removed still counts.

const RULES: MountainRules = preload("res://data/mountain_rules.tres")
const OLD_COLUMNS: int = 400
const DUG: int = 900

var _old: MountainGrid
## What was taken out of the old mountain, by old id.
var _taken: PackedInt32Array = []
var _saved: Dictionary
var _big: MountainGrid


func before_all() -> void:
	var old_rules: MountainRules = RULES.duplicate()
	old_rules.columns = OLD_COLUMNS
	old_rules.rows = OldSave.ROWS
	old_rules.pit_rows = 0
	_old = MountainGrid.new(old_rules)
	# Shaped as the old game shaped it.
	var first: PackedInt32Array = OldSave.first_heights(OLD_COLUMNS, RULES)
	var kept: PackedInt32Array = []
	kept.resize(old_rules.apron)
	kept.append_array(first)
	var none: PackedInt32Array = []
	none.resize(kept.size())
	assert_true(_old.load_save({"kept": kept, "tail_sizes": none, "tails": PackedInt32Array()}))
	_old.clock_id = _old.id_at(Vector2i(RULES.clock_column, first[RULES.clock_column] - 1))
	# Dig at the face like the old crew, and let the sides slide.
	while _taken.size() < DUG:
		var at: Vector2i = Vector2i(_old.face(_taken.size() % 3), _taken.size() % 3)
		var id: int = _old.id_at(at)
		if _old.remove(at):
			_taken.append(id)
		while not _old.is_settled():
			_old.settle_step()
	var heights: PackedInt32Array = []
	var ids: PackedInt32Array = []
	for column: int in range(-old_rules.apron, OLD_COLUMNS):
		heights.append(_old.stack_of(column).size())
		ids.append_array(_old.stack_of(column))
	_saved = {
		"mountain":
		{
			"heights": heights,
			"ids": ids,
			"removed": _old.removed_count,
			"unsettled": PackedInt32Array(),
			"find_ids": PackedInt32Array([_old.id_at(Vector2i(40, 20))]),
			"find_kinds": PackedStringArray(["shoe"]),
		},
		"loose": {"ids": _taken.slice(0, 10)},
		"loads": [_taken.slice(10, 13), PackedInt32Array()],
		"truck_loads": [_taken.slice(13, 20)],
		"stock": {"arrived": 500, "diamonds": 7},
	}
	_big = MountainGrid.new(RULES)
	assert_true(
		_big.load_save(OldSave.converted(_saved, _big)["mountain"]), "the big grid takes it"
	)


func test_only_a_save_from_before_the_pit_is_old() -> void:
	assert_true(OldSave.is_old(_saved))
	assert_false(OldSave.is_old({}))
	assert_false(OldSave.is_old({"mountain": MountainGrid.new(_old.rules).to_save()}))
	var today: Dictionary = {"mountain": {"kept": PackedInt32Array()}, "stock": {}}
	assert_eq_deep(OldSave.converted(today, _big), today)


func test_every_old_thing_lies_in_its_old_cell_of_the_big_mountain() -> void:
	for column: int in range(-RULES.apron, OLD_COLUMNS):
		for row: int in range(0, _old.height(column)):
			var at: Vector2i = Vector2i(column, row)
			assert_eq(_big.id_at(at), OldSave.new_id(_old.id_at(at), OLD_COLUMNS, RULES))
			if _big.id_at(at) != OldSave.new_id(_old.id_at(at), OLD_COLUMNS, RULES):
				return


func test_an_old_thing_looks_as_it_did_where_it_first_lay() -> void:
	for id: int in [0, 5, 401, 20 * OLD_COLUMNS + 37, _taken[0]]:
		assert_eq(_big.origin(OldSave.new_id(id, OLD_COLUMNS, RULES)), _old.origin(id))
	assert_eq(OldSave.new_id(-1, OLD_COLUMNS, RULES), -1)
	assert_eq(OldSave.new_id(OLD_COLUMNS * OldSave.ROWS, OLD_COLUMNS, RULES), -1)


func test_the_dug_front_stands_and_the_pit_under_it_is_untouched() -> void:
	# In front the old mountain stood lower than its 120 rows, as the big one does.
	assert_lt(_old.height(40), OldSave.ROWS)
	for column: int in range(-RULES.apron, 40):
		assert_eq(_big.height(column), _old.height(column))
	assert_eq(_big.height(100), MountainGrid.new(RULES).height(100), "taller than 120 behind")
	assert_gt(_big.height(100), OldSave.ROWS)
	for column: int in [0, 30, 399, 400, 1799]:
		assert_eq(_big.id_at(Vector2i(column, -RULES.pit_rows)), column, "the pit's bottom")
		assert_eq(_big.id_at(Vector2i(column, -1)), (RULES.pit_rows - 1) * RULES.columns + column)


func test_behind_the_old_mountain_the_big_one_is_untouched() -> void:
	var fresh: MountainGrid = MountainGrid.new(RULES)
	for column: int in [200, 380, 399, 400, 1000, 1799]:
		assert_eq(_big.height(column), fresh.height(column))
		var top: Vector2i = Vector2i(column, _big.height(column) - 1)
		assert_eq(_big.id_at(top), fresh.id_at(top))


func test_what_was_removed_still_counts() -> void:
	assert_eq(_big.removed_count, DUG)
	assert_eq(_big.count(), _big.total - DUG, "exactly what was dug is missing")
	# Where the old front first stood taller than the big one, those things count too.
	var fresh: MountainGrid = MountainGrid.new(RULES)
	var taller: int = 0
	var first: PackedInt32Array = OldSave.first_heights(OLD_COLUMNS, RULES)
	for column: int in OLD_COLUMNS:
		taller += maxi(0, first[column] - fresh.height(column))
	assert_gt(taller, 0, "the old front is a little different from the big one's")
	assert_eq(_big.total, fresh.total + taller)
	var again: MountainGrid = MountainGrid.new(RULES)
	assert_true(again.load_save(_big.to_save()))
	assert_eq(again.total, _big.total, "and keeps counting after saving")
	# Things only ever move a few columns, so the old mountain's columns are where to look.
	var in_there: Dictionary[int, bool] = {}
	for column: int in range(-RULES.apron, OLD_COLUMNS + 20):
		for id: int in _big.stack_of(column):
			in_there[id] = true
	for id: int in _taken:
		assert_false(in_there.has(OldSave.new_id(id, OLD_COLUMNS, RULES)), "removed, not in there")


func test_what_lies_around_is_carried_and_the_find_get_their_new_ids() -> void:
	# Only the ids outside the mountain are looked at here, so the grid need not be untouched.
	var now: Dictionary = OldSave.converted(_saved, _big)
	var moved: Callable = func(id: int) -> int: return OldSave.new_id(id, OLD_COLUMNS, RULES)
	assert_eq_deep(Array(now["loose"]["ids"]), Array(_taken.slice(0, 10)).map(moved))
	assert_eq_deep(Array(now["loads"][0]), Array(_taken.slice(10, 13)).map(moved))
	assert_eq_deep(Array(now["truck_loads"][0]), Array(_taken.slice(13, 20)).map(moved))
	assert_eq_deep(now["stock"], _saved["stock"])
	var find: int = moved.call(_old.id_at(Vector2i(40, 20)))
	assert_eq(_big.finds.get(find), &"shoe")
	assert_eq(_big.id_at(Vector2i(40, 20)), find, "the find waits where it was")
	assert_eq(_saved["loose"]["ids"], _taken.slice(0, 10), "the old save itself is unchanged")


func test_the_grandfather_clock_stays_the_clock() -> void:
	assert_eq(_big.clock_id, OldSave.new_id(_old.clock_id, OLD_COLUMNS, RULES))
	# The digging here took it out, as the old crew could have: it still is the clock out there.
	assert_has(_taken, _old.clock_id)
	var saved: Dictionary = {"mountain": _saved["mountain"].duplicate()}
	var first: PackedInt32Array = OldSave.first_heights(OLD_COLUMNS, RULES)
	var heights: PackedInt32Array = []
	var ids: PackedInt32Array = []
	for column: int in range(-RULES.apron, OLD_COLUMNS):
		var tall: int = first[column] if column >= 0 else 0
		heights.append(tall)
		ids.append_array(range(column, column + tall * OLD_COLUMNS, OLD_COLUMNS))
	saved["mountain"]["heights"] = heights
	saved["mountain"]["ids"] = ids
	saved["mountain"]["removed"] = 0
	var big: MountainGrid = MountainGrid.new(RULES)
	assert_true(big.load_save(OldSave.converted(saved, big)["mountain"]))
	var top: Vector2i = Vector2i(RULES.clock_column, first[RULES.clock_column] - 1)
	assert_true(big.is_clock(big.id_at(top)), "an old clock still standing stands in its cell")
	assert_eq(big.count(), big.total, "and an untouched old mountain is all there")
	assert_eq(MountainGrid.new(RULES).clock_id, MountainGrid.new(RULES).to_save()["clock"])


func test_an_old_mountain_that_does_not_add_up_is_left_alone() -> void:
	var broken: Dictionary = _saved.duplicate(true)
	broken["mountain"]["ids"] = PackedInt32Array([1, 2, 3])
	assert_eq_deep(OldSave.converted(broken, _big), broken)


## Spec 08b §5 (#181): the Quake fist's first part became a node of era 2. Who had it keeps all of it.
func test_a_save_with_the_old_quake_fist_gets_the_first_one_too() -> void:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	var old: Dictionary = {"strong_fist": 3, "giant_fist": 2, "aftershock": 1, "workshop": 1}
	old.merge({"factory": 1, "quake_fist": 1})
	gear.load_save({"tree": old})
	assert_true(gear.tree.is_bought(&"small_quake"))
	assert_eq(gear.tree.level(&"quake_fist"), 1)
	old.erase("quake_fist")
	gear.load_save({"tree": old})
	assert_false(gear.tree.is_bought(&"small_quake"), "who had none buys it")
