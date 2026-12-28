extends GutTest
## Spec 05, step 5 (#74): the vehicles are pixel art and every animation of spec 05 §7 plays while
## they do that thing: the haulers push their carts; the truck's wheels turn, its bed bounces,
## exhaust puffs, it honks and tips its bed up into the press; the digger's tracks roll, its arm
## swings down, scoops, lifts and empties; the catapult winds back, flings and wobbles. Far away
## each one is a block in its colour.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about vehicles.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	seed(74)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_grid = _main.mountain.grid
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func test_a_truck_rolls_puffs_honks_and_tips_its_bed_into_the_press() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_factory()
	await _pile(12)
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	var truck: Truck = _main.trucks[0]
	truck.position.x = truck.front_x() - 900.0
	var rest_y: float = Truck.CHASSIS_TOP * Truck.SIZE
	var wheels: Dictionary[int, bool] = {}
	var puffs: Dictionary[int, bool] = {}
	var heap: Dictionary[int, bool] = {}
	var tipping: Array[int] = []
	var seen: Dictionary[String, bool] = {}
	var square: Array[bool] = [true]
	var watch: Callable = func() -> void:
		var column: int = truck._body.frame % PixelArt.TRUCK_COLUMNS
		if truck._moving:
			wheels[column % 2] = true
			if truck._bed.position.y < rest_y:
				seen["bed bounced"] = true
			if truck._rig.position.y < 0.0:
				seen["body bounced"] = true
		if column >= 2:
			seen["honked"] = true
		puffs[truck._puff.frame] = true
		var bed: int = truck.bed_column()
		if bed <= PixelArt.HEAP_STEPS:
			heap[bed] = true
		elif tipping.is_empty() or tipping.back() != bed:
			tipping.append(bed)
		square[0] = (
			square[0]
			and absf(truck.scale.x) == 1.0
			and truck.scale.y == 1.0
			and truck._rig.rotation == 0.0
			and truck._bed.rotation == 0.0
		)
	get_tree().process_frame.connect(watch)
	var loads: Array[int] = []
	truck.delivered.connect(func(kinds: Array[StringName]) -> void: loads.append(tipping.size()))
	var done: Callable = func() -> bool:
		return not loads.is_empty() and truck.state == Truck.State.OUT
	assert_true(await wait_until(done, 40.0), "it came home, tipped its load and set off again")
	get_tree().process_frame.disconnect(watch)
	assert_eq(wheels.size(), 2, "the wheels turned")
	assert_true(seen.has("body bounced") and seen.has("bed bounced"), "it bounced: %s" % [seen])
	assert_eq(puffs.size(), PixelArt.PUFF_FRAMES, "every puff of the exhaust")
	assert_true(seen.has("honked"), "it honked as it set off")
	assert_true(heap.has(0) and heap.size() > 2, "the heap in the bed grew: %s" % [heap.keys()])
	var loaded_top: int = PixelArt.HEAP_STEPS + PixelArt.TIP_PICTURES
	var empty_top: int = loaded_top + PixelArt.TIP_PICTURES
	var going_up: Array[int] = []
	for step: int in PixelArt.TIP_PICTURES:
		going_up.append(PixelArt.HEAP_STEPS + 1 + step)
	assert_eq(tipping.slice(0, PixelArt.TIP_PICTURES), going_up, "up it goes, the load sliding out")
	assert_has(tipping, empty_top, "at the top it is empty")
	assert_eq(tipping.back(), loaded_top + 1, "and comes down empty")
	assert_eq(loads[0], tipping.find(loaded_top) + 1, "the load went in at the top")
	assert_true(square[0], "never turned or stretched, so its pixels stay whole")


