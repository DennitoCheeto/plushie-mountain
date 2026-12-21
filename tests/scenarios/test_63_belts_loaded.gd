extends GutTest
## Spec 08b §4, §7 (#183), in the real game. A hauler beside a belt along its depth sets its load down on
## the band where it stands, instead of pushing it along the belt to its start (A6). Where that belt
## reaches its face, part of what is knocked loose falls straight onto it (A4). The paved road is laid by
## the builders, from home towards the mountain, and once it is, raccoons on it walk faster than their
## top speed (A9). The first hires are cheaper (A7).

const RICH: int = 10_000_000
const SHORT_ROAD_HOME: float = -300.0
## How far the face of depth 1 is dug from the shaft, in columns: the belt along it is long.
const DUG: int = 40

var _main: Main


func before_each() -> void:
	seed(183)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.stock.diamonds = RICH
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 3000.0
	_main.pit.rules = rules
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_hauler_beside_a_depth_belt_sets_its_load_down_on_it_where_it_stands() -> void:
	var belt: Belt = await _depth_belt()
	var hauler: Hauler = _main.hauler
	hauler.goal = 1
	var x: float = belt.right - 400.0
	for i: int in 3:
		_lay(Vector2(x + i * 10.0, _main.pit.level_y(1) + 10.0))
	var furthest: Array[float] = [-INF]
	var watch: Callable = func() -> void:
		if hauler.level == 1 and hauler.carried() > 0:
			furthest[0] = maxf(furthest[0], hauler.position.x)
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var on_band: Callable = func() -> bool: return belt.count() >= 3
	assert_true(await wait_until(on_band, 60.0), "the load never went onto the belt")
	get_tree().process_frame.disconnect(watch)
	assert_eq(belt.pile.size(), 0, "not onto the heap at its start")
	assert_lt(furthest[0], x + 60.0, "it never pushed the load along the belt to its start")


func test_where_the_depth_belt_reaches_its_face_some_of_what_comes_loose_falls_onto_it() -> void:
	var belt: Belt = await _depth_belt()
	assert_true(_main.belts.loader.reaches_face(1))
	var face: float = _main.pit.face_x(_main.mountain.grid, 1)
	var count: int = 20
	for i: int in count:
		var node: MeshInstance2D = _thing(Vector2(face - 30.0, _main.pit.level_y(1) - 80.0))
		_main.debris.throw(node, belt.right - 40.0 + i)
	var down: Callable = func() -> bool: return _main.debris.count() == _main.debris.lying_count()
	assert_true(await wait_until(down, 5.0), "everything came down")
	assert_eq(
		_main.belts.loader.caught, roundi(count * Main.PIT.belt_catch), "a share fell onto the belt"
	)
	assert_eq(_on(belt), _main.belts.loader.caught, "it lies on the belt")
	assert_eq(
		_main.debris.lying_on(1), count - _main.belts.loader.caught, "the rest lies in the heap"
	)


func test_the_builders_lay_the_paved_road_and_raccoons_on_it_walk_faster() -> void:
	var levels: Dictionary = {"tents": 3, "workshop": 1, "factory": 1, "pile_pickers": 1}
	levels.merge({"quick_feet": 3, "lanterns": 2})
	GearKit.give(_main.upgrades, levels)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var top: float = Main.CREW.walk_speed * _main.upgrades.walk_factor()
	assert_eq(_main.backdrop.road_level(), 0)
	assert_true(_main.buy_node(&"paved_road"))
	await wait_process_frames(2)
	assert_true(_main.backdrop.laying.visible, "the builders lay it")
	assert_lt(_main.yard.road_laid(), 0.1, "from home")
	Engine.time_scale = 4.0
	var halfway: Callable = func() -> bool: return _main.yard.road_laid() >= 0.5
	assert_true(await wait_until(halfway, 30.0), "half of it is laid")
	var front: float = _main.backdrop.laid_to(_main.yard.road_laid())
	var near: Callable = func(builder: Builder) -> bool:
		return absf(builder.site_x - front) < MachineYard.ROAD_SITE + 60.0
	assert_true(_main.builders.any(near), "builders work where they have got to")
	var laid: Callable = func() -> bool: return _main.backdrop.road_level() == 1
	assert_true(await wait_until(laid, 40.0), "the road was never paved")
	assert_false(_main.backdrop.laying.visible)
	assert_gt(_main.upgrades.factor(&"road"), 1.0)
	# A hauler on the road walks faster than its top speed.
	var hauler: Hauler = _main.hauler
	var fastest: Array[float] = [0.0]
	var last: Array[float] = [hauler.position.x, 0.0]
	var track: Callable = func() -> void:
		if last[1] > 0.0 and hauler.on_road() and not hauler.is_riding():
			fastest[0] = maxf(fastest[0], absf(hauler.position.x - last[0]) / last[1])
		last[0] = hauler.position.x
		last[1] = get_process_delta_time()
	get_tree().process_frame.connect(track)
	Engine.time_scale = 2.0
	_lay(Vector2(_main.backdrop.road_to() - 100.0, Main.RULES.ground_y))
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived > arrived
	assert_true(await wait_until(home, 60.0), "the hauler never brought a load home")
	get_tree().process_frame.disconnect(track)
	assert_gt(fastest[0], top * 1.15, "faster than the top speed on the road")
	assert_lte(fastest[0], top * _main.upgrades.factor(&"road") * 1.02)


func test_the_first_hires_are_cheap() -> void:
	var cheap: int = roundi(Main.SHOP.hauler_price * Main.SHOP.start_hire_share)
	assert_eq(_main.upgrades.price(Upgrades.Item.HAULER), cheap)
	assert_lt(cheap, Main.SHOP.hauler_price, "cheaper than later")
	assert_lt(
		_main.upgrades.price(Upgrades.Item.SMASHER), Main.SHOP.smasher_price, "cheaper than later"
	)


## Things on `belt` and at its start.
func _on(belt: Belt) -> int:
	return belt.count() + belt.pile.size()


## Depth 1 dug `DUG` columns from the shaft, a lift, a belt home and a belt along depth 1 running to a
## little before the face.
func _depth_belt() -> Belt:
	var levels: Dictionary = {"tents": 3, "workshop": 1, "factory": 1, "big_mallet": 1}
	levels.merge({"ladders": 1, "level_1": 1, "lift": 1, "crank_belt": 1, "belt": 1})
	levels["level_belts"] = 1
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var grid: MountainGrid = _main.mountain.grid
	var row: int = _main.pit.level_row(1)
	for column: int in DUG:
		while grid.is_solid(Vector2i(column, row)):
			assert_true(_main.mountain.remove(Vector2i(column, row), true))
	var along: Callable = func() -> bool:
		_main.belts.note(1)
		var laid: Belt = _main.belts.level_belt(1)
		return (
			_main.belts.home_running() and laid != null and laid.is_running() and not laid.extending
		)
	assert_true(await wait_until(along, 20.0), "no belt along depth 1")
	return _main.belts.level_belt(1)


## A thing out of the mountain, lying at `at`.
func _lay(at: Vector2) -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Smasher.cell_in_row(grid, 0)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	_main.debris.lay(node)
	return node


## A thing out of the mountain at `at`, not lying anywhere yet.
func _thing(at: Vector2) -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Smasher.cell_in_row(grid, 0)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	return node
