extends GutTest
## Spec 06 §5 (#91): the conveyor belts. Once the tree has one, the builders lay a belt from the top
## of the shaft to the press; what is left at its start rides home on its own, at most so many things
## a second, and what does not fit waits in a growing pile. A second belt, faster belts, belts along
## the levels (era 3, put up where haulers work, lengthened as the face moves on, taken down when
## unused) and longer ones come from the tree.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const STEP: float = 0.05
## The press, a short way from the shaft so that a belt is laid quickly.
const PRESS_X: float = -1000.0

var _gear: Upgrades
var _pit: Pit
var _lifts: Lifts
var _grid: MountainGrid
var _belts: Belts
var _rules: PitRules = preload("res://data/pit_rules.tres")


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	_pit = Pit.new(_rules, MOUNTAIN, _gear)
	_lifts = Lifts.new(_pit)
	_grid = MountainGrid.new(MOUNTAIN)
	_belts = Belts.new(_pit, _lifts, _grid, PRESS_X)
	# These tests measure how a belt carries: flat out, not fitted to the crew (test_belts_fit).
	_pit.rules = _rules.duplicate()
	_pit.rules.belt_fits = false


func test_no_belt_until_the_tree_has_one_then_the_builders_lay_it_to_the_press() -> void:
	_set_tree({"level_1": 1, "lift": 1})
	_run(1.0)
	assert_eq(_belts.all.size(), 0, "no belt bought")
	assert_false(_belts.home_running())
	_set_tree({"level_1": 1, "lift": 1, "belt": 1})
	_run(STEP)
	assert_eq(_belts.all.size(), 1)
	var belt: Belt = _belts.all[0]
	assert_true(belt.home)
	assert_eq(belt.right, _belts.home_x(), "it starts at the top of the shaft")
	assert_lt(_belts.home_x(), _lifts.left(_rules.lift_spots - 1), "left of every lift well")
	assert_true(_belts.needs_builders(), "the builders lay it")
	assert_false(_belts.home_running(), "it does not run yet")
	var sites: Array[Vector2] = _belts.sites()
	assert_eq(sites.size(), 1)
	assert_between(belt.left, sites[0].x, sites[0].x + sites[0].y, "the builders work at its end")
	var way: float = _belts.home_x() - PRESS_X
	_run(way / _rules.belt_lay_speed - 2.0 * STEP)
	assert_false(_belts.home_running(), "laid piece by piece towards the press")
	assert_lt(belt.left, _belts.home_x() - way * 0.9)
	_run(3.0 * STEP)
	assert_true(_belts.home_running(), "it reached the press")
	assert_eq(belt.left, PRESS_X)
	assert_false(_belts.needs_builders())


func test_what_is_left_at_the_start_rides_to_the_press_in_order_as_fast_as_the_belt_runs() -> void:
	_home_belt()
	_belts.drop_home([1, 2, 3])
	var arrived: Array = []
	var seconds: float = 0.0
	while arrived.size() < 3 and seconds < 120.0:
		_belts.tick(STEP)
		seconds += STEP
		arrived.append_array(_belts.take_arrived())
	assert_eq(arrived, [1, 2, 3], "all of it, in the order it was left")
	var trip: float = (_belts.home_x() - PRESS_X) / _belts.speed()
	var spacing: float = _rules.belt_gap / _belts.speed()
	assert_almost_eq(seconds, trip + 2.0 * spacing, 3.0 * STEP, "the ride and two gaps")


func test_a_full_belt_carries_its_limit_and_the_rest_waits_in_a_growing_pile() -> void:
	_home_belt()
	assert_almost_eq(_belts.per_second(), _rules.belt_speed / _rules.belt_gap, 0.001)
	var arrived: int = 0
	var most_waiting: int = 0
	var last_waiting: int = 0
	var thing: int = 0
	# Twice as many things a second as it can carry.
	var every: int = maxi(1, floori(1.0 / (2.0 * _belts.per_second()) / STEP))
	var seconds: float = 60.0
	for i: int in roundi(seconds / STEP):
		if i % every == 0:
			_belts.drop_home([thing])
			thing += 1
		_belts.tick(STEP)
		arrived += _belts.take_arrived().size()
		last_waiting = _belts.home_pile.size()
		most_waiting = maxi(most_waiting, last_waiting)
	var trip: float = (_belts.home_x() - PRESS_X) / _belts.speed()
	var most: float = (seconds - trip) * _belts.speed() / _rules.belt_gap
	assert_between(float(arrived), most * 0.85, most + 1.0, "it carries its limit, never more")
	assert_gt(last_waiting, 30, "a growing pile at its start")
	assert_eq(last_waiting, most_waiting, "it only grows")
	for belt: Belt in _belts.all:
		var spots: PackedFloat32Array = belt.spots()
		for i: int in range(1, spots.size()):
			assert_gte(spots[i] - spots[i - 1], _rules.belt_gap - 0.001, "never closer than a gap")


