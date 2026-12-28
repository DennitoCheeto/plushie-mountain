extends GutTest
## Spec 08b §3 (#180): the payoff made visible, in the real game. A small number rises from the card and,
## once the menu is closed, from the place in the yard; a belt that grew lets the waiting heap rush home
## and the income jumps; the Work page draws the income of the last minutes.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 2_000_000_000
## Home a short way from the mountain, so that a belt is laid quickly.
const SHORT_ROAD_HOME: float = -900.0

var _main: Main
var _floats: PayoffFloats


func before_each() -> void:
	seed(180)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	add_child_autofree(_main)
	_main.stock.diamonds = RICH
	for worker: Gremlin in _main.everyone():
		worker.process_mode = Node.PROCESS_MODE_DISABLED
	_main.spread_left = 1e9
	_floats = _main.payoff
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_hire_shows_what_it_brought_on_the_card_and_then_in_the_yard() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var button: Button = _main.menus.crew_cards[&"hauler"].buy_button
	button.pressed.emit()
	assert_eq(_floats.on_cards.texts().size(), 1)
	assert_string_ends_with(_floats.on_cards.texts()[0], "a second home")
	var start: Vector2 = _floats._card_spot(&"HAULER")
	var rect: Rect2 = button.get_global_rect()
	assert_between(start.x, rect.position.x, rect.end.x, "it rises from the button")
	assert_between(rect.position.y - start.y, 0.0, 40.0)
	await wait_seconds(RisingWords.SECONDS + 0.2)
	assert_eq(_floats.on_cards.texts(), [] as Array[String], "and is gone again")
	# The yard's number waited behind the menu.
	assert_eq(_floats.in_yard.texts().size(), 1)
	assert_false(_floats.in_yard.visible)
	_main.menus.close()
	await wait_process_frames(2)
	assert_true(_floats.in_yard.visible)
	assert_string_ends_with(_floats.in_yard.texts()[0], "a second home")
	assert_eq(_floats.yard_at(&"HAULER").x, SHORT_ROAD_HOME + Camp.DOOR_X, "at the den's door")
	await wait_seconds(RisingWords.SECONDS + 0.2)
	assert_eq(_floats.in_yard.texts(), [] as Array[String])


func test_every_card_and_node_has_a_place_for_its_number() -> void:
	_main.menus.open(Menus.Page.CREW)
	for item: Upgrades.Item in Menus.CREW_ITEMS.values():
		assert_true(_floats._card_spot(Upgrades.Item.keys()[item]).is_finite())
	_main.menus.open(Menus.Page.MACHINES)
	for item: Upgrades.Item in Upgrades.Item.values():
		if not item in Menus.CREW_ITEMS.values():
			assert_true(_floats._card_spot(Upgrades.Item.keys()[item]).is_finite())
	for id: StringName in _main.upgrades.machines.ids():
		if not _main.upgrades.machines.machine(id).is_vehicle():
			assert_true(_floats._card_spot(id).is_finite(), String(id))
			assert_true(_floats.yard_at(id).is_finite(), String(id))
	_main.menus.open(Menus.Page.TREE)
	for id: StringName in _main.upgrades.tree.ids():
		assert_true(_floats._card_spot(id).is_finite(), String(id))
		assert_true(_floats.yard_at(id).is_finite(), String(id))


func test_a_building_says_the_builders_are_on_it_and_what_it_brought_once_it_stands() -> void:
	_main.menus.open(Menus.Page.TREE)
	GearKit.give(_main.upgrades, {"big_mallet": 1, "press": 1, "quick_feet": 1})
	assert_true(_main.buy_node(&"tents"))
	assert_eq(_floats.on_cards.texts(), [PayoffFloats.BUILDERS_TEXT] as Array[String])
	assert_eq(_floats.in_yard.texts(), [] as Array[String], "nothing stands there yet")
	await wait_seconds(RisingWords.SECONDS + 0.2)
	_main.upgrades.tree.tick(1000.0)
	assert_string_starts_with(_floats.on_cards.texts()[0], "Room for ")
	assert_string_starts_with(_floats.in_yard.texts()[0], "Room for ")


func test_sending_one_away_shows_nothing_and_does_not_spoil_the_next_number() -> void:
	assert_true(_main.buy(Upgrades.Item.HAULER))
	var first: String = _floats.in_yard.texts()[0]
	await wait_seconds(RisingWords.SECONDS + 0.2)
	_main.menus.sent_away.emit(Upgrades.Item.HAULER)
	assert_eq(_main.upgrades.level(Upgrades.Item.HAULER), 0)
	assert_eq(_floats.in_yard.texts(), [] as Array[String])
	assert_true(_main.buy(Upgrades.Item.HAULER))
	assert_eq(_floats.in_yard.texts(), [first] as Array[String])


func test_a_belt_that_grew_lets_the_heap_rush_home_and_the_income_jumps() -> void:
	GearKit.give(_main.upgrades, {"big_mallet": 1, "level_1": 1, "ladders": 1, "crank_belt": 1})
	assert_true(await wait_until(_main.belts.home_running, 10.0), "the belt was never laid")
	# The heap does not have to lie for long before the belt grows.
	_main.pit.rules = _main.pit.rules.duplicate()
	_main.pit.rules.grow_after = 0.5
	_main.belts.drop_home(_things(_main.pit.rules.waiting_most / 2 + 60))
	# The belt is full all along before it grows: this is its usual pace.
	var crossed: float = (_main.belts.home_x() - _main.belts.press_x) / _main.belts.speed()
	assert_true(await wait_until(_main.pit.growth.is_rushing, 10.0), "it never grew")
	await wait_seconds(0.5)
	var usual: float = _main.belts.home_per_second()
	var waited: int = _main.belts.home_pile.size()
	var before: int = _main.stock.diamonds
	var arrived: int = _main.stock.arrived
	await wait_seconds(3.0)
	assert_lt(_main.belts.home_pile.size(), waited / 3, "the heap is nearly gone")
	var rate: float = (_main.stock.arrived - arrived) / 3.0
	assert_gt(rate, 2.0 * usual, "%.0f a second, %.1f s after the start" % [rate, crossed])
	assert_gt(_main.stock.diamonds, before)


func test_the_work_page_draws_the_income_of_the_last_minutes() -> void:
	_main.menus.open(Menus.Page.CREW)
	_main.menus.show_crew_tab(&"work")
	var line: IncomeLine = _main.menus.work_table.income_line
	assert_true(line.is_visible_in_tree())
	assert_false(line.is_drawn())
	assert_true(line.empty_label.visible, "it says why there is nothing yet")
	for point: int in 12:
		_main.income.add(100 * point)
		_main.income.tick(Income.POINT_SECONDS)
	_main.menus.refresh()
	await wait_process_frames(2)
	assert_true(line.is_drawn())
	assert_false(line.empty_label.visible)
	assert_eq(line.now_label.text, "now 110/s")
	for i: int in range(1, 12):
		assert_lt(line.spot_of(i).y, line.spot_of(i - 1).y, "it climbs")
		assert_gt(line.spot_of(i).x, line.spot_of(i - 1).x)
	assert_true(Rect2(Vector2.ZERO, IncomeLine.ROOM).encloses(Rect2(line.spot_of(11), Vector2.ONE)))
	assert_true(PixelFont.can_write(IncomeLine.TITLE + IncomeLine.EMPTY))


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
