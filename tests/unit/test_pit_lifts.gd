extends GutTest
## Spec 06 §5 (#90): the lift in the shaft. Once the tree has one, the builders hang it in a well
## next to the ladders with a stop at every level, and a new stop for every new level. It fetches
## what waits at a stop, carries at most its platform's load per trip up and tips it out at the top;
## bears ride it. A second lift, a faster winch and a bigger platform come from the tree.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05

var _gear: Upgrades
var _pit: Pit
var _lifts: Lifts
var _rules: PitRules = preload("res://data/pit_rules.tres")


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	_pit = Pit.new(_rules, MOUNTAIN, _gear)
	_lifts = Lifts.new(_pit)


func test_no_lift_until_the_tree_has_one_then_the_builders_put_it_up() -> void:
	_set_tree({"level_1": 1, "level_2": 1})
	_run(1.0)
	assert_eq(_lifts.all.size(), 0, "no lift bought")
	assert_false(_lifts.reaches(0))
	_set_tree({"level_1": 1, "level_2": 1, "lift": 1})
	_run(STEP)
	assert_eq(_lifts.all.size(), 1)
	var lift: Lift = _lifts.all[0]
	assert_eq(lift.build, Pit.Build.PUTTING_UP)
	assert_true(_lifts.needs_builders(), "the builders put it up")
	assert_false(_lifts.reaches(1), "it does not run yet")
	_run(_rules.lift_build_seconds)
	assert_eq(lift.build, Pit.Build.UP)
	assert_eq(lift.stops, 3, "a stop at the ground and at both levels")
	assert_true(_lifts.reaches(2))
	assert_false(_lifts.needs_builders())
	assert_lt(_lifts.left(0), _pit.shaft_left(), "its well is left of the ladders")
	assert_eq(_lifts.left(0) + _rules.lift_width, _pit.shaft_left(), "right next to them")


func test_a_new_level_gets_a_new_stop() -> void:
	_set_tree({"level_1": 1, "lift": 1})
	_run(_rules.lift_build_seconds + STEP)
	var lift: Lift = _lifts.all[0]
	assert_eq(lift.stops, 2)
	_set_tree({"level_1": 1, "level_2": 1, "lift": 1})
	_run(STEP)
	assert_false(_lifts.reaches(2), "the stop is not there yet")
	assert_true(_lifts.needs_builders(), "the builders put up the stop")
	_run(_rules.stop_build_seconds)
	assert_eq(lift.stops, 3)
	assert_true(_lifts.reaches(2))
	assert_false(_lifts.needs_builders())


func test_the_lift_fetches_a_pile_trip_by_trip_and_tips_it_out_at_the_top() -> void:
	_standing_lift()
	var count: int = _lifts.load_limit() + 12
	var things: Array = range(count)
	_lifts.drop(2, things)
	assert_eq(_lifts.waiting_at(2), count)
	var unloaded: Array = []
	var most_on_board: int = 0
	var lift: Lift = _lifts.all[0]
	for i: int in roundi(60.0 / STEP):
		_lifts.tick(STEP)
		most_on_board = maxi(most_on_board, lift.load.size())
		unloaded.append_array(_lifts.take_unloaded())
		if unloaded.size() == count:
			break
	assert_eq(unloaded.size(), count, "all of it came up")
	assert_eq(most_on_board, _lifts.load_limit(), "a full platform per trip, never more")
	assert_eq(_lifts.waiting_at(2), 0)
	for i: int in unloaded.size():
		assert_eq(unloaded[i], [i, 0], "in the order it was dropped, from lift 0")


func test_a_trip_takes_as_long_as_the_way_at_the_lift_speed() -> void:
	_standing_lift()
	_lifts.drop(2, [1])
	var lift: Lift = _lifts.all[0]
	_lifts.tick(STEP)
	assert_eq(lift.target, 2, "it goes for the pile")
	var way: float = 2.0 * _pit.spacing()
	_run(way / _lifts.speed() - 2.0 * STEP)
	assert_true(lift.load.is_empty(), "not there yet")
	_run(3.0 * STEP)
	assert_eq(lift.load, [1], "there, and loaded")
	assert_almost_eq(_lifts.floor_y(lift), _pit.level_y(2), 0.01)


func test_bigger_platform_and_faster_winch_come_from_the_tree() -> void:
	_standing_lift()
	var load: int = _lifts.load_limit()
	var speed: float = _lifts.speed()
	assert_eq(load, _rules.lift_load)
	_set_tree({"level_1": 1, "level_2": 1, "lift": 1, "big_platform": 1, "fast_lift": 1})
	assert_gt(_lifts.load_limit(), roundi(load * 1.2), "a bigger platform")
	assert_almost_eq(_lifts.speed(), speed * 2.0, 0.01)


func test_a_second_lift_hangs_left_of_the_first_and_fetches_another_pile() -> void:
	_set_tree({"level_1": 1, "level_2": 1, "lift": 2})
	_run(_rules.lift_build_seconds + STEP)
	assert_eq(_lifts.all.size(), 2)
	assert_eq(_lifts.all[1].spot, 1)
	assert_eq(_lifts.left(1) + _rules.lift_width, _lifts.left(0))
	_lifts.drop(1, range(5))
	_lifts.drop(2, range(5, 15))
	_lifts.tick(STEP)
	var targets: Array = [_lifts.all[0].target, _lifts.all[1].target]
	targets.sort()
	assert_eq(targets, [1, 2], "one lift for each pile")


