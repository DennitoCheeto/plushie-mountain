extends GutTest
## Spec 07 §6 (#117): a golem's stomp brings down the wall (things fly out, a slide starts), cracks big
## things in it and shows a ring; its upgrades make it bigger, and a stomp that would do nothing is
## not made (more about golems in test_52). A digger without a free truck scoops anyway and tips its
## bucket onto the nearest belt, or takes it home to the press.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	seed(117)
	Engine.time_scale = 1.0
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	# The stomp as this test was written: balance makes it rarer and narrower (#215).
	_main.crew.stomp_seconds = 2.4
	_main.crew.stomp_columns = 10.0
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_grid = _main.mountain.grid
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_stomp_makes_a_crater_a_slide_a_ring_and_cracks_big_things() -> void:
	var big: Vector2i = _big_thing_at_the_foot()
	var id: int = _grid.id_at(big)
	var golem: Golem = _main._add_golem(0.0)
	golem.position.x = golem.stand_x()
	assert_has(golem.piece(), big, "in its piece of the wall")
	var rings: Array[float] = []
	golem.stomped.connect(
		func(_at: Vector2, radius: float) -> void: rings.append_array([radius, golem.radius()])
	)
	var flew: Array[int] = [0]
	golem.knocked.connect(func(_kind: ThingKind, _flyer: MeshInstance2D) -> void: flew[0] += 1)
	var stomped: Callable = func() -> bool: return not rings.is_empty()
	assert_true(await wait_until(stomped, 10.0), "it never stomped")
	assert_eq(rings[0], rings[1], "a ring as wide as its piece of the wall")
	assert_gt(flew[0], 0, "a crater: things fly out")
	assert_gt(_grid.cracks.get(id, 0) + int(_grid.broken.has(id)), 0, "the big thing cracked")
	var moving: Callable = func() -> bool: return _main.mountain.moving_count() > 0
	assert_true(await wait_until(moving, 1.0), "what lay above the crater comes down")


func test_golem_upgrades_bring_down_a_thicker_wall() -> void:
	var golem: Golem = _main._add_golem(0.0)
	var columns: int = golem.columns()
	var most: int = golem.most()
	GearKit.give(_main.upgrades, {"stomps": 1})
	assert_gt(golem.columns(), columns)
	assert_gt(golem.most(), most)


func test_a_golem_with_nothing_to_do_stands_instead_of_hopping() -> void:
	_main.crew.pile_limit = 0
	var golem: Golem = _main._add_golem(0.0)
	golem.position.x = golem.stand_x()
	for at: Vector2i in golem.piece():
		_main.mountain.crack(at, 1000)
	var stomps: Array[int] = [0]
	var hopped: Array[bool] = [false]
	golem.stomped.connect(func(_at: Vector2, _radius: float) -> void: stomps[0] += 1)
	var watch: Callable = func() -> void: hopped[0] = hopped[0] or golem.hop > 0.0
	Engine.time_scale = 3.0
	await wait_seconds(3.0 * Main.CREW.stomp_seconds)
	assert_false(golem.has_work(), "the pile is full and no big thing is in its piece of the wall")
	assert_eq(stomps[0], 0, "no empty stomp")
	get_tree().process_frame.connect(watch)
	await wait_seconds(Main.CREW.stomp_seconds)
	get_tree().process_frame.disconnect(watch)
	assert_false(hopped[0], "it does not lift its leg either")
	# Room in the pile again: it stomps at once.
	_main.crew.pile_limit = 1000
	var again: Callable = func() -> bool: return stomps[0] > 0
	assert_true(await wait_until(again, 3.0 * Main.CREW.stomp_seconds), "it never stomped again")


func test_a_digger_without_a_truck_takes_its_bucket_home() -> void:
	_factory()
	await _pile(30)
	assert_true(_main.buy(Upgrades.Item.DIGGER), "no truck needed")
	var digger: Digger = _main.diggers[0]
	digger.position.x = _grid.rules.face_x - 600.0
	var hauled: Array[bool] = [false]
	var watch: Callable = func() -> void:
		hauled[0] = hauled[0] or (digger.state == Digger.State.HAUL and digger.carried() > 0)
	get_tree().process_frame.connect(watch)
	var arrived: int = _main.stock.arrived
	Engine.time_scale = 3.0
	var home: Callable = func() -> bool: return _main.stock.arrived > arrived
	assert_true(await wait_until(home, 30.0), "nothing it scooped came home")
	get_tree().process_frame.disconnect(watch)
	assert_true(hauled[0], "it drove off with a full bucket")
	assert_lte(_main.stock.arrived - arrived, digger.bucket(), "one bucket at a time")


func test_a_digger_without_a_truck_tips_its_bucket_onto_the_nearest_belt() -> void:
	_factory()
	await _pile(30)
	var belt: Belt = Belt.new()
	belt.home = true
	belt.build = Pit.Build.UP
	belt.left = _main.belts.press_x
	belt.right = _grid.rules.face_x - 1500.0
	_main.belts.all.append(belt)
	assert_eq(_main.belts.nearest(0, 0.0), belt)
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	var digger: Digger = _main.diggers[0]
	digger.position.x = _grid.rules.face_x - 600.0
	# The press as far away as on the long road.
	digger.home_x = Main.CREW.home_x
	assert_eq(digger.drop_x(), belt.right, "the belt is nearer than the press")
	var on_belt: Array[bool] = [false]
	var watch: Callable = func() -> void:
		on_belt[0] = (on_belt[0] or not _main.belts.home_pile.is_empty() or belt.count() > 0)
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 3.0
	var tipped: Callable = func() -> bool: return on_belt[0]
	assert_true(await wait_until(tipped, 30.0), "it never tipped onto the belt")
	get_tree().process_frame.disconnect(watch)


## The factory stands (era 3): vehicles and golems can be bought.
func _factory() -> void:
	GearKit.give(_main.upgrades, {"workshop": 1, "factory": 1})
	_main._show_base()


## Knocks about this many things loose at the foot of the mountain and waits until they lie.
func _pile(most: int) -> void:
	var foot: Vector2 = _grid.centre(Vector2i(_grid.face(0), 0))
	_main.mountain.loosen(foot, 400.0, most, _main._on_loose, true)
	var lying: Callable = func() -> bool: return _main.debris.count() == _main.debris.lying_count()
	await wait_until(lying, 5.0)


## Takes the front of the lowest row until a big thing lies there; gives its cell.
func _big_thing_at_the_foot() -> Vector2i:
	var at: Vector2i = Mountain.NONE
	for i: int in 5000:
		at = Vector2i(_grid.face(0), 0)
		var id: int = _grid.id_at(at)
		if _grid.is_heavy(id) and not _grid.is_clock(id):
			break
		_grid.remove(at)
		while not _grid.is_settled():
			_grid.settle_step()
	assert_true(_grid.is_heavy(_grid.id_at(at)), "no big thing came to the front")
	_main.look_at_point(_grid.centre(at))
	var view: Rect2 = _main.mountain.view
	_main.mountain.set_view(view, false)
	_main.mountain.set_view(view, true)
	_main.mountain.fill_all()
	return at
