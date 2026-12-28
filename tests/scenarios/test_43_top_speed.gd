extends GutTest
## Spec 07 §7 (#119): raccoons never look frantic. With every walking and tool upgrade bought (far
## past the top speeds), a hauler never walks faster than its top speed and a smasher never swings
## faster than its; the upgrades past it show as bigger loads and stronger hits instead. Only the paved
## road makes raccoons on it faster again (spec 08b §7, test_63).

const PATH: String = "user://test_43_top_speed.dat"
const RICH: int = 2_000_000_000
const SHORT_ROAD_HOME: float = -300.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")
const FAST: Dictionary = {
	"workshop": 1,
	"factory": 1,
	"quick_feet": 3,
	"lanterns": 2,
	"paved_road": 2,
	"big_mallet": 1,
	"pickaxe": 1,
	"drill": 1,
}

var _main: Main


func before_each() -> void:
	seed(119)
	SaveFile.erase(PATH)
	_main = MAIN.instantiate()
	_main.save_path = PATH
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	_main.crew.pile_limit = 1000
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.stock.diamonds = RICH
	_main.spread_left = 1e9
	await wait_physics_frames(2)
	GearKit.give(_main.upgrades, FAST)
	_main.upgrades.changed.emit()


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_a_fully_upgraded_hauler_walks_at_its_top_speed_and_carries_more() -> void:
	var gear: Upgrades = _main.upgrades
	assert_gt(gear.tree.factor(&"walk"), Main.SHOP.walk_top, "bought far past the top")
	var hauler: Hauler = _main.hauler
	var top: float = Main.CREW.walk_speed * Main.SHOP.walk_top
	var fastest: Array[float] = [0.0]
	# Its own position (the world shakes a little with every hit). `process_frame` comes before
	# the crew moves: the step since the last call took the last frame's time.
	var last: Array[float] = [hauler.position.x, 0.0]
	var track: Callable = func() -> void:
		if last[1] > 0.0 and not hauler.is_riding():
			# The paved road makes it faster again (spec 08b §7): that is test_63.
			var road: float = gear.factor(&"road") if hauler.on_road() else 1.0
			var speed: float = absf(hauler.position.x - last[0]) / last[1] / road
			fastest[0] = maxf(fastest[0], speed)
		last[0] = hauler.position.x
		last[1] = get_process_delta_time()
	get_tree().process_frame.connect(track)
	Engine.time_scale = 2.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived > arrived
	assert_true(await wait_until(home, 60.0), "the hauler never brought a load home")
	get_tree().process_frame.disconnect(track)
	assert_lte(fastest[0], top * 1.02, "never faster than the top speed")
	assert_gt(fastest[0], top * 0.9, "it does walk at the top speed")
	assert_gt(hauler.capacity(), Main.CREW.carry, "bigger loads")
	assert_eq(hauler.capacity(), gear.carry(Main.CREW.carry))
	assert_gt(gear._load_factor(), 1.5, "the walking upgrades past the top went into the load")


func test_a_fully_upgraded_smasher_swings_at_its_top_speed_and_hits_harder() -> void:
	var gear: Upgrades = _main.upgrades
	assert_lt(gear.tree.factor(&"tool"), Main.SHOP.swing_top, "bought far past the top")
	var smasher: Smasher = _main.smasher
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var hits: Array[float] = []
	var clock: Array[float] = [0.0]
	var tick: Callable = func() -> void: clock[0] += get_process_delta_time()
	var note: Callable = func(_at: Vector2) -> void: hits.append(clock[0])
	get_tree().process_frame.connect(tick)
	smasher.hit.connect(note)
	Engine.time_scale = 2.0
	var enough: Callable = func() -> bool: return hits.size() >= 6
	assert_true(await wait_until(enough, 30.0), "the smasher never swung")
	get_tree().process_frame.disconnect(tick)
	smasher.hit.disconnect(note)
	var swing: float = Main.CREW.windup_seconds + Main.CREW.leap_seconds + Main.CREW.back_seconds
	var shortest: float = INF
	for i: int in range(1, hits.size()):
		shortest = minf(shortest, hits[i] - hits[i - 1])
	assert_gte(shortest, swing * Main.SHOP.swing_top * 0.95, "never faster than the top speed")
	var bare: float = Main.CREW.things_per_hit * gear.tree.factor(&"hit_things")
	assert_gt(gear.things_per_hit(Main.CREW.things_per_hit), bare, "every hit knocks more loose")
