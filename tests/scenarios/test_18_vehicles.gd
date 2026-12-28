extends GutTest
## Spec 04 (#52): trucks and diggers can be bought in the Machines menu once the factory stands, and
## do their own job. A truck loads the pile at the foot of the mountain, drives home and tips its
## load into the press; more trucks drive as a convoy; a digger scoops straight into a waiting
## truck. Every level shows on every vehicle of its kind.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is the last
## test here).
const SHORT_ROAD_HOME: float = 90.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	seed(52)
	Engine.time_scale = 1.0
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_grid = _main.mountain.grid
	# Only the vehicles move things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_trucks_and_diggers_wait_for_the_factory() -> void:
	assert_false(_main.buy(Upgrades.Item.TRUCK), "not before the factory")
	GearKit.give(_main.upgrades, {"workshop": 1})
	_main.menus.open(Menus.Page.MACHINES)
	var truck_card: Card = _main.menus.machines_page.cards[&"truck"]
	var digger_card: Card = _main.menus.machines_page.cards[&"digger"]
	assert_false(truck_card.picture.lit, "trucks wait for the factory")
	assert_string_contains(truck_card.wait_label.text, "era 3")
	_factory()
	_main.menus.refresh()
	assert_true(truck_card.picture.lit, "the factory opens trucks")
	assert_string_contains(truck_card.buy_button.text, Short.number(Main.SHOP.truck_price))
	assert_false(truck_card.upgrade_button.visible, "no levels before the first truck")
	assert_true(digger_card.picture.lit)
	assert_false(digger_card.buy_button.disabled, "a digger works without a truck too")
	truck_card.chosen.emit()
	assert_eq(_main.trucks.size(), 1, "bought from its card")
	assert_almost_eq(
		_main.trucks[0].position.x, SHORT_ROAD_HOME + Camp.FACTORY_X, 1.0, "out of the factory"
	)
	_main.menus.refresh()
	assert_true(truck_card.upgrade_button.visible)
	assert_string_contains(truck_card.upgrade_button.text, Main.SHOP.truck_level_names[0])
	assert_false(digger_card.buy_button.disabled, "now a digger can be bought")
	digger_card.chosen.emit()
	assert_eq(_main.diggers.size(), 1)
	assert_true(_main.menus.bar_badges[Menus.Page.MACHINES].visible, "more can be bought")


func test_a_truck_loads_the_pile_drives_home_and_tips_it_into_the_press() -> void:
	_factory()
	await _pile(20)
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	var truck: Truck = _main.trucks[0]
	# It drives out from the factory; start it at the pile so that the test does not wait for that.
	truck.position.x = truck.front_x() - 200.0
	var heard: Array[StringName] = []
	_main.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	var loads: Array[int] = []
	truck.delivered.connect(func(kinds: Array[StringName]) -> void: loads.append(kinds.size()))
	var most: int = 0
	var wrong: int = 0
	var diamonds: int = _main.stock.diamonds
	for frame: int in 60 * 20:
		await wait_process_frames(1)
		var everywhere: int = _main.stock.arrived + _main.debris.count() + truck.carried()
		if everywhere != _grid.removed_count:
			wrong += 1
		most = maxi(most, truck.carried())
		if not loads.is_empty():
			break
	assert_eq(wrong, 0, "nothing is lost or doubled")
	assert_eq(loads.size(), 1, "it came home")
	assert_gt(most, 1, "it loaded several things")
	assert_eq(loads[0], most, "and tipped them all into the press")
	assert_eq(_main.stock.arrived, most)
	assert_gt(_main.stock.diamonds, diamonds, "the press made diamonds")
	assert_has(heard, Sounds.HONK, "it honks as it sets off")
	var press: float = SHORT_ROAD_HOME + Truck.HOME_BACK
	var back: float = truck.position.x + (Truck.BED_FRONT - truck.bed_length()) * Truck.SIZE
	assert_almost_eq(back, press, 3.0, "the back of the bed is over the press")


## Fair work (#145): trucks and diggers work on the ground. What has lain longest may lie down in the
## pit; they do not stand above it while the pile on the ground waits.
func test_what_lies_in_the_pit_does_not_call_the_vehicles_away() -> void:
	GearKit.give(_main.upgrades, {"workshop": 1, "factory": 1, "level_1": 1})
	_main._show_base()
	var cell: Vector2i = Vector2i(930, _grid.height(930) - 1)
	var deep: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell, true))
	deep.position = Vector2(
		_grid.rules.face_x - 1500.0, _main.debris.ground_y + _main.pit.spacing()
	)
	_main.debris.lay(deep)
	assert_eq(_main.debris.lying_on(1), 1, "it lies on level 1")
	await _pile(20)
	assert_eq(_main.debris.oldest_lying(), deep, "longer than all on the ground")
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	var truck: Truck = _main.trucks[0]
	truck.position.x = truck.front_x() - 200.0
	var loaded: Callable = func() -> bool: return truck.carried() >= 3
	assert_true(await wait_until(loaded, 20.0), "the truck loads the pile on the ground")
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	var digger: Digger = _main.diggers[0]
	var digs_at: float = digger._spot() + digger.dig_spot()
	assert_gt(digs_at, deep.position.x + 500.0, "the digger goes to the pile on the ground")


