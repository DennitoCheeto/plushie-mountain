extends GutTest
## Spec 03: the game starts with a smasher and a hauler, the hauler carries loose things home, only
## what arrives counts and pays diamonds, and nothing is lost or doubled on the way.

## Home right next to the mountain, as before spec 04.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _grid: MountainGrid
var _hauler: Hauler


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	# These tests are about digging, hauling and buying, not the long road (test_09).
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_grid = _main.mountain.grid
	_hauler = _main.hauler
	# A copy, so that a test decides itself when someone is bonked.
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0


func test_it_starts_with_a_teal_smasher_and_an_orange_hauler() -> void:
	assert_eq(_main.smasher.tint, Smasher.TEAL)
	assert_eq(_hauler.tint, Hauler.ORANGE)
	assert_eq(_main.diamonds_label.text, "0")


func test_the_first_diamonds_arrive_without_touching_anything() -> void:
	var paid: Callable = func() -> bool: return _main.stock.diamonds > 0
	assert_true(await wait_until(paid, 40.0), "nothing came home")
	assert_eq(_main.diamonds_label.text, Short.number(_main.stock.diamonds))
	var expected: String = Percent.text(_main.stock.arrived, _main.mountain.grid.total)
	assert_eq(_main.percent_label.text, "Mountain removed: " + expected)


func test_loose_things_stay_lying_and_do_not_count_until_they_are_home() -> void:
	_hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var several_lie: Callable = func() -> bool: return _main.debris.lying_count() >= 4
	assert_true(await wait_until(several_lie, 10.0), "nothing lies around")
	assert_eq(_main.debris.count(), _grid.removed_count)
	assert_eq(_main.stock.arrived, 0)
	assert_eq(_main.percent_label.text, "Mountain removed: 0.000000%")
	var oldest: MeshInstance2D = _main.debris.oldest_lying()
	assert_gte(oldest.position.y, Main.RULES.ground_y)
	assert_gte(oldest.position.x, _main.debris.left_edge)
	_hauler.process_mode = Node.PROCESS_MODE_INHERIT
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 40.0), "the hauler brought nothing")


func test_nothing_is_lost_or_doubled_and_the_count_only_goes_up() -> void:
	var wrong: int = 0
	var last: int = 0
	var most_carried: int = 0
	var until: int = Time.get_ticks_msec() + 45_000
	while last == 0 and Time.get_ticks_msec() < until:
		await wait_process_frames(1)
		var everywhere: int = _main.stock.arrived + _main.debris.count() + _hauler.carried()
		if everywhere != _grid.removed_count or _main.stock.arrived < last:
			wrong += 1
		last = _main.stock.arrived
		most_carried = maxi(most_carried, _hauler.carried())
	assert_eq(wrong, 0)
	assert_gt(last, 0)
	assert_between(most_carried, 1, _hauler.capacity())


func test_a_bonked_hauler_keeps_its_load_and_nothing_is_lost() -> void:
	var loaded: Callable = func() -> bool: return _hauler.carried() > 0
	assert_true(await wait_until(loaded, 45.0), "never picked anything up")
	# Nothing new comes loose from here on.
	_hauler.mountain = null
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var arrived: int = _main.stock.arrived
	var had: int = _hauler.carried()
	_hauler.bonk(0.5, 5.0)
	assert_eq(_hauler.carried(), had, "the load stays in the wheelbarrow (spec 08b §7)")
	assert_eq(_main.debris.count() + had, _grid.removed_count - arrived)
	var all_home: Callable = func() -> bool: return _main.stock.arrived == _grid.removed_count
	assert_true(await wait_until(all_home, 30.0), "something stayed behind")
	assert_eq(_main.debris.count(), 0)
	assert_eq(_main.debris.things().size(), 0)


func test_a_big_pile_draws_only_its_top_and_nothing_hidden_is_lost() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_hauler.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in 60:
		var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
		piece.position = Vector2(360.0 + i % 2 * Debris.SPOT, Main.RULES.ground_y + 10.0)
		_main.debris.lay(piece)
	await wait_process_frames(2)
	var drawn: Callable = func(node: Node) -> bool:
		return node is MeshInstance2D and _main.debris.is_shown(node as MeshInstance2D)
	var shown: int = _main.debris.things().filter(drawn).size()
	assert_eq(shown, 2 * Debris.SHOWN_PER_SPOT, "a deep pile does not draw every thing")
	_hauler.process_mode = Node.PROCESS_MODE_INHERIT
	var gone: Callable = func() -> bool: return _main.stock.arrived == 60
	assert_true(await wait_until(gone, 150.0), "hidden things were never fetched")
