extends GutTest
## Spec 07 §8 (#114): underground, nobody walks on air. Every open level has a floor drawn under it
## (planks on packed junk) from the shaft's far wall to its face, and every raccoon and bear that
## stands on a level below the ground stands on that drawn floor.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0
## The camera looks at the shaft and the first two levels.
const LOOK_AT: Vector2 = Vector2(700.0, 1500.0)

var _main: Main


func before_each() -> void:
	seed(114)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_every_open_level_has_a_floor_drawn_from_the_shaft_to_its_face() -> void:
	_open(2)
	_look()
	await wait_process_frames(2)
	for level: int in range(1, _main.pit.levels()):
		var drawn: Vector2 = _main.shaft.floor_drawn(level)
		var walkway: Vector2 = _main.shaft.walkway(level)
		assert_gt(drawn.y, drawn.x, "level %d has a floor" % level)
		assert_almost_eq(drawn.x, walkway.x, 0.01, "from the shaft's far wall")
		assert_almost_eq(drawn.y, walkway.y, 0.01, "to the face")


func test_everyone_standing_below_the_ground_stands_on_a_drawn_floor() -> void:
	_open(2)
	for i: int in 4:
		assert_true(_main.buy(Upgrades.Item.SMASHER))
		assert_true(_main.buy(Upgrades.Item.HAULER))
	_main._add_big(Main.RULES.face_x - 100.0)
	for i: int in 4:
		_main.spread_crew()
	_look()
	var checked: Array[int] = [0]
	var on_air: Array[String] = []
	var watch: Callable = func() -> void:
		for gremlin: Gremlin in _main.everyone():
			if gremlin.level < 1 or gremlin.is_climbing() or gremlin.is_riding():
				continue
			if absf(gremlin.position.y - gremlin.floor_y) > 0.5:
				continue
			checked[0] += 1
			var drawn: Vector2 = _main.shaft.floor_drawn(gremlin.level)
			var x: float = gremlin.position.x
			# Out of view the floor is not drawn (culled), only laid: from the wall to the face.
			var seen: Rect2 = _main.shaft.view.grow(-_main.mountain.grid.rules.cell)
			if x < seen.position.x or x > seen.end.x:
				drawn = _main.shaft.walkway(gremlin.level)
			if x < drawn.x or x > drawn.y:
				on_air.append("level %d at x %.0f, floor %s" % [gremlin.level, x, drawn])
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var enough: Callable = func() -> bool: return checked[0] >= 600
	assert_true(await wait_until(enough, 40.0), "raccoons worked below the ground")
	get_tree().process_frame.disconnect(watch)
	assert_eq(on_air, [] as Array[String], "nobody stood on air")


## Levels 1 to `count` open, with ladders, as if bought and dug long ago.
func _open(count: int) -> void:
	var tree: SkillTree = _main.upgrades.tree
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "big_mallet": 1, "ladders": 1}, true)
	for i: int in count:
		levels["level_%d" % (i + 1)] = 1
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## The camera on the shaft and the first two levels, at the nearest whole stop that shows them.
func _look() -> void:
	_main.camera.zoom = Vector2.ONE
	_main.camera.position = LOOK_AT
