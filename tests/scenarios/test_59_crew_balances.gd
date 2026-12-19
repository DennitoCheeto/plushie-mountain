extends GutTest
## Spec 08b §4 (#179): the crew balances itself. When the piles grow, smashers carry; when there is nothing
## to carry, haulers knock things loose with their bare paws, weaker than a smasher, until there is
## something worth loading. Each kind's card says what it is best at.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
## Home right next to the mountain, as in the other tests about carrying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0
const LIMIT: int = 40

var _main: Main
var _next_column: int = 900


func before_each() -> void:
	seed(179)
	_next_column = 900
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	_main.crew.pile_limit = LIMIT
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_smasher_carries_once_the_pile_grows_long_before_it_is_full() -> void:
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var smasher: Smasher = _main.smasher
	Engine.time_scale = 4.0
	_lay_heap(roundi(LIMIT * _main.crew.help_from) - 5)
	await wait_seconds(2.0)
	assert_ne(smasher.state, Smasher.State.CARRY, "a small pile is left to the haulers")
	_lay_heap(5)
	var carries: Callable = func() -> bool: return smasher.carried() > 0
	assert_true(await wait_until(carries, 20.0), "it never helped carry")
	assert_lt(_main.debris.loose_on(0), LIMIT, "and did not wait for a full pile")
	assert_eq(smasher.capacity(), roundi(_main.hauler.capacity() * _main.crew.helper_load))
	var before: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived > before
	assert_true(await wait_until(home, 30.0), "the load came home")


func test_a_hauler_with_nothing_to_carry_digs_then_carries_it_home() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	var removed: int = _main.mountain.grid.removed_count
	var digs: Callable = func() -> bool:
		return hauler.is_digging() and _main.mountain.grid.removed_count > removed
	Engine.time_scale = 4.0
	assert_true(await wait_until(digs, 30.0), "it stood there with empty paws")
	assert_eq(hauler.carried(), 0)
	var dug: int = _main.mountain.grid.removed_count - removed
	assert_eq(_main.work.total(WorkLog.List.LOOSE, &"hauler"), dug, "the Work page counts it")
	assert_lt(hauler._cart.position.x, 0.0, "its wheelbarrow is parked behind it")
	var loads: Callable = func() -> bool: return hauler.carried() >= 3
	assert_true(await wait_until(loads, 60.0), "it loads what it knocked loose")
	assert_false(hauler.is_digging())
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived > arrived
	assert_true(await wait_until(home, 30.0), "and takes it home")


func test_a_hauler_stops_digging_when_there_is_something_to_carry() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	Engine.time_scale = 4.0
	assert_true(await wait_until(hauler.is_digging, 30.0))
	_lay_heap(hauler.capacity())
	var fetches: Callable = func() -> bool: return hauler.state == Hauler.State.FETCH
	assert_true(await wait_until(fetches, 5.0), "it goes back to what it is best at")


func test_a_digging_hauler_does_not_leave_a_single_thing_lying_for_good() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	Engine.time_scale = 4.0
	assert_true(await wait_until(hauler.is_digging, 30.0))
	# Its paws knock nothing loose here, so only this one thing lies there.
	hauler.rules = _main.crew.duplicate()
	hauler.rules.paw_share = 0.0001
	hauler._paw_left = 1e9
	_lay_heap(1)
	var lying: MeshInstance2D = _main.debris.things().back()
	var picked: Callable = func() -> bool: return hauler.carried() > 0
	assert_true(await wait_until(picked, 60.0), "it lay there for good")
	assert_false(_main.debris.things().has(lying))


func test_bare_paws_are_weaker_than_a_mallet_at_every_tool() -> void:
	var rules: CrewRules = _main.crew
	var hauler: Hauler = _main.hauler
	for tools: Dictionary in [
		{}, {"big_mallet": 1, "harder_hits": 3, "pickaxe": 1, "chunk_hits": 2}
	]:
		GearKit.give(_main.upgrades, tools)
		var swing: float = rules.windup_seconds + rules.leap_seconds + rules.back_seconds
		var mallet: float = _main.upgrades.things_per_hit(rules.things_per_hit)
		mallet /= swing * _main.upgrades.tool_time_factor()
		var paws: float = maxf(1.0, hauler._paw_things()) / hauler._paw_seconds()
		assert_almost_eq(paws / mallet, rules.paw_share, 0.001, "with %s" % tools)
	assert_lt(rules.paw_share, 0.5)


func test_each_card_says_what_its_kind_is_best_at() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var lines: Dictionary[String, bool] = {}
	for kind: StringName in _main.menus.crew_cards:
		var line: String = _main.menus.crew_cards[kind].line_label.text
		assert_string_starts_with(line, "Best at ")
		assert_true(PixelFont.can_write(line), line)
		lines[line] = true
	assert_eq(lines.size(), Menus.CREW_ITEMS.size(), "each at something else")
	var window: Rect2 = _main.menus.window.get_global_rect()
	assert_lte(_main.menus.crew_cards_row.get_global_rect().end.y, window.end.y, "they still fit")


func _lay_heap(count: int) -> void:
	for i: int in count:
		var node: MeshInstance2D = _take_one()
		node.position = Vector2(200.0 + i * 3.0, Main.RULES.ground_y + 10.0)
		_main.debris.lay(node)


## A light thing from the top of a column far out.
func _take_one() -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Vector2i(_next_column, grid.height(_next_column) - 1)
	while grid.is_heavy(grid.id_at(cell)):
		_next_column += 1
		cell = Vector2i(_next_column, grid.height(_next_column) - 1)
	_next_column += 1
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell, true))
	node.set_meta(Debris.KIND, kind.id)
	return node
