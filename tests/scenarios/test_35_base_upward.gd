extends GutTest
## Spec 06, step 10 (#97): the base grows upward. New levels of the dens, the bunks and the fridge
## tower go on top of each other; each era adds something tall (a water tower, a crane, a chimney
## stack), put up with the garage, the factory and the boiler furnace; raccoons climb ladders and
## ride a small lift at the base to put up and live on the upper levels.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying.
const SHORT_ROAD_HOME: float = 90.0
## Era 3 with the factory standing, and everything before it.
const ERA_3: Dictionary = {"tents": 3, "press": 1, "workshop": 1, "bunk_huts": 1, "factory": 1}

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(97)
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


func _load(levels: Dictionary) -> void:
	_tree.load_save(levels)
	_main._show_base()


func test_new_levels_stack_on_top_where_they_fit() -> void:
	_load({"tents": 3, "press": 1, "workshop": 1, "bunk_huts": 5, "factory": 1, "flats": 5})
	var camp: Camp = _main.camp
	# Three dens in one stack, the bunks three and two, the fridge tower one stack of five.
	var stacks: Dictionary[StringName, Array] = {&"tents": [3], &"bunk_huts": [3, 2], &"flats": [5]}
	for id: StringName in stacks:
		var sizes: Array = camp.stacks(id).map(func(stack: Array) -> int: return stack.size())
		assert_eq(sizes, stacks[id], "%s stack" % id)
		for stack: Array in camp.stacks(id):
			for level: int in stack.size():
				var site: BuildSite = stack[level]
				var top: bool = level == stack.size() - 1
				assert_eq(
					site.look == site.kind, top, "%s %d: only the top shows its roof" % [id, level]
				)
				if level == 0:
					assert_eq(site.position.y, 0.0, "%s: the first level stands on the ground" % id)
					continue
				var below: BuildSite = stack[level - 1]
				assert_eq(
					site.position.x, below.position.x, "%s %d: on top, not beside" % [id, level]
				)
				assert_eq(
					site.position.y,
					below.position.y + below.box().position.y,
					"%s %d: it stands on the deck of the one below" % [id, level]
				)
				assert_true(site.get_index() > below.get_index(), "in front of the one below")
	assert_eq(camp.stacks(&"flats")[0][1].kind, &"fridge_floor", "a fridge per level")
	assert_eq(camp.stacks(&"tents")[0][1].kind, &"den_small", "bathtub on bathtub")


func test_each_era_adds_something_tall_and_the_skyline_rises() -> void:
	_load({"tents": 1, "press": 1})
	var skyline: Array[float] = [_skyline()]
	assert_true(_main.camp.tall().is_empty(), "era 1 has nothing tall yet")
	var steps: Array = [
		[{"tents": 3, "press": 1, "workshop": 1}, &"workshop", &"water_tower"],
		[ERA_3, &"factory", &"crane"],
		[ERA_3.merged({"furnace": 1}), &"furnace", &"chimney"],
	]
	for step: Array in steps:
		_load(step[0])
		var tall: BuildSite = _main.camp.tall()[step[1]]
		assert_eq(tall.kind, step[2])
		assert_true(tall.is_done(), "it stands with its building")
		assert_gt(tall.box().size.y, 350.0, "%s is tall" % step[2])
		skyline.append(_skyline())
	assert_lt(skyline[1], skyline[0], "the water tower rises over era 1")
	assert_lt(skyline[2], skyline[1], "the crane rises higher still")


## The highest point of the base (world y over the doorstep; smaller is higher).
func _skyline() -> float:
	var top: float = 0.0
	for site: BuildSite in _main.camp.sites():
		top = minf(top, site.position.y + site.box().position.y)
	return top


func test_the_tall_thing_goes_up_with_its_building_in_scaffolding() -> void:
	_load({"tents": 3, "press": 1})
	for id: StringName in [&"big_mallet", &"harder_hits", &"quick_feet", &"baskets", &"helmets"]:
		_tree.set_level(id, 1)
	for id: StringName in [&"bounce_back", &"strong_fist", &"shockwave"]:
		_tree.set_level(id, 1)
	assert_true(_main.buy_node(&"workshop"))
	await wait_process_frames(2)
	var tower: BuildSite = _main.camp.tall()[&"workshop"]
	assert_eq(tower.shown(), 0, "bare scaffolding first")
	var spans: Array[Vector3] = _main.camp.build_spans()
	assert_eq(spans.size(), 2, "the builders work on the garage and the water tower")
	_tree.tick(_tree.node(&"workshop").build_seconds / 2.0)
	await wait_process_frames(2)
	assert_eq(tower.shown(), 2, "half of it, like the garage")
	_tree.tick(_tree.node(&"workshop").build_seconds)
	await wait_process_frames(2)
	assert_true(tower.is_done())