func test_a_belt_that_cannot_unload_stops_and_the_things_close_up() -> void:
	var belt: Belt = Belt.new()
	belt.build = Pit.Build.UP
	belt.right = 300.0
	var pile: Array = [1, 2, 3, 4]
	for i: int in 400:
		assert_eq(belt.advance(2.0, 30.0, false, pile), [], "nothing comes off")
	assert_eq(belt.things(), [1, 2, 3, 4])
	assert_eq(belt.spots(), PackedFloat32Array([0.0, 30.0, 60.0, 90.0]), "closed up at its end")
	assert_eq(belt.advance(2.0, 30.0, true, pile), [1], "the first comes off once it can")


func test_a_second_belt_and_faster_belts_carry_more() -> void:
	_home_belt()
	var rate: float = _belts.per_second()
	_set_tree({"level_1": 1, "lift": 1, "belt": 2, "fast_belt": 1})
	assert_almost_eq(_belts.per_second(), rate * 1.5, 0.001, "faster")
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	assert_eq(_belts.all.size(), 2)
	assert_not_null(_belts.home_belt(1), "a second belt beside the first")
	assert_eq(_belts.home_belt(1).right, _belts.home_x())
	_belts.drop_home(range(40))
	_run(STEP * 3.0)
	assert_gt(_belts.home_belt(0).count(), 0, "both take from the pile at their start")
	assert_gt(_belts.home_belt(1).count(), 0)


func test_era_three_puts_a_belt_where_haulers_work_and_lengthens_it_as_the_face_moves_on() -> void:
	_home_belt()
	_set_tree({"level_1": 1, "lift": 1, "belt": 1, "level_belts": 1})
	_run(_rules.lift_build_seconds + STEP)
	assert_true(_lifts.reaches(1))
	_work(1, 2.0)
	assert_null(_belts.level_belt(1), "the face is right by the shaft: no belt yet")
	var face: int = _dig(1, 12)
	_work(1, STEP)
	var belt: Belt = _belts.level_belt(1)
	assert_not_null(belt, "the haulers work far from the shaft now")
	assert_eq(belt.left, _lifts.drop_x(), "from the lift stop")
	assert_true(_belts.needs_builders())
	assert_eq(_belts.sites()[0].x + _belts.sites()[0].y, _pit.shaft_right(), "built from the shaft")
	_work(1, 10.0)
	assert_true(belt.is_running())
	var end: float = _pit.face_x(_grid, 1) - _rules.belt_face_gap
	assert_almost_eq(belt.right, end, 0.01, "to a little before the face")
	assert_false(_belts.needs_builders())
	# The face moves on: the builders follow it, at most as far as the belt reaches.
	_dig(1, face + 120)
	_work(1, STEP)
	assert_true(_belts.needs_builders(), "they lengthen it")
	_work(1, 30.0)
	assert_almost_eq(belt.length(), _belts.reach(), 0.01, "as far as it reaches")
	_set_tree({"level_1": 1, "lift": 1, "belt": 1, "level_belts": 1, "long_belts": 1})
	assert_gt(_belts.reach(), _rules.belt_reach, "longer belts")
	_dig(1, face + 250)
	_work(1, (_belts.reach() - _rules.belt_reach) / _rules.belt_lay_speed + 1.0)
	assert_almost_eq(belt.length(), _belts.reach(), 0.01, "and the builders lengthen it")


func test_a_belt_along_a_level_brings_loads_to_the_lift_stop_and_is_taken_down_when_unused(
) -> void:
	_home_belt()
	_set_tree({"level_1": 1, "lift": 1, "belt": 1, "level_belts": 1})
	_run(_rules.lift_build_seconds + STEP)
	_dig(1, 12)
	_work(1, 10.0)
	var belt: Belt = _belts.nearest(1, _pit.face_x(_grid, 1))
	assert_not_null(belt, "a hauler near the face finds it")
	_belts.put(belt, [7, 8])
	var at_stop: Callable = func() -> bool: return _lifts.waiting_at(1) + _lift_load() >= 2
	for i: int in roundi(30.0 / STEP):
		_work(1, STEP)
		if at_stop.call():
			break
	assert_true(at_stop.call(), "it went onto the lift")
	# Nobody works there any more.
	_run(_rules.belt_idle_seconds + 1.0)
	assert_eq(belt.build, Pit.Build.TAKING_DOWN, "the builders take it down")
	assert_true(_belts.needs_builders())
	_run(belt.length() / (2.0 * _rules.belt_lay_speed) + 1.0)
	assert_null(_belts.level_belt(1), "gone")


