extends GutTest
## Spec 08b §5 (#181, choice 2A): the fist is never "not allowed". Pointed at a big pile it grabs a
## handful and throws it onto the nearest belt or lift stop, or into the press when that is near; it costs
## stamina like a punch. With nowhere to throw it, it says so. Nothing is lost or paid twice on the way. The
## Quake fist comes in era 2 already.

const PATH: String = "user://test_61_fist_grabs.dat"
const RICH: int = 2_000_000_000
## Home in view of the mountain: near enough to throw there.
const SHORT_ROAD_HOME: float = -300.0
const FAR_HOME: float = -4000.0
## A pile of this many is full, half of it is big.
const LIMIT: int = 12
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main
var _hands: Hands


func before_each() -> void:
	SaveFile.erase(PATH)


func after_each() -> void:
	Engine.time_scale = 1.0
	SaveFile.erase(PATH)


func test_a_big_pile_is_thrown_into_the_press_when_that_is_near() -> void:
	await _start(SHORT_ROAD_HOME)
	_pile(LIMIT, 0, 300.0)
	var all: int = _everything()
	var paid: int = _main.stock.diamonds
	_hands.press(_on_pile(0, 300.0))
	assert_true(_hands.grabbing, "it grabs, it does not punch")
	assert_eq(_hands.target, Mountain.NONE)
	var flies: Callable = func() -> bool: return _main.debris.tossed_count() > 0
	assert_true(await wait_until(flies, 5.0), "nothing was thrown")
	assert_lt(_hands.stamina.share, 1.0, "it costs stamina")
	assert_lt(_main.debris.lying_count(), LIMIT, "taken from the pile")
	assert_eq(_everything(), all, "nothing lost in the air")
	_hands.release()
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 5.0), "it never came home")
	await _until_still()
	assert_gt(_main.stock.diamonds, paid, "it is paid")
	assert_eq(_everything(), all, "each once")
	assert_gt(_main.work.last_minute(WorkLog.List.CARRIED, &"fist"), 0, "the Work page counts it")


func test_a_handful_lands_on_the_belt_home_and_rides_to_the_press() -> void:
	await _start(SHORT_ROAD_HOME)
	await _belt_standing()
	var x: float = _by_face(0)
	_pile(LIMIT, 0, x)
	var all: int = _everything()
	var rode: Array[bool] = [false]
	var watch: Callable = func() -> void: rode[0] = rode[0] or _main.belts.all[0].count() > 0
	get_tree().process_frame.connect(watch)
	_hands.press(_on_pile(0, x))
	assert_true(_hands.grabbing)
	_hands.release()
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 30.0), "it never came home")
	get_tree().process_frame.disconnect(watch)
	assert_true(rode[0], "it rode the belt")
	# The press tips in what came off the belt once a second: until then it is in no count.
	var tipped: Callable = func() -> bool: return _main.belts.all[0].count() == 0
	assert_true(await wait_until(tipped, 30.0), "the belt never emptied")
	await wait_seconds(Conveyors.TIP_SECONDS + 0.5)
	assert_eq(_everything(), all, "nothing lost, nothing twice")


func test_below_a_handful_lands_at_the_lift_stop_and_comes_up() -> void:
	await _start(SHORT_ROAD_HOME)
	await _belt_standing()
	var x: float = _by_face(1)
	_pile(LIMIT, 1, x)
	_hands.press(_on_pile(1, x))
	assert_true(_hands.grabbing)
	assert_eq(_hands.grab_level, 1)
	_hands.release()
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 40.0), "the lift never brought it up")


func test_with_nowhere_to_throw_it_says_so_and_the_mountain_can_still_be_punched() -> void:
	await _start(FAR_HOME)
	_pile(LIMIT * 4, 0, 100.0)
	_hands.press(_on_pile(0, 100.0))
	assert_false(_hands.grabbing, "nowhere near")
	assert_eq(_main.note_label.text, Hands.NOWHERE_NOTE)
	_hands.release()
	var grid: MountainGrid = _main.mountain.grid
	# What slid for the pile must lie still first.
	assert_true(await wait_until(grid.is_settled, 10.0))
	await wait_seconds(1.0)
	var before: int = grid.removed_count
	_hands.press(grid.centre(Vector2i(grid.face(3), 3)))
	assert_ne(_hands.target, Mountain.NONE, "full piles do not stop a punch")
	assert_false(_hands._weak, "nor make it weak")
	var off: Callable = func() -> bool: return grid.removed_count > before
	assert_true(await wait_until(off, 3.0), "nothing came off")
	_hands.release()