func test_several_trucks_drive_as_a_convoy() -> void:
	_factory()
	for i: int in 3:
		assert_true(_main.buy(Upgrades.Item.TRUCK))
	var closest: float = INF
	# They all roll out of the same door: each waits there until the one before is a gap ahead.
	await wait_seconds(Main.CREW.convoy_gap * 2.0 / _main.trucks[0].speed() + 0.5)
	for frame: int in 60 * 3:
		await wait_process_frames(1)
		for a: Truck in _main.trucks:
			for b: Truck in _main.trucks:
				if a != b and a.lane == b.lane:
					closest = minf(closest, absf(a.position.x - b.position.x))
	var xs: Array[float] = []
	for truck: Truck in _main.trucks:
		xs.append(truck.position.x)
	xs.sort()
	assert_gte(closest, Main.CREW.convoy_gap - 1.0, "they keep their distance")
	assert_lt(xs[2] - xs[0], Main.CREW.convoy_gap * 2.5, "and drive close behind each other")
	assert_gt(xs[0], SHORT_ROAD_HOME + Camp.FACTORY_X + 500.0, "all of them drove out")


func test_a_digger_scoops_straight_into_a_waiting_truck() -> void:
	_factory()
	await _pile(40)
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	var truck: Truck = _main.trucks[0]
	var digger: Digger = _main.diggers[0]
	truck.position.x = truck.front_x() - 400.0
	digger.position.x = truck.position.x + 300.0
	var jumps: Array[int] = []
	var last: Array[int] = [0]
	var watch: Callable = func() -> void:
		if truck.carried() - last[0] > 1:
			jumps.append(truck.carried() - last[0])
		last[0] = truck.carried()
	get_tree().process_frame.connect(watch)
	var scooped: Array[Vector2] = []
	digger.scooped.connect(func(at: Vector2) -> void: scooped.append(at))
	var done: Callable = func() -> bool: return not jumps.is_empty()
	assert_true(await wait_until(done, 12.0), "the digger never filled the truck")
	get_tree().process_frame.disconnect(watch)
	assert_false(scooped.is_empty(), "it scooped from the pile")
	assert_lte(jumps[0], _main.diggers[0].bucket(), "one bucket at a time")
	assert_eq(digger.chosen_truck(), truck)
	assert_almost_eq(
		truck.bed_middle(), digger.position.x + Digger.dump_spot(), Digger.DUMP_REACH, "behind it"
	)


func test_every_level_shows_on_every_vehicle_of_its_kind() -> void:
	_factory()
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	await wait_process_frames(2)
	var trucks: Array[Truck] = _main.trucks
	for level: int in Main.SHOP.truck_level_prices.size():
		var looks: Array[int] = _truck_rows(trucks[0])
		var bed: int = trucks[0].bed()
		var speed: float = _main.trucks[0].speed()
		assert_true(_main.buy(Upgrades.Item.TRUCK_LEVEL), "level %d" % (level + 1))
		await wait_process_frames(2)
		assert_true(bed < trucks[0].bed() or speed < _main.trucks[0].speed(), "it helps")
		for truck: Truck in trucks:
			assert_ne(_truck_rows(truck), looks, "level %d shows on every truck" % (level + 1))
	assert_false(_main.buy(Upgrades.Item.TRUCK_LEVEL), "every level bought")
	var digger: Digger = _main.diggers[0]
	for level: int in Main.SHOP.digger_level_prices.size():
		var bucket: int = _row(digger._bucket)
		var size: int = _main.diggers[0].bucket()
		assert_true(_main.buy(Upgrades.Item.DIGGER_LEVEL))
		await wait_process_frames(2)
		assert_gt(_main.diggers[0].bucket(), size)
		assert_gt(_row(digger._bucket), bucket, "a bigger bucket")
	_main.zoom_to(0.1)
	await wait_process_frames(2)
	assert_true(trucks[0]._dot.visible, "far out a truck is a block")
	assert_false(trucks[0]._rig.visible)
	assert_true(digger._dot.visible)


## The balance check trusts a model; a real truck on the long road drives home about as fast as
## the model says.
func test_the_balance_model_knows_how_long_a_truck_drives() -> void:
	remove_child(_main)
	_main.free()
	_main = MAIN.instantiate()
	add_child_autofree(_main)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	_factory()
	await _pile(10)
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	var truck: Truck = _main.trucks[0]
	truck.position.x = truck.front_x() - 200.0
	var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, _main.upgrades)
	Engine.time_scale = 4.0
	var clock: Array[float] = [0.0]
	var tick: Callable = func() -> void: clock[0] += get_process_delta_time()
	get_tree().process_frame.connect(tick)
	var times: Array[float] = []
	truck.set_off.connect(func(_at: Vector2) -> void: times.append(clock[0]))
	truck.delivered.connect(func(_kinds: Array[StringName]) -> void: times.append(clock[0]))
	var done: Callable = func() -> bool: return times.size() >= 2
	assert_true(await wait_until(done, 120.0), "it never came home")
	get_tree().process_frame.disconnect(tick)
	var drive: float = times[1] - times[0]
	var expected: float = model.road() / _main.trucks[0].speed() + Main.CREW.tip_seconds / 2.0
	gut.p("a real drive home: %.1f s, the model: %.1f s" % [drive, expected])
	assert_almost_eq(drive, expected, expected * 0.2)


## The rows of a truck's body and bed pictures it shows: its bed size and engine.
func _truck_rows(truck: Truck) -> Array[int]:
	return [_row(truck._body), _row(truck._bed)]


## The row of its sheet a part shows.
func _row(part: Sprite2D) -> int:
	return part.frame / part.hframes


## The factory stands, as if built long ago.
func _factory() -> void:
	GearKit.give(_main.upgrades, {"workshop": 1, "factory": 1})
	_main._show_base()


## Knocks about this many things loose at the foot of the mountain and waits until they lie.
func _pile(most: int) -> void:
	var foot: Vector2 = _grid.centre(Vector2i(_grid.face(0), 0))
	_main.mountain.loosen(foot, 400.0, most, _main._on_loose, true)
	var lying: Callable = func() -> bool: return _main.debris.count() == _main.debris.lying_count()
	await wait_until(lying, 5.0)
