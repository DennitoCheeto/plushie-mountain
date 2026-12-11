extends GutTest
## Spec 07 §5 (#116): full piles stop digging. Each face has a pile limit; once its pile is full a
## small sign says so, and the smashers there break big things in reach or carry a load like a
## hauler until there is room. When carrying is the limit, one more hauler raises the carry number
## and shrinks the pile. Piles and the loads smashers carry are saved.

const PATH: String = "user://test_40_piles.dat"
const RICH: int = 10_000_000
## Home right next to the mountain, as in the other tests about carrying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0
## A small limit, so that a test fills it quickly.
const LIMIT: int = 12
const MAIN: PackedScene = preload("res://src/main/main.tscn")
const DRILL: Dictionary = {"big_mallet": 1, "pickaxe": 1, "drill": 1}

var _main: Main
## Where `_lay` takes the next thing from.
var _next_column: int = 900


func before_each() -> void:
	seed(116)
	_next_column = 900
	SaveFile.erase(PATH)
	_main = _start()
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_a_full_face_stops_digging_and_its_smasher_carries_a_load_home() -> void:
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var smasher: Smasher = _main.smasher
	var most: Array[int] = [0]
	var carried_most: Array[int] = [0]
	var idle_most: Array[float] = [0.0]
	var track: Callable = func() -> void:
		most[0] = maxi(most[0], _main.debris.loose_on(0))
		carried_most[0] = maxi(carried_most[0], smasher.carried())
		idle_most[0] = maxf(idle_most[0], smasher.idle_for)
	get_tree().process_frame.connect(track)
	Engine.time_scale = 4.0
	var full: Callable = func() -> bool: return _main.guide.pile_signs.is_full(0)
	assert_true(await wait_until(full, 30.0), "the pile never filled")
	var board: Rect2 = _main.guide.pile_signs.boards[0]
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived > arrived
	assert_true(await wait_until(home, 30.0), "the smasher never carried a load home")
	get_tree().process_frame.disconnect(track)
	assert_eq(most[0], LIMIT, "the pile stops growing at its limit")
	assert_gt(carried_most[0], 0, "the smasher carried")
	assert_lte(carried_most[0], smasher.capacity(), "a load like a hauler's, in its paws")
	assert_lt(idle_most[0], Guide.RULES.idle_seconds, "it never stood idle")
	assert_lt(board.end.y, Main.RULES.ground_y, "the sign stands above the ground")
	var foot: float = _main.smasher.stand_x() + Main.CREW.stand_off
	assert_lt(board.get_center().x, foot, "left of the face, over the pile")
	# Room again: the sign goes and the smasher swings again.
	_main.hauler.process_mode = Node.PROCESS_MODE_INHERIT
	_main.crew.pile_limit = 1000
	var dug: int = _main.loosened
	var swinging: Callable = func() -> bool: return _main.loosened > dug
	assert_true(await wait_until(swinging, 30.0), "it never dug again")
	await wait_seconds(0.6)
	assert_false(_main.guide.pile_signs.is_full(0), "the sign is gone")


func test_at_a_full_face_a_smasher_breaks_big_things_first() -> void:
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in LIMIT:
		_lay(Vector2(200.0 + i * 10.0, Main.RULES.ground_y + 10.0))
	assert_eq(_main.debris.loose_on(0), LIMIT, "full")
	_heavy_on_the_ground()
	_main.upgrades.tree.load_save(DRILL)
	var smasher: Smasher = _main.smasher
	var big_ones: Array[StringName] = []
	smasher.knocked.connect(
		func(_kind: ThingKind, _flyer: MeshInstance2D) -> void:
			assert_true(smasher.big_only, "only broken big things come loose at a full face")
	)
	_main.mountain.cracked.connect(
		func(_at: Vector2, kind: ThingKind, broke: bool) -> void:
			if broke:
				big_ones.append(kind.id)
	)
	Engine.time_scale = 4.0
	var broke: Callable = func() -> bool: return big_ones.size() >= 2
	assert_true(await wait_until(broke, 30.0), "it never broke a big thing")
	assert_eq(smasher.carried(), 0, "it broke big things before carrying")


