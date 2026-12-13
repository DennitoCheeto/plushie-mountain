extends GutTest
## Spec 08 §4 (#144): who did what, in all, in the last minute and per head (`WorkLog`).

const LOOSE: WorkLog.List = WorkLog.List.LOOSE
const CARRIED: WorkLog.List = WorkLog.List.CARRIED

var _work: WorkLog
var _lifts: Lifts
var _belts: Belts


func before_each() -> void:
	_work = WorkLog.new()
	var pit: Pit = Pit.new(Main.PIT, Main.RULES, Upgrades.new(Main.SHOP, Main.TREE))
	_lifts = Lifts.new(pit)
	_belts = Belts.new(pit, _lifts, MountainGrid.new(Main.RULES), 0.0)


func _wait(seconds: float, step: float = 0.1) -> void:
	for i: int in roundi(seconds / step):
		_work.tick(step, _lifts, _belts)


func test_the_lists_count_apart_and_the_total_is_everyone_together() -> void:
	_work.add(LOOSE, &"smasher", 3)
	_work.add(LOOSE, &"smasher")
	_work.add(LOOSE, &"fist", 2)
	_work.add(CARRIED, &"smasher", 7)
	assert_eq(_work.total(LOOSE, &"smasher"), 4)
	assert_eq(_work.total(CARRIED, &"smasher"), 7)
	assert_eq(_work.total(LOOSE, &"golem"), 0)
	assert_eq(_work.all_total(LOOSE), 6)


func test_the_last_minute_forgets_what_is_older() -> void:
	_work.add(LOOSE, &"smasher", 10)
	_wait(30.0)
	assert_eq(_work.last_minute(LOOSE, &"smasher"), 10, "less than a minute ago")
	_work.add(LOOSE, &"smasher", 5)
	_wait(32.0)
	assert_eq(_work.last_minute(LOOSE, &"smasher"), 5, "the first ten are over a minute old")
	assert_eq(_work.all_last_minute(LOOSE), 5)
	_wait(30.0)
	assert_eq(_work.last_minute(LOOSE, &"smasher"), 0)
	assert_eq(_work.total(LOOSE, &"smasher"), 15, "the total stays")


func test_one_long_frame_passes_as_much_time_as_many_short_ones() -> void:
	_work.add(LOOSE, &"smasher", 10)
	_wait(62.0, 62.0)
	assert_eq(_work.last_minute(LOOSE, &"smasher"), 0)


func test_the_best_is_who_did_the_most_per_head() -> void:
	_work.add(LOOSE, &"smasher", 1200)
	var have: Dictionary[StringName, int] = {&"smasher": 40, &"golem": 3}
	assert_eq(_work.best(LOOSE, have), &"", "nobody to compare with")
	_work.add(LOOSE, &"golem", 400)
	_work.add(LOOSE, &"fist", 9000)
	assert_almost_eq(_work.each(LOOSE, &"smasher", 40), 30.0, 0.001)
	assert_almost_eq(_work.each(LOOSE, &"golem", 3), 133.33, 0.01)
	assert_eq(_work.best(LOOSE, have), &"golem", "per head, and your fist is no head")
	assert_eq(_work.each(LOOSE, &"golem", 0), 0.0, "the last one was sent away")


func test_the_machines_own_counts_are_taken_over_once() -> void:
	_lifts.lifted = 5
	_belts.brought = 4
	_belts.brought_along = 3
	_belts.pumped = 2
	_wait(1.0)
	assert_eq(_work.total(CARRIED, &"lift"), 5)
	assert_eq(_work.total(CARRIED, &"belt"), 4)
	assert_eq(_work.total(CARRIED, &"level_belt"), 3)
	assert_eq(_work.total(CARRIED, &"pipe"), 2)
	_lifts.lifted = 8
	_wait(1.0)
	assert_eq(_work.total(CARRIED, &"lift"), 8, "only what is new")


func test_saved_totals_come_back_and_the_last_minute_starts_again() -> void:
	_work.add(LOOSE, &"smasher", 12)
	_work.add(CARRIED, &"truck", 34)
	var again: WorkLog = WorkLog.new()
	again.load_save(_work.to_save())
	assert_eq_deep(again.to_save(), _work.to_save())
	assert_eq(again.total(LOOSE, &"smasher"), 12)
	assert_eq(again.total(CARRIED, &"truck"), 34)
	assert_eq(again.last_minute(LOOSE, &"smasher"), 0)
	# The machines start at 0 again; their saved totals go on from there.
	_lifts.lifted = 2
	again.add(CARRIED, &"lift", 10)
	again.tick(0.1, _lifts, _belts)
	assert_eq(again.total(CARRIED, &"lift"), 12)


func test_a_broken_or_older_save_starts_from_nothing() -> void:
	for broken: Dictionary in [
		{}, {"loose": 3}, {"loose": {"smasher": "many", "golem": -4, "ufo": 9}}
	]:
		_work.load_save(broken)
		assert_eq(_work.all_total(LOOSE), 0, str(broken))
		assert_eq_deep(_work.to_save(), {"loose": {}, "carried": {}})


func test_whole_numbers_are_written_with_commas() -> void:
	assert_eq(Short.full(0), "0")
	assert_eq(Short.full(999), "999")
	assert_eq(Short.full(1000), "1,000")
	assert_eq(Short.full(2_023_170), "2,023,170")
	assert_eq(Short.full(-12_345), "-12,345")