func test_a_digger_rolls_swings_down_scoops_lifts_and_empties_into_the_truck() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_factory()
	await _pile(40)
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	var truck: Truck = _main.trucks[0]
	var digger: Digger = _main.diggers[0]
	truck.position.x = truck.front_x() - 400.0
	digger.position.x = truck.position.x - 200.0
	var tracks: Dictionary[int, bool] = {}
	var beacon: Dictionary[int, bool] = {}
	var scoops: Array[Digger.Scoop] = []
	var lowest: Array[float] = [-INF]
	var highest: Array[int] = [PixelArt.DIGGER_ANGLE_COUNT]
	var on_pixels: Array[bool] = [true]
	var watch: Callable = func() -> void:
		if digger.state == Digger.State.DRIVE:
			tracks[digger._body.frame % 2] = true
		beacon[digger._body.frame / 2] = true
		var scoop: Digger.Scoop = digger.scoop_shown()
		if scoops.is_empty() or scoops.back() != scoop:
			scoops.append(scoop)
		if digger.state == Digger.State.SCOOP:
			lowest[0] = maxf(lowest[0], digger.bucket_at().y)
			highest[0] = mini(highest[0], digger.arm_picture())
		var pixels: Vector2 = digger._bucket.position / PixelArt.ART
		on_pixels[0] = on_pixels[0] and pixels == pixels.round()
	get_tree().process_frame.connect(watch)
	var filled: Callable = func() -> bool: return truck.carried() > 0
	assert_true(await wait_until(filled, 15.0), "the digger never filled the truck")
	await wait_seconds(Main.CREW.scoop_seconds)
	get_tree().process_frame.disconnect(watch)
	assert_eq(tracks.size(), 2, "its tracks rolled")
	assert_eq(beacon.size(), 2, "its beacon blinked")
	var down: float = (Digger.PIVOT.y + sin(Digger.DOWN_ANGLE) * Digger.BOOM) * Digger.SIZE
	assert_gte(lowest[0], digger.position.y + down - 1.0, "the arm swung down to the pile")
	var over: int = PixelArt.angle_picture(
		Digger.OVER_ANGLE, PixelArt.DIGGER_ANGLES, PixelArt.DIGGER_ANGLE_COUNT
	)
	assert_eq(highest[0], over, "and up and over its cab")
	var full: int = scoops.find(Digger.Scoop.FULL)
	assert_gt(full, -1, "it scooped things up: %s" % [scoops])
	assert_eq(scoops[full + 1], Digger.Scoop.TIPPING, "lifted them and tipped them out")
	assert_eq(scoops[full + 2], Digger.Scoop.EMPTY, "then the bucket is empty")
	assert_true(on_pixels[0], "the bucket hangs on whole art pixels")


func test_the_catapult_rolls_winds_back_flings_and_wobbles() -> void:
	_factory()
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var catapult: Catapult = _main.catapults[0]
	var daredevil: Daredevil = _main.daredevils[0]
	catapult.position.x = catapult.stand_x() - 120.0
	# Its raccoon climbs in with it.
	await wait_process_frames(2)
	var rest: int = PixelArt.angle_picture(
		Catapult.REST_ANGLE, PixelArt.CATAPULT_ANGLES, PixelArt.CATAPULT_ANGLE_COUNT
	)
	var wheels: Dictionary[int, bool] = {}
	var shook: Dictionary[Catapult.State, bool] = {}
	var lowest: Array[int] = [rest]
	var highest: Array[int] = [rest]
	var in_cup: Array[bool] = [true]
	var watch: Callable = func() -> void:
		if catapult.state == Catapult.State.LOAD and catapult.position.x < catapult.stand_x():
			wheels[catapult._body.frame % 2] = true
		if catapult._rig.position.x != 0.0:
			shook[catapult.state] = true
		lowest[0] = mini(lowest[0], catapult.angle_picture())
		highest[0] = maxi(highest[0], catapult.angle_picture())
		if daredevil.is_ready():
			in_cup[0] = in_cup[0] and daredevil.position.distance_to(catapult.cup()) < 14.0
	get_tree().process_frame.connect(watch)
	var flung: Array[int] = [0]
	catapult.flung.connect(func(_at: Vector2) -> void: flung[0] += 1)
	var settled: Callable = func() -> bool:
		return flung[0] > 0 and catapult.state == Catapult.State.LOAD
	assert_true(await wait_until(settled, 15.0), "it flung its raccoon and settled")
	get_tree().process_frame.disconnect(watch)
	assert_eq(wheels.size(), 2, "its wheels turned as it rolled up")
	var wound: int = PixelArt.angle_picture(
		Catapult.WOUND_ANGLE, PixelArt.CATAPULT_ANGLES, PixelArt.CATAPULT_ANGLE_COUNT
	)
	assert_eq(lowest[0], wound, "the arm wound back")
	var top: int = PixelArt.angle_picture(
		Catapult.FLUNG_ANGLE, PixelArt.CATAPULT_ANGLES, PixelArt.CATAPULT_ANGLE_COUNT
	)
	assert_gte(highest[0], top, "and flung all the way up")
	assert_true(shook.has(Catapult.State.WIND), "it strained winding up")
	assert_true(shook.has(Catapult.State.RETURN), "and wobbled after the fling")
	assert_eq(catapult._rig.position.x, 0.0, "then stood still")
	assert_true(in_cup[0], "the raccoon sat in the cup")


