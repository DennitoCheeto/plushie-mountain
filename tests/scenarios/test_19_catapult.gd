extends GutTest
## Spec 04 (#29): the gremlin catapult can be bought in the Machines menu once the factory stands,
## and flings its daredevil gremlin high up the mountain. Where it lands it blasts a crater: the
## things pour down to the foot, and the slope starts sliding. Its levels show.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying.
const SHORT_ROAD_HOME: float = 90.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	seed(29)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_grid = _main.mountain.grid
	# Only the catapult digs here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func test_the_catapult_waits_for_the_factory_and_brings_its_own_gremlin() -> void:
	assert_false(_main.buy(Upgrades.Item.CATAPULT), "not before the factory")
	_main.menus.open(Menus.Page.MACHINES)
	var card: Card = _main.menus.machines_page.cards[&"catapult"]
	assert_false(card.picture.lit)
	_factory()
	_main.menus.refresh()
	assert_true(card.picture.lit, "the factory opens it")
	assert_string_contains(card.buy_button.text, Short.number(Main.SHOP.catapult_price))
	var crew: int = _main.upgrades.gremlins()
	card.chosen.emit()
	assert_eq(_main.catapults.size(), 1, "bought from its card")
	assert_eq(_main.daredevils.size(), 1, "with its gremlin")
	assert_eq(_main.upgrades.gremlins(), crew, "which is not hired and takes no room")
	assert_false(_main.daredevils[0] in _main.bonks.gremlins, "things never bonk it")
	assert_eq(_main.daredevils[0].tint, Daredevil.RED)
	_main.menus.refresh()
	assert_string_contains(card.upgrade_button.text, Main.SHOP.catapult_level_names[0])


func test_it_flings_its_gremlin_up_the_mountain_and_starts_an_avalanche() -> void:
	_factory()
	# Nothing may bounce off a head here: this is about where the crater pours down to.
	_main.bonks.process_mode = Node.PROCESS_MODE_DISABLED
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var catapult: Catapult = _main.catapults[0]
	var daredevil: Daredevil = _main.daredevils[0]
	# It rolls out of the factory; start it at the mountain so that the test does not wait.
	catapult.position.x = catapult.stand_x()
	var foot: float = Main.RULES.face_x + _grid.face(0) * Main.RULES.cell
	var blasts: Array[Vector2] = []
	catapult.blasted.connect(func(at: Vector2, _radius: float) -> void: blasts.append(at))
	var heard: Array[StringName] = []
	_main.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	var highest: Array[float] = [INF]
	var watch: Callable = func() -> void: highest[0] = minf(highest[0], daredevil.position.y)
	get_tree().process_frame.connect(watch)
	var removed: int = _grid.removed_count
	var blasted: Callable = func() -> bool: return not blasts.is_empty()
	assert_true(await wait_until(blasted, 15.0), "it never flung its gremlin")
	assert_gt(blasts[0].x, foot + Main.RULES.cell * 3.0, "up the mountain, behind the foot")
	assert_lt(highest[0], Main.RULES.ground_y - 600.0, "high up")
	assert_gte(_grid.removed_count - removed, 15, "a whole crater comes loose")
	assert_false(_main.mountain.is_still(), "the slope slides")
	assert_has(heard, Sounds.THUD)
	var down: Callable = func() -> bool: return _main.debris.count() == _main.debris.lying_count()
	assert_true(await wait_until(down, 6.0), "everything came down")
	var behind: int = 0
	var lying: Dictionary = _main.debris.to_save()
	for spot: Vector2 in lying["spots"]:
		if spot.x > foot:
			behind += 1
	assert_eq(behind, 0, "the crater's things pour down in front of the foot")
	var again: Callable = func() -> bool: return blasts.size() >= 2
	assert_true(await wait_until(again, 20.0), "it climbed back in and was flung again")
	get_tree().process_frame.disconnect(watch)


func test_its_levels_fling_further_and_reload_faster() -> void:
	_factory()
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var catapult: Catapult = _main.catapults[0]
	await wait_process_frames(2)
	var arm: int = catapult._arm.frame / catapult._arm.hframes
	var body: int = catapult._body.frame / catapult._body.hframes
	var before: Dictionary = catapult.numbers()
	assert_true(_main.buy(Upgrades.Item.CATAPULT_LEVEL), "a longer arm")
	await wait_process_frames(2)
	assert_gt(catapult.numbers()["reach"], before["reach"])
	assert_gt(catapult.numbers()["radius"], before["radius"])
	assert_gt(catapult._arm.frame / catapult._arm.hframes, arm, "the arm is drawn longer")
	assert_true(_main.buy(Upgrades.Item.CATAPULT_LEVEL), "a spring winch")
	await wait_process_frames(2)
	assert_lt(catapult.numbers()["reload"], before["reload"])
	assert_gt(catapult._body.frame / catapult._body.hframes, body, "a big spring shows")
	assert_false(_main.buy(Upgrades.Item.CATAPULT_LEVEL), "every level bought")
	_main.zoom_to(0.1)
	await wait_process_frames(2)
	assert_true(catapult._dot.visible, "far out it is a block")


## The balance check trusts a model; a real catapult flings about as often as it says.
func test_the_balance_model_knows_how_often_it_flings() -> void:
	_factory()
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var catapult: Catapult = _main.catapults[0]
	catapult.position.x = catapult.stand_x()
	# Nobody carries here: without this the full pile would stop it (the test below).
	catapult.debris = null
	Engine.time_scale = 3.0
	var clock: Array[float] = [0.0]
	var tick: Callable = func() -> void: clock[0] += get_process_delta_time()
	get_tree().process_frame.connect(tick)
	var times: Array[float] = []
	catapult.flung.connect(func(_at: Vector2) -> void: times.append(clock[0]))
	var done: Callable = func() -> bool: return times.size() >= 3
	assert_true(await wait_until(done, 60.0), "it did not fling three times")
	get_tree().process_frame.disconnect(tick)
	Engine.time_scale = 1.0
	var cycle: float = (times[2] - times[0]) / 2.0
	var expected: float = Catapult.cycle_seconds(Main.CREW, catapult.numbers()["reload"])
	gut.p("a real round: %.1f s, the model: %.1f s" % [cycle, expected])
	assert_almost_eq(cycle, expected, expected * 0.2)


func after_each() -> void:
	Engine.time_scale = 1.0


## The factory stands, as if built long ago.
func _factory() -> void:
	_main.upgrades.tree.load_save({"workshop": 1, "factory": 1})
	_main._show_base()


## Spec 08 §4 (#145): with a full pile on the ground it waits, like the smashers.
func test_it_waits_while_the_pile_is_full() -> void:
	_factory()
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var catapult: Catapult = _main.catapults[0]
	assert_true(catapult.has_room())
	for i: int in Smasher.pile_limit_of(_main.crew, _main.upgrades):
		var cell: Vector2i = Vector2i(900 + i, _grid.height(900 + i) - 1)
		var node: MeshInstance2D = _main.mountain.copy_of(cell)
		node.position = Vector2(300.0, Main.RULES.ground_y)
		_main.debris.lay(node)
	assert_false(catapult.has_room(), "full")
	catapult.position.x = catapult.stand_x()
	watch_signals(catapult)
	Engine.time_scale = 4.0
	await wait_seconds(Catapult.cycle_seconds(Main.CREW, catapult.numbers()["reload"]))
	Engine.time_scale = 1.0
	assert_signal_not_emitted(catapult, "flung")