func test_one_more_hauler_raises_the_carry_number_and_shrinks_the_pile() -> void:
	# Far more lies at the face than its limit: carrying is the limit.
	for i: int in 160:
		_lay(Vector2(150.0 + (i % 40) * 8.0, Main.RULES.ground_y + 10.0))
	Engine.time_scale = 4.0
	await wait_seconds(24.0)
	assert_eq(_main.guide.flow_limit, Flow.Link.CARRY, "carrying is the limit")
	var before: Array = _phase()
	await wait_seconds(20.0)
	var one: Array = _phase(before)
	assert_true(_main.buy(Upgrades.Item.HAULER))
	await wait_seconds(20.0)
	var settled: Array = _phase()
	await wait_seconds(20.0)
	var two: Array = _phase(settled)
	assert_gt(two[0], one[0] * 1.3, "more is carried: %s vs %s" % [two[0], one[0]])
	assert_gt(two[1], one[1], "the pile shrinks faster: %s vs %s" % [two[1], one[1]])
	assert_gt(_main.guide.flow.rate(Flow.Link.CARRY), one[2], "the flow bar's carry number went up")
	assert_string_contains(
		_main.guide.flow_bar.text(), "Carry %s" % Flow.words(_main.guide.flow.rate(Flow.Link.CARRY))
	)


func test_piles_and_the_loads_smashers_carry_are_saved() -> void:
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 4.0
	var loaded: Callable = func() -> bool: return _main.smasher.carried() > 0
	assert_true(await wait_until(loaded, 40.0), "the smasher never carried")
	Engine.time_scale = 1.0
	var pile: int = _main.debris.loose_on(0)
	var carried: PackedInt32Array = _main.smasher.load_ids()
	var total: int = _main.stock.arrived + _main.debris.count() + _main.smasher.carried()
	assert_true(_main.save())
	var second: Main = _start()
	await wait_physics_frames(2)
	assert_eq(second.debris.lying_on(0), pile, "the pile is all there, lying")
	assert_eq(second.smasher.load_ids(), carried, "the smasher holds its load again")
	var again: int = second.stock.arrived + second.debris.count() + second.smasher.carried()
	assert_eq(again, total, "nothing is lost")
	assert_eq(Smasher.pile_limit_of(second.crew, second.upgrades), LIMIT)
	Engine.time_scale = 4.0
	var away: Callable = func() -> bool: return second.smasher.carried() == 0
	assert_true(await wait_until(away, 30.0), "it takes the load away first")
	assert_gt(second.stock.arrived, 0, "home")


func _start() -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	main.crew = Main.CREW.duplicate()
	main.crew.home_x = SHORT_ROAD_HOME
	main.crew.pile_limit = LIMIT
	add_child_autofree(main)
	main.bonks.rules = Main.CREW.duplicate()
	main.bonks.rules.bonk_chance = 0.0
	main.stock.diamonds = RICH
	main._spread_left = 1e9
	return main


## How much was carried and how much the ground pile shrank since `before` (and the carry number
## now); without `before`, where it stands now.
func _phase(before: Array = []) -> Array:
	var now: Array = [_main.debris.carried, _main.debris.loose_on(0)]
	if before.is_empty():
		return now
	return [now[0] - before[0], before[1] - now[1], _main.guide.flow.rate(Flow.Link.CARRY)]


## Everything on the ground is heavy, nothing in the pit.
func _heavy_on_the_ground() -> void:
	var rules: MountainRules = Main.RULES.duplicate()
	rules.heavy_first_column = -rules.apron
	rules.heavy_per_mille = 1000
	rules.pit_heavy_per_mille = -1000 * rules.pit_rows
	_main.mountain.grid.rules = rules


## A thing out of the mountain (from the top of a column far out, where there is always something
## light to take), lying at `at`.
func _lay(at: Vector2) -> MeshInstance2D:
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
	node.position = at
	_main.debris.lay(node)
	return node