func test_holding_on_grabs_again_and_again_and_moving_to_the_mountain_punches() -> void:
	await _start(SHORT_ROAD_HOME)
	_pile(LIMIT * 4, 0, 300.0)
	_hands.press(_on_pile(0, 300.0))
	var twice: Callable = func() -> bool: return _main.stock.arrived >= 2
	assert_true(await wait_until(twice, 20.0), "one handful only")
	var grid: MountainGrid = _main.mountain.grid
	var at: Vector2 = grid.centre(Vector2i(grid.face(6), 6))
	_hands.move(at)
	var punches: Callable = func() -> bool: return _hands.target != Mountain.NONE
	assert_true(await wait_until(punches, 2.0), "it never went back to the mountain")
	assert_false(_hands.grabbing)
	_hands.release()


func test_closing_the_game_while_a_handful_flies_loses_nothing() -> void:
	await _start(SHORT_ROAD_HOME)
	_pile(LIMIT, 0, 300.0)
	var all: int = _main.debris.count()
	_hands.press(_on_pile(0, 300.0))
	_hands.release()
	var flies: Callable = func() -> bool: return _main.debris.tossed_count() > 0
	assert_true(await wait_until(flies, 5.0))
	assert_true(_main.save())
	var second: Main = MAIN.instantiate()
	second.save_path = PATH
	add_child_autofree(second)
	assert_eq(second.debris.count(), all, "it lies on the pile again")
	assert_eq(second.stock.arrived, 0, "and was not paid yet")


func test_the_quake_fist_comes_in_era_two_and_grows_in_era_three() -> void:
	await _start(SHORT_ROAD_HOME)
	_main.stock.diamonds = RICH
	GearKit.give(_main.upgrades, {"workshop": 1, "strong_fist": 3, "giant_fist": 1})
	var before: float = _hands.radius()
	var cracks: int = _hands.cracks()
	assert_false(_main.buy_node(&"quake_fist"), "the mega quake needs the first one")
	assert_true(_main.buy_node(&"small_quake"), "no factory needed")
	assert_gt(_hands.radius(), before * 1.2, "a wider circle")
	assert_eq(_hands.cracks(), cracks + 1, "and one more crack")
	assert_false(_main.buy_node(&"quake_fist"), "not before the factory")
	var bought: Dictionary = GearKit.bought(_main.upgrades)
	bought["factory"] = 1
	GearKit.give(_main.upgrades, bought)
	before = _hands.radius()
	assert_true(_main.buy_node(&"quake_fist"))
	assert_gt(_hands.radius(), before)


func _start(home_x: float) -> void:
	seed(181)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = home_x
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	_main.crew.pile_limit = LIMIT
	_main.crew.pile_per_carry = 0
	_main.save_path = PATH
	add_child_autofree(_main)
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 600.0
	_main.pit.rules = rules
	_main.spread_left = 1e9
	# Only the fist works here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_hands = _main.hands
	await wait_physics_frames(2)


## Depth 1 with a lift, and a belt home.
func _belt_standing() -> void:
	var levels: Dictionary = {
		"tents": 3, "workshop": 1, "big_mallet": 1, "ladders": 1, "level_1": 1, "lift": 1, "belt": 1
	}
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	var runs: Callable = func() -> bool:
		return _main.belts.home_running() and _main.lifts.reaches(1)
	assert_true(await wait_until(runs, 10.0), "the belt never ran")


## `count` things out of the mountain, lying around `x` on `level`.
func _pile(count: int, level: int, x: float) -> void:
	var grid: MountainGrid = _main.mountain.grid
	for i: int in count:
		var cell: Vector2i = Smasher.cell_in_row(grid, 0)
		while grid.is_heavy(grid.id_at(cell)):
			_main.mountain.crack(cell, 1000)
		var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
		var node: MeshInstance2D = _main.mountain.copy_of(cell)
		assert_true(_main.mountain.remove(cell))
		node.set_meta(Debris.KIND, kind.id)
		node.position = Vector2(x + i % 5 * 4.0, _main.debris.floor_of(level) + 10.0)
		_main.debris.lay(node)


## Just in front of the face of `level`: nothing loose lies over the mountain (spec 08b §6), and here a
## belt or the lift stop is nearer than the press.
func _by_face(level: int) -> float:
	return _main.pit.face_x(_main.mountain.grid, level) - 2.0 * Debris.SPOT


func _on_pile(level: int, x: float) -> Vector2:
	return Vector2(x, _main.debris.floor_of(level))


## Everything that came out of the mountain and where it is now: loose, on belts, or home.
func _everything() -> int:
	var all: int = _main.debris.count() + _main.stock.arrived + _main.belts.home_pile.size()
	for belt: Belt in _main.belts.all:
		all += belt.count()
	return all


func _until_still() -> void:
	var still: Callable = func() -> bool: return _main.debris.tossed_count() == 0
	assert_true(await wait_until(still, 5.0))
