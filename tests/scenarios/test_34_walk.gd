extends GutTest
## Spec 06 §10 (#96): the smoother walk. A raccoon's walk has 8 pictures with a body bob and a
## swinging tail; its feet never slide, whatever speed upgrades it has (fast, it bounds from step to
## step); it pushes off, brakes and turns round in pictures of their own; it climbs a ladder hand
## over hand, a bear holds the rail riding a lift, and a hauler sets its load down at a belt.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0
## How far a foot on the ground moves back from one walking picture to the next: two art pixels.
const PICTURE_WAY: float = 2.0 * PixelArt.ART

var _main: Main
var _tree: SkillTree


## A raccoon that only walks to `target` at `speed`.
class Walker:
	extends Gremlin
	var target: float = 0.0
	var speed: float = 200.0

	func _act(delta: float) -> void:
		_step_towards(target, speed, delta)


func before_each() -> void:
	seed(96)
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
	# Quick builders, so that a test does not wait for a lift or a belt.
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 600.0
	_main.pit.rules = rules
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_the_walk_has_8_pictures_with_a_body_bob_and_a_swinging_tail() -> void:
	assert_eq(PixelArt.raccoon_sheet.count(PixelArt.Anim.WALK), 8)
	var picture: Image = PixelArt.image(PixelArt.RACCOONS)
	var cell: Vector2i = PixelArt.RACCOON_CELL
	var foot: Vector2i = PixelArt.RACCOON_FOOT
	var pictures: Dictionary[PackedByteArray, bool] = {}
	var tops: Dictionary[int, bool] = {}
	var tails: Dictionary[PackedByteArray, bool] = {}
	for step: int in 8:
		var frame: int = PixelArt.raccoon_frame(PixelArt.Kind.HAULER, PixelArt.Anim.WALK, step)
		var at: Vector2i = Vector2i(
			frame % PixelArt.RACCOON_COLUMNS, frame / PixelArt.RACCOON_COLUMNS
		)
		var one: Image = picture.get_region(Rect2i(at * cell, cell))
		pictures[one.get_data()] = true
		tops[one.get_used_rect().position.y] = true
		# The tail is all there is behind the body.
		tails[one.get_region(Rect2i(0, 0, foot.x - 6, cell.y)).get_data()] = true
	assert_eq(pictures.size(), 8, "8 different pictures")
	assert_eq(tops.size(), 2, "the body bobs up and down")
	assert_gte(tails.size(), 4, "the tail swings")


func test_feet_do_not_slide_at_any_speed_and_a_fast_raccoon_bounds() -> void:
	var walker: Walker = _walker()
	var fastest: float = Main.CREW.walk_speed * _most_walk_factor()
	for speed: float in [Main.CREW.walk_speed * 0.4, Main.CREW.walk_speed, 600.0, fastest]:
		walker.speed = speed
		walker.position.x = 0.0
		walker.target = 1e9
		# A fresh walk: its first step starts here.
		walker._strides = 0.0
		# Fine steps of half a world unit, so that every picture is seen.
		var delta: float = 0.5 / speed
		var step_from: float = 0.0
		var half: int = walker.walk_step() / 4
		var highest: float = 0.0
		var on_ground: int = 0
		for i: int in 3000:
			walker._process(delta)
			if walker.walk_step() / 4 != half:
				half = walker.walk_step() / 4
				step_from = walker.position.x
			highest = maxf(highest, walker.hop)
			if walker.hop > 0.01 or walker.anim() != PixelArt.Anim.WALK:
				continue
			on_ground += 1
			# On the ground, its picture is where its feet have got to: two art pixels a picture.
			var walked: float = walker.position.x - step_from
			var wanted: int = mini(floori(walked / PICTURE_WAY), 3)
			if absf(walked - wanted * PICTURE_WAY) > 1.0:
				assert_eq(walker.walk_step() % 4, wanted, "speed %d: feet slide" % speed)
		assert_gt(on_ground, 100, "speed %d: it walked on the ground" % speed)
		var max_strides: float = Gremlin.MAX_STRIDES * Gremlin.STRIDE
		if speed > max_strides * 1.5:
			assert_gt(highest, 8.0, "speed %d: it leaps between steps" % speed)
		elif speed <= max_strides:
			assert_eq(highest, 0.0, "speed %d: it walks, feet on the ground" % speed)


