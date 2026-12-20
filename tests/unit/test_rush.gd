extends GutTest
## Spec 08b §3 (#180): when a limit is lifted, what waited behind it rushes through. Pure logic: the
## things are numbers, no mountain (a belt home and a lift need none).

var _gear: Upgrades
var _pit: Pit
var _lifts: Lifts
var _belts: Belts


func before_each() -> void:
	_gear = Upgrades.new(Main.SHOP, Main.TREE, Main.FINDS)
	GearKit.give(_gear, {"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1})
	_pit = Pit.new(Main.PIT, Main.RULES, _gear)
	_lifts = Lifts.new(_pit)
	_belts = Belts.new(_pit, _lifts, null, _lifts.left(1) - 1000.0)
	_run(20.0)
	assert_true(_belts.home_running())


func test_the_waiting_heap_goes_home_several_times_as_fast() -> void:
	_belts.drop_home(range(200))
	_run(2.0)
	var usual: int = 200 - _belts.home_pile.size()
	_pit.growth.grown.emit(Growth.LANE)
	assert_true(_pit.growth.is_rushing())
	var left: int = _belts.home_pile.size()
	_run(2.0)
	var rushed: int = left - _belts.home_pile.size()
	assert_gt(rushed, 3 * usual, "%d instead of %d in two seconds" % [rushed, usual])
	_run(8.0)
	assert_eq(_belts.home_pile.size(), 0, "the heap is gone")
	assert_false(_pit.growth.is_rushing(), "and the rush is over")


func test_nothing_is_lost_and_everything_arrives() -> void:
	_belts.drop_home(range(200))
	_pit.growth.grown.emit(Growth.LANE)
	_run(30.0)
	var arrived: Array = _belts.take_arrived()
	arrived.sort()
	assert_eq(arrived, range(200))


func test_a_new_belt_level_starts_it_but_a_few_things_do_not() -> void:
	_belts.drop_home(range(Main.PIT.rush_from - 1))
	_gear.machines.leveled.emit(&"belt")
	assert_false(_pit.growth.is_rushing())
	_belts.drop_home(range(5))
	_gear.machines.leveled.emit(&"shaft")
	assert_false(_pit.growth.is_rushing(), "the shaft is no limit to what waits")
	_gear.machines.leveled.emit(&"belt")
	assert_true(_pit.growth.is_rushing())


func test_it_never_lasts_longer_than_the_rules_say_and_the_signs_stay() -> void:
	var sign: float = _belts.per_second()
	_belts.drop_home(range(100_000))
	_pit.growth.rush(_belts.home_pile.size())
	assert_eq(_belts.per_second(), sign, "what a belt carries for good")
	# No growing in between, which would start the next one.
	_pit.growth.grown.disconnect(_pit.growth.grown.get_connections()[0]["callable"])
	_run(Main.PIT.rush_seconds + 0.2)
	assert_false(_pit.growth.is_rushing())


func test_a_lift_hurries_too() -> void:
	GearKit.add(_gear, &"lift")
	_run(60.0)
	assert_true(_lifts.reaches(1))
	var usual: float = _seconds_to_lift()
	_pit.growth.rush(1000)
	var rushed: float = _seconds_to_lift()
	assert_lt(rushed, usual / 2.0, "%.2f s instead of %.2f s" % [rushed, usual])


## How long the lift takes to bring 50 things up from depth 1.
func _seconds_to_lift() -> float:
	var goal: int = _lifts.lifted + 50
	_lifts.drop(1, range(50))
	var seconds: float = 0.0
	while _lifts.lifted < goal and seconds < 60.0:
		_lifts.tick(0.02)
		seconds += 0.02
	return seconds


func _run(seconds: float) -> void:
	for step: int in roundi(seconds / 0.05):
		_lifts.tick(0.05)
		_belts.tick(0.05)