func test_a_rider_waits_for_the_lift_rides_it_and_steps_off_where_it_goes() -> void:
	_standing_lift()
	var bear: int = 77
	_lifts.call_lift(bear, 0, 2)
	_lifts.tick(STEP)
	var lift: Lift = _lifts.lift_of(bear)
	assert_not_null(lift, "the lift stood at the top and took it on")
	assert_eq(_lifts.got_off(bear), -1)
	var off: int = -1
	var deepest: float = 0.0
	for i: int in roundi(30.0 / STEP):
		_lifts.tick(STEP)
		deepest = maxf(deepest, lift.at)
		off = _lifts.got_off(bear)
		if off >= 0:
			break
	assert_eq(off, 2, "it stepped off on level 2")
	assert_eq(deepest, 2.0, "and went no deeper")
	assert_null(_lifts.lift_of(bear))
	assert_eq(_lifts.got_off(bear), -1, "told once")


func test_only_as_many_riders_as_fit_get_on() -> void:
	_standing_lift()
	_lifts.call_lift(1, 0, 1)
	_lifts.call_lift(2, 0, 2)
	_lifts.tick(STEP)
	assert_eq(_lifts.all[0].riders.size(), _rules.lift_riders)
	assert_null(_lifts.lift_of(2), "the second waits for the next trip")


func test_the_lifts_and_their_loads_are_saved() -> void:
	_set_tree({"level_1": 1, "level_2": 1, "lift": 2})
	_run(_rules.lift_build_seconds + STEP)
	_lifts.drop(2, range(20))
	_lifts.drop(1, [100, 101])
	_run(1.3)
	var to_id: Callable = func(thing: Variant) -> int: return thing
	var saved: Dictionary = _lifts.to_save(to_id)
	var loaded: Lifts = Lifts.new(_pit)
	loaded.load_save(saved, func(id: int) -> Variant: return id)
	assert_eq(loaded.all.size(), 2)
	for i: int in 2:
		var lift: Lift = _lifts.all[i]
		var again: Lift = loaded.all[i]
		assert_eq(again.spot, lift.spot)
		assert_eq(again.build, lift.build)
		assert_eq(again.stops, lift.stops)
		assert_eq(again.target, lift.target)
		assert_almost_eq(again.at, lift.at, 0.0001)
		assert_almost_eq(again.wait, lift.wait, 0.0001)
		assert_eq(again.load, lift.load, "what is on the platform")
	assert_eq(loaded.piles, _lifts.piles, "what waits at the stops")
	assert_eq(loaded.to_save(to_id), saved)


## The tree with these nodes standing.
## Spec 08 §4 (#145): the lift keeps its load while there is no room at the top, and a stop takes no
## more than may wait there.
func test_a_lift_waits_loaded_at_the_top_until_there_is_room() -> void:
	_standing_lift()
	_lifts.top_full = true
	_lifts.drop(2, range(_rules.waiting_most - 1))
	assert_true(_lifts.takes(2))
	_lifts.drop(2, [-1])
	assert_false(_lifts.takes(2), "the stop is full")
	assert_false(_lifts.takes(3), "no stop there")
	_run(60.0)
	var lift: Lift = _lifts.all[0]
	assert_eq(_lifts.take_unloaded().size(), 0, "no room at the top")
	assert_eq(lift.load.size(), _lifts.load_limit(), "it keeps one load")
	assert_eq(lift.target, 0, "and stays at the top")
	_lifts.top_full = false
	_run(2.0)
	assert_eq(_lifts.take_unloaded().size(), _lifts.load_limit(), "now it tips it out")


## #240: a belt along the depth keeps dripping onto the stop where the loaded lift stands.
func test_a_loaded_lift_does_not_stay_for_what_trickles_in() -> void:
	_standing_lift()
	_lifts.drop(1, range(3))
	var lift: Lift = _lifts.all[0]
	var seconds: float = 0.0
	var next: int = 100
	while _lifts.lifted == 0 and seconds < 20.0:
		_lifts.tick(STEP)
		seconds += STEP
		# One thing every 0.2 s, faster than the lift stands at its stop.
		if roundi(seconds / STEP) % 4 == 0:
			_lifts.drop(1, [next])
			next += 1
	assert_gt(_lifts.lifted, 0, "it never came up: %d on board" % lift.load.size())
	assert_lt(seconds, 6.0, "%.1f s" % seconds)


func _set_tree(levels: Dictionary) -> void:
	GearKit.give(_gear, levels)


## Two open levels and one lift standing at the top.
func _standing_lift() -> void:
	_set_tree({"level_1": 1, "level_2": 1, "lift": 1})
	_run(_rules.lift_build_seconds + STEP)
	assert_eq(_lifts.all[0].build, Pit.Build.UP)


func _run(seconds: float) -> void:
	for i: int in ceili(seconds / STEP - 0.001):
		_lifts.tick(STEP)
