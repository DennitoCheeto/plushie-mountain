extends GutTest
## Spec 06 §2, §4, §5 (#89): the crew sinks a shaft at the foot of the mountain with a ladder in it.
## Each level is bought in the tree; the builders dig the shaft down to it, and the crew spreads
## over the levels on its own and digs each one out as an open step. A hauler walks only along its
## own level to the shaft and climbs the ladder with its load. Builders put up another ladder when
## raccoons wait for one, and take it down when nobody climbs it.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(89)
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
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_buying_level_1_sends_the_builders_to_dig_the_shaft_with_a_ladder_in_it() -> void:
	assert_false(_main.shaft.is_dug(), "no shaft at the start")
	assert_true(_main.yard.level_up(&"shaft"))
	await wait_process_frames(2)
	assert_true(_main.shaft.is_dug(), "the shaft is begun")
	assert_eq(_main.pit.ladders.size(), 1, "with a ladder in it")
	for builder: Builder in _main.builders:
		assert_between(
			builder.site_x, _main.pit.shaft_left(), _main.pit.shaft_right(), "at the shaft"
		)
	var lengths: Array[float] = [_main.shaft.ladder_lengths()[0]]
	var seconds: float = _main.upgrades.machines.step_named(&"depth_1").build_seconds
	_main.upgrades.machines.tick(seconds / 2.0)
	await wait_process_frames(1)
	assert_gt(_main.shaft.ladder_lengths()[0], lengths[0], "the ladder goes down as it is dug")
	assert_false(_main.mountain.grid.is_reachable(Vector2i(0, -12)), "not open before it is dug")
	_main.upgrades.machines.tick(seconds)
	await wait_process_frames(1)
	assert_eq(_main.pit.levels(), 2, "level 1 is open")
	assert_eq(_main.mountain.grid.shaft_bottom, _main.pit.level_row(1))
	assert_true(_main.mountain.grid.is_reachable(Vector2i(0, _main.pit.level_row(1))))
	assert_true(_main.note_label.visible, "a note says so")
	assert_string_contains(_main.note_label.text, "Depth 1")


func test_the_crew_spreads_over_the_levels_and_digs_them_at_once() -> void:
	_open(2)
	for i: int in 5:
		assert_true(_main.buy(Upgrades.Item.SMASHER))
		assert_true(_main.buy(Upgrades.Item.HAULER))
	Engine.time_scale = 4.0
	for i: int in 4:
		_main.spread_crew()
	var goals: Array[int] = [0, 0, 0]
	for each: Smasher in _main.smashers:
		goals[each.goal] += 1
	assert_gt(goals[0], 0, "some stay at ground level")
	assert_gt(goals[1] + goals[2], 0, "some are sent below")
	assert_eq(_main.smasher.goal, 0, "the first smasher stays where it was")
	var below: Array[Vector2] = []
	var note_below: Callable = func(at: Vector2) -> void:
		if at.y > Main.RULES.ground_y:
			below.append(at)
	for each: Smasher in _main.smashers:
		each.hit.connect(note_below)
	var worked: Callable = func() -> bool: return below.size() >= 3
	assert_true(await wait_until(worked, 40.0), "nobody hit anything below the ground")
	var on_levels: Dictionary[int, bool] = {}
	for each: Smasher in _main.smashers:
		on_levels[each.level] = true
	assert_gt(on_levels.size(), 1, "smashers work on several levels at once")
	for at: Vector2 in below:
		var level: int = _main.pit.level_at(at.y)
		var cell: Vector2i = _main.mountain.grid.cell_at(at)
		assert_between(cell.y, _main.pit.level_row(level), _main.pit.level_row(level) + 5)


func test_more_smashers_go_where_more_can_be_taken() -> void:
	_open(2)
	_main.spread_left = 1e9
	for i: int in 9:
		assert_true(_main.buy(Upgrades.Item.SMASHER))
	var grid: MountainGrid = _main.mountain.grid
	var reach: int = Main.CREW.reach_rows
	assert_eq(_main.pit.work_at(grid, 1, reach), float(reach), "a fresh level: every row")
	# Nothing can be taken on level 2 yet (its face cannot be reached).
	grid.shaft_bottom = _main.pit.level_row(1)
	_main.set_process(false)
	assert_eq(_main.pit.work_at(grid, 2, reach), 0.0)
	var work: PackedFloat32Array = []
	for level: int in 3:
		work.append(_main.pit.work_at(grid, level, reach))
	for i: int in 10:
		_main.spread_crew()
	var goals: PackedInt32Array = [0, 0, 0]
	for each: Smasher in _main.smashers:
		goals[each.goal] += 1
	assert_eq_deep(goals, Pit.share(work, _main.smashers.size()))
	assert_gt(goals[1], 0, "smashers go below")
	assert_gt(goals[0], 0, "and stay above")
	assert_eq(goals[2], 0, "nobody goes where nothing can be taken")
	_main.set_process(true)