func test_it_pushes_off_brakes_and_turns_round_before_walking_back() -> void:
	var walker: Walker = _walker()
	walker.target = 400.0
	var seen: Array = []
	for i: int in 30:
		walker._process(1.0 / 60.0)
		if seen.is_empty() or seen[-1] != walker.anim():
			seen.append(walker.anim())
	assert_eq(seen.slice(0, 2), [PixelArt.Anim.START, PixelArt.Anim.WALK], "pushes off, walks")
	# It stops: a moment braking, then standing.
	walker.target = walker.position.x
	walker._process(1.0 / 60.0)
	assert_eq(walker.anim(), PixelArt.Anim.STOP, "brakes")
	for i: int in 12:
		walker._process(1.0 / 60.0)
	assert_eq(walker.anim(), PixelArt.Anim.IDLE, "then stands")
	# Back the other way: it turns round on the spot first.
	var at: float = walker.position.x
	walker.target = -400.0
	walker._process(1.0 / 60.0)
	assert_eq(walker.anim(), PixelArt.Anim.TURN, "turns round")
	assert_eq(walker.position.x, at, "standing")
	var turned: Callable = func() -> bool:
		walker._process(1.0 / 60.0)
		return walker.position.x < at
	for i: int in 12:
		if turned.call():
			break
	assert_lt(walker.position.x, at, "then walks back")
	assert_true(walker._sprite.flip_h, "facing its way")


func test_a_hauler_climbs_the_ladder_hand_over_hand() -> void:
	_open()
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	hauler.goal = 1
	_lay(Vector2(600.0, _main.pit.level_y(1) + 10.0))
	var frames: Dictionary[int, bool] = {}
	var other: Array[int] = [0]
	var watch: Callable = func() -> void:
		var between: bool = hauler.position.y > hauler.floor_of(0) + 2.0
		between = between and hauler.position.y < hauler.floor_of(1) - 2.0
		if not (hauler.is_climbing() and between):
			return
		if hauler.anim() == PixelArt.Anim.CLIMB:
			frames[hauler.frame()] = true
		else:
			other[0] += 1
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 1
	assert_true(await wait_until(home, 60.0), "the load from level 1 never came home")
	get_tree().process_frame.disconnect(watch)
	assert_eq(frames.size(), 4, "every climbing picture")
	assert_eq(other[0], 0, "only climbing pictures on the ladder")


func test_a_bear_holds_the_rail_riding_the_lift() -> void:
	await _lift_standing()
	var bear: BigGremlin = _main._add_big(_main.lifts.middle(0) - 200.0)
	bear.goal = 1
	var riding: Array[int] = [0, 0]
	var watch: Callable = func() -> void:
		if bear.is_riding():
			riding[0] += 1
			riding[1] += int(bear.anim() == PixelArt.Anim.RIDE)
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var down: Callable = func() -> bool: return bear.level == 1
	assert_true(await wait_until(down, 40.0), "the bear never rode down")
	get_tree().process_frame.disconnect(watch)
	assert_gt(riding[0], 5, "it rode the lift")
	assert_eq(riding[1], riding[0], "holding the rail all the way")


func test_a_hauler_sets_its_load_down_at_the_belt() -> void:
	await _lift_standing()
	GearKit.add(_main.upgrades, &"crank_belt")
	GearKit.add(_main.upgrades, &"belt")
	var runs: Callable = func() -> bool: return _main.belts.home_running()
	assert_true(await wait_until(runs, 5.0), "the belt never ran")
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	_lay(Vector2(600.0, Main.RULES.ground_y))
	var seen: Dictionary[PixelArt.Anim, bool] = {}
	var watch: Callable = func() -> void: seen[hauler.anim()] = true
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var arrived: int = _main.stock.arrived
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + 1
	assert_true(await wait_until(home, 60.0), "the load never came home")
	get_tree().process_frame.disconnect(watch)
	assert_true(seen.has(PixelArt.Anim.SET), "it set the load down")
	assert_false(seen.has(PixelArt.Anim.DROP), "it did not tip it into the press")


## A raccoon that walks where it is told, on the ground; the test moves it on itself.
func _walker() -> Walker:
	var walker: Walker = Walker.new(Color.WHITE, _main.upgrades)
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(walker)
	return walker


## How many times as fast as at the start haulers walk with every walk upgrade bought.
func _most_walk_factor() -> float:
	var most: float = 1.0
	for id: StringName in _tree.ids():
		var node: SkillNode = _tree.node(id)
		if node.effect == &"walk":
			most *= node.values[-1]
	return most


func _open() -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "workshop": 1, "big_mallet": 1, "ladders": 1, "level_1": 1}, true)
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## Level 1 open and a lift running in the shaft.
func _lift_standing() -> void:
	_open()
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels["lift"] = 1
	GearKit.give(_main.upgrades, levels)
	var up: Callable = func() -> bool: return _main.lifts.reaches(1)
	assert_true(await wait_until(up, 5.0), "the lift never ran")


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
