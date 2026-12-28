extends GutTest
## Spec 07 §6 (#118): belts earlier, wider, more, and the junk pipe, in the real game. In era 1 the
## hand-cranked belt is laid from the shaft to the press and carries slowly, its crank turning; the
## Conveyor belt (era 2) gives it a motor and lays a second and a third; wider belts carry two
## lanes; in era 3 the junk pipe brings what waits at the lift stops up past the lifts to the belts
## home. The flow bar shows how much the belts can carry.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(118)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_tree = _main.upgrades.tree
	_main.stock.diamonds = RICH
	# Quick builders, so that a test does not wait for a lift or a belt.
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 600.0
	_main.pit.rules = rules
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_in_era_one_a_hand_cranked_belt_carries_home_slowly_until_it_gets_a_motor() -> void:
	_set_tree({"big_mallet": 1, "level_1": 1, "ladders": 1})
	assert_eq(_tree.era(), 1)
	assert_true(_main.yard.level_up(&"belt"), "the crank belt can be bought in era 1")
	assert_false(_main.yard.level_up(&"belt"), "the motor waits for the garage")
	var runs: Callable = func() -> bool: return _main.belts.home_running()
	assert_true(await wait_until(runs, 5.0), "the belt was never laid")
	assert_false(_main.belts.has_motor)
	var slow: float = _main.belts.speed()
	# Things left at its start ride to the press and are pressed.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var pressed: int = _main.stock.arrived
	_main.belts.drop_home([_thing(), _thing()])
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived >= pressed + 2
	assert_true(await wait_until(home, 30.0), "they never came home")
	Engine.time_scale = 1.0
	# The garage stands: the motor makes it fast.
	_set_tree(GearKit.bought(_main.upgrades).merged({"workshop": 1, "lift": 1}))
	assert_true(_main.yard.level_up(&"belt"))
	assert_gt(_main.belts.speed(), slow * 1.6, "the motor makes it much faster")
	assert_eq(_main.belts.all.size(), 1, "the same belt")


func test_the_conveyor_belt_lays_a_second_and_a_third_and_wider_belts_carry_two_lanes() -> void:
	_set_tree(
		{"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1, "workshop": 1, "lift": 1}
	)
	for i: int in 3:
		GearKit.add(_main.upgrades, &"belt")
	var three: Callable = func() -> bool:
		return (
			_main.belts.all.filter(func(belt: Belt) -> bool: return belt.is_running()).size() == 3
		)
	assert_true(await wait_until(three, 8.0), "three belts home")
	var heights: Dictionary[float, bool] = {}
	for belt: Belt in _main.belts.all:
		heights[_main.conveyors.band_y(belt)] = true
	assert_eq(heights.size(), 3, "each on its own legs")
	var one: float = _main.belts.home_per_second()
	GearKit.add(_main.upgrades, &"wide_belts")
	# Flat out: a fitted belt would stay narrow for a dozen things (#213).
	_main.pit.rules = _main.pit.rules.duplicate()
	_main.pit.rules.belt_fits = false
	assert_almost_eq(_main.belts.home_per_second(), 2.0 * one, 0.001, "two lanes carry twice")
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var things: Array = []
	for i: int in 12:
		things.append(_thing())
	_main.belts.drop_home(things)
	await wait_physics_frames(3)
	var lanes: Dictionary[int, bool] = {}
	for belt: Belt in _main.belts.all:
		for lane: int in belt.lanes_used():
			lanes[lane] = true
	assert_eq(lanes.size(), 2, "things ride in both lanes")


func test_the_junk_pipe_brings_what_waits_below_up_past_the_lift_to_the_press() -> void:
	_set_tree(
		{
			"big_mallet": 1,
			"level_1": 1,
			"level_2": 1,
			"ladders": 1,
			"workshop": 1,
			"factory": 1,
			"lift": 1,
			"belt": 1,
			"level_belts": 1,
		}
	)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	var ready: Callable = func() -> bool:
		return _main.lifts.reaches(2) and _main.belts.home_running()
	assert_true(await wait_until(ready, 10.0), "the lift and the belt never ran")
	assert_eq(_main.belts.pipe_level(), -1, "no pipe yet")
	GearKit.add(_main.upgrades, &"junk_pipe")
	assert_eq(_main.belts.pipe_level(), 2, "from the deepest stop")
	# The lift stands still: what goes up, goes up the pipe.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	for lift: Lift in _main.lifts.all:
		lift.build = Pit.Build.PUTTING_UP
	var pressed: int = _main.stock.arrived
	_main.lifts.drop(2, [_thing(), _thing()])
	_main.lifts.drop(1, [_thing()])
	var seen_in_pipe: Array[bool] = [false]
	var watch: Callable = func() -> void:
		seen_in_pipe[0] = seen_in_pipe[0] or not _main.belts.piped.is_empty()
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived >= pressed + 3
	assert_true(await wait_until(home, 40.0), "they never came home")
	get_tree().process_frame.disconnect(watch)
	assert_true(seen_in_pipe[0], "they shot up the pipe")
	assert_eq(_main.belts.pumped, 3)
	assert_eq(_main.lifts.lifted, 0, "not on the lift")
	assert_string_contains(_main.conveyors.signs.pipe_sign(), "/s")


func test_the_flow_bar_shows_how_much_the_belts_can_carry() -> void:
	_set_tree(
		{"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1, "workshop": 1, "lift": 1}
	)
	GearKit.add(_main.upgrades, &"belt")
	GearKit.add(_main.upgrades, &"belt")
	var runs: Callable = func() -> bool:
		return (
			_main.belts.all.filter(func(belt: Belt) -> bool: return belt.is_running()).size() == 2
		)
	assert_true(await wait_until(runs, 8.0), "two belts home")
	await wait_seconds(0.6)
	var most: String = Flow.words(_main.belts.home_per_second()).trim_suffix("/s")
	assert_string_contains(_main.guide.flow_bar.text(), "of " + most, "the belts' limit")
	assert_true(PixelFont.can_write(_main.guide.flow_bar.text()), "in letters the font has")


func _set_tree(levels: Dictionary) -> void:
	GearKit.give(_main.upgrades, levels)


## A drawing of a thing out of the mountain (from the top of a column far out).
func _thing() -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var column: int = 900
	while grid.height(column) <= 0:
		column += 1
	var cell: Vector2i = Vector2i(column, grid.height(column) - 1)
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	node.set_meta(Debris.KIND, ThingLook.kind_of(grid, grid.id_at(cell)).id)
	assert_true(_main.mountain.remove(cell, true))
	return node
