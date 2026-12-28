extends GutTest
## Spec 08b §4 (#178): machines keep up, in the real game. A belt home that runs full gets a lane:
## the builders come over, a board says "+1 lane" and the belt carries more. A full lift stop gets
## a bigger platform. The Machines menu says what grew by itself. What grew is saved, and a spec 08
## save (nothing grown) loads with its machine levels.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 2_000_000_000
const PATH: String = "user://test_58_machines_keep_up.dat"
## Home a short way from the mountain, so that a belt is laid quickly.
const SHORT_ROAD_HOME: float = -900.0

var _main: Main


func before_each() -> void:
	seed(178)
	SaveFile.erase(PATH)
	_main = _start()
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_a_full_belt_home_gets_a_lane_and_you_see_it() -> void:
	GearKit.give(_main.upgrades, {"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1})
	assert_true(await wait_until(_main.belts.home_running, 10.0), "the belt was never laid")
	var narrow: float = _main.belts.home_per_second()
	var sign: String = _main.conveyors.signs.belt_sign()
	_grow_soon()
	_grow_soon()
	_grow_soon()
	assert_eq(_main.belts.lanes(), 1)
	_main.belts.drop_home(_things(_main.pit.rules.waiting_most / 2 + 10))
	var called: Callable = func() -> bool:
		return _main.builders.any(
			func(builder: Builder) -> bool: return builder.site_x < _main.belts.home_x()
		)
	assert_true(await wait_until(called, 2.0), "the builders were never sent to the belt")
	var wider: Callable = func() -> bool: return _main.belts.lanes() == 2
	assert_true(await wait_until(wider, _main.pit.rules.grow_seconds + 2.0), "it never grew")
	assert_has(_main.conveyors.signs.grown_boards(), "+1 lane", "a board says so")
	assert_almost_eq(_main.belts.home_per_second(), 2.0 * narrow, 0.001, "it carries twice as much")
	assert_ne(_main.conveyors.signs.belt_sign(), sign, "its sign says so too")
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(2)
	var card: MachineCard = _main.menus.machines_page.cards[MachineYard.BELT]
	assert_string_contains(card.line_label.text, "Grown by itself: 1 more lane")
	await wait_seconds(BeltSigns.GROWN_SECONDS + 0.2)
	assert_eq(_main.conveyors.signs.grown_boards(), [] as Array[String], "the board goes again")


func test_a_full_lift_stop_gets_a_bigger_platform() -> void:
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.grow_after = 0.5
	rules.grow_after = 0.5
	rules.grow_after = 0.5
	_main.pit.rules = rules
	GearKit.give(_main.upgrades, {"big_mallet": 1, "level_1": 1, "workshop": 1, "lift": 1})
	var stands: Callable = func() -> bool: return _main.lifts.reaches(1)
	assert_true(await wait_until(stands, 5.0), "the lift was never put up")
	var platform: int = _main.lifts.load_limit()
	# It grows only once a trip went up full (#183), so more waits than one trip takes.
	_main.lifts.drop(1, _things(rules.waiting_most))
	var bigger: Callable = func() -> bool: return _main.lifts.load_limit() > platform
	assert_true(await wait_until(bigger, rules.grow_seconds + 20.0), "it never grew")
	assert_true(_main.lifts.ran_full, "it went up full")
	assert_has(_main.conveyors.signs.grown_boards(), "Bigger platform")
	var note: String = _main.yard.note_of(MachineYard.LIFT)
	assert_string_contains(note, "a platform for %d" % _main.lifts.load_limit())


func test_what_grew_comes_back_after_closing_and_a_spec_08_save_keeps_its_levels() -> void:
	GearKit.give(_main.upgrades, {"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1})
	GearKit.add(_main.upgrades, &"level_2")
	_main.pit.growth.steps[Growth.LANE] = 2
	_main.pit.growth.steps[Growth.PLATFORM] = 1
	_main.pit.growth.want(Growth.PUMP)
	var before: Dictionary = _main.save_data()
	assert_true(SaveFile.write(PATH, before))
	var second: Main = _start()
	await wait_physics_frames(1)
	assert_eq(second.pit.growth.steps, _main.pit.growth.steps, "what grew")
	assert_true(second.pit.growth.is_growing(Growth.PUMP), "and what was growing")
	assert_eq(second.belts.lanes(), 3)
	# A save of the spec 08 game: the same, but nothing grew yet.
	before.erase("growth")
	assert_true(SaveFile.write(PATH, before))
	var third: Main = _start()
	await wait_physics_frames(1)
	assert_eq(GearKit.bought(third.upgrades), GearKit.bought(_main.upgrades), "its machine levels")
	assert_eq(third.pit.growth.of(Growth.LANE), 0, "nothing grew yet")
	assert_eq(third.belts.lanes(), 1)


## A game that saves to the test's own file.
func _start() -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	main.crew = Main.CREW.duplicate()
	main.crew.home_x = SHORT_ROAD_HOME
	main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(main)
	main.bonks.rules = Main.CREW.duplicate()
	main.bonks.rules.bonk_chance = 0.0
	main.stock.diamonds = RICH
	main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	main.spread_left = 1e9
	return main


## The heap does not have to lie for long before the belt grows.
func _grow_soon() -> void:
	_main.pit.rules = _main.pit.rules.duplicate()
	_main.pit.rules.grow_after = 0.5


## `count` drawings of things out of the mountain (from the top of columns far out).
func _things(count: int) -> Array:
	var grid: MountainGrid = _main.mountain.grid
	var things: Array = []
	var column: int = 900
	while things.size() < count:
		if grid.height(column) <= 0:
			column += 1
			continue
		var cell: Vector2i = Vector2i(column, grid.height(column) - 1)
		var node: MeshInstance2D = _main.mountain.copy_of(cell)
		node.set_meta(Debris.KIND, ThingLook.kind_of(grid, grid.id_at(cell)).id)
		assert_true(_main.mountain.remove(cell, true))
		things.append(node)
	return things