func test_the_belts_and_what_lies_on_them_are_saved() -> void:
	_home_belt()
	_set_tree({"level_1": 1, "lift": 1, "belt": 2, "level_belts": 1})
	_run(_rules.lift_build_seconds + STEP)
	_dig(1, 12)
	_work(1, 3.0)
	_belts.drop_home(range(100))
	_belts.put(_belts.level_belt(1), [200, 201, 202])
	_run(1.3)
	var to_id: Callable = func(thing: Variant) -> int: return thing
	var saved: Dictionary = _belts.to_save(to_id)
	var loaded: Belts = Belts.new(_pit, _lifts, _grid, PRESS_X)
	loaded.load_save(saved, func(id: int) -> Variant: return id)
	assert_eq(loaded.all.size(), _belts.all.size())
	for i: int in _belts.all.size():
		var belt: Belt = _belts.all[i]
		var again: Belt = loaded.all[i]
		assert_eq([again.home, again.spot, again.level], [belt.home, belt.spot, belt.level])
		assert_eq(again.build, belt.build)
		assert_eq([again.left, again.right], [belt.left, belt.right])
		assert_eq(again.things(), belt.things(), "what lies on it")
		assert_eq(again.spots(), belt.spots(), "and where")
		assert_eq(again.pile, belt.pile)
	assert_eq(loaded.home_pile, _belts.home_pile, "what waits at the start")
	assert_eq(loaded.to_save(to_id), saved)
	var empty: Belts = Belts.new(_pit, _lifts, _grid, PRESS_X)
	empty.load_save({}, func(id: int) -> Variant: return id)
	assert_eq(empty.all.size(), 0, "an old save has no belts")


## The tree with these nodes standing.
## Spec 08 §4 (#145): a belt carries what its numbers say, also when the game draws few frames.
func test_a_fast_belt_carries_as_much_in_long_frames_as_in_short_ones() -> void:
	var arrived: Array[int] = []
	for frame: float in [1.0 / 144.0, 1.0 / 20.0]:
		var belt: Belt = Belt.new()
		belt.build = Pit.Build.UP
		belt.right = 1000.0
		var from: Array = range(4000)
		var off: int = 0
		for i: int in roundi(20.0 / frame):
			off += belt.advance(900.0 * frame, 12.0, true, from, 1).size()
		arrived.append(off)
	var wanted: float = (20.0 - 1000.0 / 900.0) * 900.0 / 12.0
	for count: int in arrived:
		assert_between(float(count), wanted * 0.95, wanted + 4.0)


## Spec 08 §4 (#145): only so much may wait at the belt's start; then it is full.
func test_the_start_of_the_belt_is_full_when_as_much_waits_as_may() -> void:
	_home_belt()
	_belts.drop_home(range(_rules.waiting_most - 1))
	assert_false(_belts.home_full)
	_belts.drop_home([-1])
	assert_true(_belts.home_full)
	var belt: Belt = _belts.nearest(0, _belts.home_x())
	assert_true(_belts.is_full(belt))
	assert_null(_belts.nearest(0, _belts.home_x(), [belt] as Array[Belt]), "one it walked past")
	_run(1.0)
	assert_false(_belts.home_full, "the belt made room")


func _set_tree(levels: Dictionary) -> void:
	GearKit.give(_gear, levels)


## Level 1 open, a lift and a home belt running.
func _home_belt() -> void:
	_set_tree({"level_1": 1, "lift": 1, "belt": 1})
	_run((_belts.home_x() - PRESS_X) / _rules.belt_lay_speed + STEP)
	assert_true(_belts.home_running())


## Empties the first `columns` columns from a level's floor row up (what lies above drops into a
## hole): its face moves that far from the shaft. Returns the face's column.
func _dig(level: int, columns: int) -> int:
	var row: int = _pit.level_row(level)
	for column: int in columns:
		while _grid.is_solid(Vector2i(column, row)):
			_grid.remove(Vector2i(column, row), true)
	return _grid.face(row)


## How many things the lifts carry right now.
func _lift_load() -> int:
	var load: int = 0
	for lift: Lift in _lifts.all:
		load += lift.load.size()
	return load


## Haulers carry loads on `level` for `seconds`.
func _work(level: int, seconds: float) -> void:
	for i: int in ceili(seconds / STEP - 0.001):
		_belts.note(level)
		_lifts.tick(STEP)
		_belts.tick(STEP)


func _run(seconds: float) -> void:
	for i: int in ceili(seconds / STEP - 0.001):
		_lifts.tick(STEP)
		_belts.tick(STEP)