func test_builders_climb_the_ladder_to_put_up_a_den_on_top() -> void:
	Engine.time_scale = 3.0
	_load({"tents": 1, "press": 1})
	assert_true(_main.buy_node(&"tents"))
	await wait_process_frames(1)
	var site: BuildSite = _main.camp.sites_being_built()[0]
	assert_lt(site.position.y, 0.0, "the new den goes on top")
	var climb: BaseClimbs.Climb = _main.camp.climbs.all[0]
	assert_false(climb.lift, "the dens have a ladder")
	var ladder_x: float = _main.camp.position.x + climb.x
	var climbed: Array[bool] = [false]
	var up_there: Callable = func() -> bool:
		for builder: Builder in _main.builders:
			if builder.anim() == PixelArt.Anim.CLIMB:
				climbed[0] = climbed[0] or absf(builder.position.x - ladder_x) < 2.0
			if builder.is_hammering():
				assert_almost_eq(builder.height, -site.position.y, 0.5, "on the den below")
				assert_almost_eq(builder.position.y, builder.ground_y - builder.height, 0.5)
				return true
		return false
	assert_true(await wait_until(up_there, 20.0), "no builder hammered up on the stack")
	assert_true(climbed[0], "it climbed the ladder, hand over hand")
	# Done, they come down again.
	_tree.tick(_tree.seconds_left(&"tents"))
	# Each in turn: one that is down may go up again by itself, to sit there.
	var came_down: Dictionary[Builder, bool] = {}
	var down: Callable = func() -> bool:
		for builder: Builder in _main.builders:
			if builder.height == 0.0:
				came_down[builder] = true
		return came_down.size() == _main.builders.size()
	assert_true(await wait_until(down, 30.0), "the builders came down")


func test_builders_ride_the_small_lift_up_the_fridge_tower() -> void:
	Engine.time_scale = 3.0
	_load(ERA_3.merged({"flats": 1}))
	assert_true(_main.buy_node(&"flats"))
	await wait_process_frames(1)
	var lift: BaseClimbs.Climb = _main.camp.climbs.lift()
	assert_not_null(lift, "the fridge tower has a small lift from its second level on")
	var tower: BuildSite = _main.camp.stacks(&"flats")[0][0]
	assert_lt(lift.x, tower.position.x + tower.box().position.x, "left of the tower")
	var rode: Array[bool] = [false]
	var up_there: Callable = func() -> bool:
		for builder: Builder in _main.builders:
			if builder.is_riding():
				rode[0] = rode[0] or builder.anim() == PixelArt.Anim.RIDE
			if builder.is_hammering() and builder.site_height > 0.0:
				return true
		return false
	assert_true(await wait_until(up_there, 40.0), "no builder hammered on the new fridge")
	assert_true(rode[0], "it rode the lift, holding the rail")
	assert_eq(lift.floors.size(), 1)


func test_the_small_lift_stops_at_every_level() -> void:
	Engine.time_scale = 4.0
	_load(ERA_3.merged({"flats": 4}))
	var lift: BaseClimbs.Climb = _main.camp.climbs.lift()
	assert_eq(lift.floors.size(), 3)
	var stops: Dictionary[float, bool] = {}
	var all_stops: Callable = func() -> bool:
		for height: float in [0.0] + Array(lift.floors):
			if _main.camp.climbs.lift_stops_at(height):
				stops[height] = true
		return stops.size() == lift.floors.size() + 1
	assert_true(await wait_until(all_stops, 30.0), "stopped at %s" % [stops.keys()])


func test_raccoons_go_up_and_live_on_the_upper_levels() -> void:
	Engine.time_scale = 4.0
	_load({"tents": 3, "press": 1})
	var lived_in: Callable = func() -> bool:
		for builder: Builder in _main.builders:
			if (
				builder.life() == Builder.Life.UPSTAIRS
				and builder.height > 0.0
				and builder.anim() == PixelArt.Anim.SIT
			):
				return true
		return false
	assert_true(await wait_until(lived_in, 60.0), "no raccoon sat up on the dens")