func test_a_hauler_pushes_its_cart_in_front_whichever_way_it_walks() -> void:
	var hauler: Hauler = _main.hauler
	_main.upgrades.load_save({"CART": 1})
	var cart: Sprite2D = hauler._cart
	var wheels: Dictionary[int, bool] = {}
	var ways: Dictionary[bool, bool] = {}
	var wrong: Array[int] = [0]
	var watch: Callable = func() -> void:
		if not cart.visible:
			return
		ways[cart.flip_h] = true
		if cart.flip_h != hauler._sprite.flip_h:
			wrong[0] += 1
		if hauler._anim == PixelArt.Anim.PUSH:
			wheels[cart.frame % 2] = true
		for node: Node2D in hauler._load.get_children():
			var ahead: float = node.global_position.x - hauler.global_position.x
			if ahead * hauler._facing <= 0.0:
				wrong[0] += 1
	get_tree().process_frame.connect(watch)
	var both: Callable = func() -> bool:
		return ways.size() == 2 and wheels.size() == 2 and hauler.carried() > 0
	assert_true(await wait_until(both, 30.0), "pushed it both ways: %s %s" % [ways, wheels])
	await wait_seconds(1.0)
	get_tree().process_frame.disconnect(watch)
	assert_eq(wrong[0], 0, "the cart and what is in it are always in front of it")
	assert_eq(cart.frame / cart.hframes, 1, "the small handcart")
	_main.upgrades.load_save({"CART": 2})
	await wait_process_frames(2)
	assert_eq(cart.frame / cart.hframes, 2, "the big wagon")
	hauler.bonk(1.0, 1.0)
	await wait_process_frames(2)
	assert_false(cart.visible, "a bonked hauler lets go of it")


func test_far_away_every_vehicle_is_a_block_in_its_colour() -> void:
	_factory()
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var zoom: float = _main.pixels.zoom_of(1) * 0.5
	_main.zoom_to(zoom)
	await wait_process_frames(2)
	var blocks: Dictionary[Vehicle, Array] = {
		_main.trucks[0]: [Truck.BLUE, Truck.DOT_BLOCK],
		_main.diggers[0]: [Digger.YELLOW, Digger.DOT_BLOCK],
		_main.catapults[0]: [Catapult.WOOD, Catapult.DOT_BLOCK],
	}
	for vehicle: Vehicle in blocks:
		assert_true(vehicle._dot.visible)
		assert_false(vehicle._rig.visible)
		assert_eq(vehicle._dot.modulate, blocks[vehicle][0])
		assert_eq(vehicle._dot.scale, blocks[vehicle][1] * Gremlin.dot_size)
	_main.zoom_to(_main.pixels.zoom_of(2))
	await wait_process_frames(2)
	for vehicle: Vehicle in blocks:
		assert_true(vehicle._rig.visible, "close up the pictures are back")
		assert_false(vehicle._dot.visible)


## The factory stands, as if built long ago.
func _factory() -> void:
	_main.upgrades.tree.load_save({"workshop": 1, "factory": 1})
	_main._show_base()


## Knocks about this many things loose at the foot of the mountain and waits until they lie.
func _pile(most: int) -> void:
	var foot: Vector2 = _grid.centre(Vector2i(_grid.face(0), 0))
	_main.mountain.loosen(foot, 400.0, most, _main._on_loose, true)
	var lying: Callable = func() -> bool: return _main.debris.count() == _main.debris.lying_count()
	await wait_until(lying, 5.0)