func test_a_hauler_fetches_only_on_its_level_and_climbs_the_ladder_with_its_load() -> void:
	_open(1)
	_main.spread_left = 1e9
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	hauler.goal = 1
	# One thing lies on the ground, two on level 1's planks.
	var ground: MeshInstance2D = _lay(Vector2(700, Main.RULES.ground_y + 10.0))
	var deep: Array[MeshInstance2D] = []
	for x: float in [560.0, 600.0]:
		deep.append(_lay(Vector2(x, _main.pit.level_y(1) + 10.0)))
	assert_eq(_main.debris.lying_on(0), 1)
	assert_eq(_main.debris.lying_on(1), 2)
	var climbed_with_load: Array[bool] = [false]
	var on_ladder: Callable = func() -> void:
		if (
			hauler.is_climbing()
			and hauler.carried() > 0
			and hauler.position.y < _main.pit.level_y(1)
		):
			climbed_with_load[0] = true
	get_tree().process_frame.connect(on_ladder)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 2
	assert_true(await wait_until(home, 60.0), "the load from level 1 never came home")
	get_tree().process_frame.disconnect(on_ladder)
	assert_true(climbed_with_load[0], "it climbed the ladder with its load")
	assert_true(ground.has_meta(Debris.LYING), "it left the ground's thing to the ground's haulers")
	assert_eq(_main.debris.lying_on(1), 0)


func test_things_knocked_loose_below_land_on_that_levels_planks() -> void:
	_open(1)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var grid: MountainGrid = _main.mountain.grid
	var at: Vector2i = Vector2i(0, _main.pit.level_row(1) + 2)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(at))
	var flyer: MeshInstance2D = _main.mountain.copy_of(at)
	assert_true(_main.mountain.remove(at))
	_main._on_loose(kind, flyer)
	var down: Callable = func() -> bool: return _main.debris.lying_on(1) == 1
	assert_true(await wait_until(down, 5.0), "it never came to rest on level 1")
	assert_between(flyer.position.y, _main.pit.level_y(1), _main.pit.level_y(1) + 40.0)
	assert_gte(flyer.position.x, _main.pit.left_edge(1), "not past the shaft's far wall")


func test_builders_put_up_a_ladder_when_raccoons_wait_and_take_it_down_when_unused() -> void:
	_open(1)
	_main.spread_left = 1e9
	var rules: PitRules = Main.PIT.duplicate()
	rules.ladder_build_seconds = 2.0
	rules.ladder_idle_seconds = 3.0
	_main.pit.rules = rules
	GearKit.add(_main.upgrades, &"ladders")
	await wait_process_frames(1)
	# The ladder is full: two raccoons are on it and a third has to wait.
	_main.pit.enter(1)
	_main.pit.enter(2)
	assert_true(is_nan(_main.pit.enter(3)))
	await wait_process_frames(2)
	assert_eq(_main.pit.ladders.size(), 2, "the builders start another ladder")
	for builder: Builder in _main.builders:
		assert_true(builder.is_building(), "and come over to the shaft")
	var up: Callable = func() -> bool: return _main.pit.standing() == 2
	assert_true(await wait_until(up, 6.0), "the second ladder never stood")
	_main.pit.leave(1)
	_main.pit.leave(2)
	var gone: Callable = func() -> bool: return _main.pit.ladders.size() == 1
	assert_true(await wait_until(gone, 10.0), "the unused ladder stayed")
	await wait_process_frames(1)
	for builder: Builder in _main.builders:
		assert_false(builder.is_building(), "nothing left to build")


func test_more_ladders_and_quicker_climbing_show() -> void:
	_open(1)
	var ladders: int = _main.pit.most_ladders()
	GearKit.add(_main.upgrades, &"ladders")
	assert_eq(_main.pit.most_ladders(), ladders + 1)
	var speed: float = _main.pit.climb_speed()
	GearKit.add(_main.upgrades, &"quick_climb")
	assert_gt(_main.pit.climb_speed(), speed)


## The tree with levels 1 to `count` standing (as if dug long ago), and room for a bigger crew.
func _open(count: int) -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels["tents"] = 3
	for i: int in count:
		levels["level_%d" % (i + 1)] = 1
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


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
