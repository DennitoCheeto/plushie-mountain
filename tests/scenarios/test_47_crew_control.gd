extends GutTest
## Spec 07 §10 (#123), choice 3A: crew control. In the Crew menu a "-" per kind sends one raccoon
## away: it waves and walks off, its room is free and half its last price comes back. Who was sent
## away stays away after loading. The Depths tab with its pins went in spec 08b §7.

const PATH: String = "user://test_47_crew_control.dat"
const RICH: int = 2_000_000_000
## Home right next to the mountain, so a raccoon sent away is soon gone.
const SHORT_ROAD_HOME: float = -300.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main


func before_each() -> void:
	seed(123)
	SaveFile.erase(PATH)
	_main = _start()
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_the_minus_sends_one_away_it_waves_and_walks_off_and_half_its_price_comes_back() -> void:
	assert_true(_main.buy(Upgrades.Item.SMASHER))
	var last: int = _main.upgrades.price(Upgrades.Item.SMASHER)
	assert_true(_main.buy(Upgrades.Item.SMASHER))
	var leaver: Smasher = _main.smashers[-1]
	var hired: int = _main.upgrades.gremlins()
	var diamonds: int = _main.stock.diamonds
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var card: Card = _main.menus.crew_cards[&"smasher"]
	assert_true(card.away_button.visible, "a send-away button on the smasher card")
	await _click_control(card.away_button)
	var back: int = floori(last * Main.SHOP.send_away_share)
	assert_eq(_main.stock.diamonds, diamonds + back, "half its last price comes back")
	assert_eq(_main.upgrades.gremlins(), hired - 1, "its room is free")
	assert_eq(_main.smashers.size(), 2, "one smasher less at work")
	assert_false(leaver in _main.smashers, "the last hired went")
	assert_false(leaver in _main.bonks.gremlins, "nothing bonks it any more")
	assert_true(leaver.is_waving(), "it waves goodbye")
	await wait_physics_frames(3)
	assert_eq(leaver.anim(), PixelArt.Anim.WAVE)
	var start_x: float = leaver.position.x
	Engine.time_scale = 4.0
	# By its id: it is freed once it is gone.
	var id: int = leaver.get_instance_id()
	var walked: Callable = func() -> bool:
		var who: Node2D = instance_from_id(id) as Node2D
		return who == null or who.position.x < start_x - 100.0
	assert_true(await wait_until(walked, 10.0), "it walks off")
	var gone: Callable = func() -> bool: return not is_instance_id_valid(id)
	assert_true(await wait_until(gone, 30.0), "it walked off the end of the world")
	Engine.time_scale = 1.0
	# The first smasher always stays.
	await _click_control(card.away_button)
	assert_eq(_main.smashers.size(), 1)
	await wait_process_frames(2)
	_main.menus.refresh()
	assert_true(card.away_button.disabled, "the first smasher cannot be sent away")
	assert_eq(_main.crew_control.send_away(Upgrades.Item.SMASHER), -1)


func test_a_hauler_sent_away_with_a_load_leaves_it_behind() -> void:
	assert_true(_main.buy(Upgrades.Item.HAULER))
	var leaver: Hauler = _main.haulers[-1]
	leaver.process_mode = Node.PROCESS_MODE_DISABLED
	var node: MeshInstance2D = _lay(Vector2(150.0, Main.RULES.ground_y + 10.0))
	assert_eq(_main.debris.take(150.0, 50.0, 1, 0).size(), 1)
	leaver.carry_again(node)
	var total: int = _everything()
	assert_gt(_main.crew_control.send_away(Upgrades.Item.HAULER), 0)
	assert_eq(leaver.carried(), 0, "it put its load down")
	assert_eq(_everything(), total, "nothing is lost")


func test_the_crew_menu_has_no_depths_tab_any_more() -> void:
	_open_levels()
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	assert_eq(_main.menus.crew_tab_buttons.keys(), [&"hire", &"work"], "spec 08b §7: Hire and Work")


func test_who_was_sent_away_is_saved_and_old_pins_are_dropped() -> void:
	_open_levels()
	for i: int in 3:
		assert_true(_main.buy(Upgrades.Item.HAULER))
		assert_true(_main.buy(Upgrades.Item.SMASHER))
	assert_gt(_main.crew_control.send_away(Upgrades.Item.SMASHER), 0)
	var diamonds: int = _main.stock.diamonds
	var crew: Array = [_main.smashers.size(), _main.haulers.size(), _main.upgrades.gremlins()]
	# A save from spec 08 still has the pins of the Depths tab.
	var data: Dictionary = _main.save_data()
	data["pins"] = {"hauler": PackedInt32Array([0, 0, 2]), "smasher": PackedInt32Array([0, 1])}
	assert_true(SaveFile.write(PATH, data))
	var second: Main = _start(false)
	await wait_physics_frames(2)
	assert_eq(second.stock.diamonds, diamonds, "the diamonds that came back stay")
	assert_eq(
		[second.smashers.size(), second.haulers.size(), second.upgrades.gremlins()],
		crew,
		"who was sent away stays away"
	)
	assert_false(second.save_data().has("pins"), "the pins are dropped quietly")


func _start(rich: bool = true) -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	main.crew = Main.CREW.duplicate()
	main.crew.home_x = SHORT_ROAD_HOME
	main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(main)
	main.bonks.rules = Main.CREW.duplicate()
	main.bonks.rules.bonk_chance = 0.0
	if rich:
		main.stock.diamonds = RICH
	main.spread_left = 1e9
	return main


## Level 1 and 2 are open, with room for a bigger crew.
func _open_levels() -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "big_mallet": 1, "level_1": 1, "level_2": 1}, true)
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## Every removed thing: home, lying or flying, or carried by a raccoon at work.
func _everything() -> int:
	var carried: int = 0
	for each: Carrier in _main.smashers + _main.haulers:
		carried += each.carried()
	return _main.stock.arrived + _main.debris.count() + carried


## A thing out of the mountain, lying at `at`.
func _lay(at: Vector2) -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var column: int = 900
	var cell: Vector2i = Vector2i(column, grid.height(column) - 1)
	while grid.is_heavy(grid.id_at(cell)):
		column += 1
		cell = Vector2i(column, grid.height(column) - 1)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell, true))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	_main.debris.lay(node)
	return node


## Presses a button that shows and can be pressed (GUT's own output covers part of the screen
## in a test run, so a pushed click there would not reach it).
func _press(button: Button) -> void:
	assert_true(button.is_visible_in_tree(), "%s shows" % button.text)
	assert_false(button.disabled, "%s can be pressed" % button.text)
	button.pressed.emit()
	await wait_process_frames(1)


func _click_control(control: Control) -> void:
	await _click_at(control.get_global_rect().get_center())


func _click_at(at: Vector2) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		get_viewport().push_input(click, true)
		await wait_process_frames(1)
