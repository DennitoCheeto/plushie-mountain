extends GutTest
## Spec 03's purchases, moved by spec 04 (#48) into the Crew menu and the skill tree: each can be
## bought when affordable and visibly changes the game. Purchases are made by clicking the menus.

const RICH: int = 2_000_000_000

## Home right next to the mountain, as before spec 04.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _grid: MountainGrid
## Things the smasher knocked loose so far, and that count at each of its hits.
var _knocks: int = 0
var _knocks_at_hit: Array[int] = []
var _hit_times: Array[int] = []


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	# These tests are about digging, hauling and buying, not the long road (test_09).
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_grid = _main.mountain.grid
	# A copy, so that a test decides itself when someone is bonked.
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_knocks = 0
	_knocks_at_hit.clear()
	_hit_times.clear()
	await wait_physics_frames(2)


func test_without_diamonds_nothing_can_be_bought() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	assert_true(_card(&"smasher").buy_button.disabled)
	assert_true(_card(&"hauler").buy_button.disabled)
	await _click_control(_card(&"smasher").buy_button)
	assert_eq(_main.smashers.size(), 1)
	await _click_node(&"helmets")
	assert_eq(_main.upgrades.helmet_level(), 0)
	assert_eq(_main.stock.diamonds, 0)


func test_a_hire_button_lights_up_once_it_can_be_paid() -> void:
	_main.menus.open(Menus.Page.CREW)
	var price: int = _main.upgrades.price(Upgrades.Item.HAULER)
	_give(price - 1)
	assert_true(_card(&"hauler").buy_button.disabled)
	_give(1)
	assert_false(_card(&"hauler").buy_button.disabled)
	assert_string_contains(_card(&"hauler").buy_button.text, "%s diamonds" % Short.number(price))


func test_hiring_a_smasher_adds_a_teal_gremlin_that_gets_to_work() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var price: int = _main.upgrades.price(Upgrades.Item.SMASHER)
	_give(price + 5)
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	await _click_control(_card(&"smasher").buy_button)
	assert_eq(_main.smashers.size(), 2)
	assert_eq(_main.stock.diamonds, 5)
	assert_eq(_main.diamonds_label.text, "5")
	var hired: Smasher = _main.smashers[1]
	assert_true(hired.is_inside_tree())
	assert_eq(hired.tint, Smasher.TEAL)
	assert_true(_main.bonks.gremlins.has(hired), "it can be bonked like the others")
	var hit: Callable = func() -> bool: return _grid.removed_count > 0
	assert_true(await wait_until(hit, 6.0), "the new smasher never hit")


func test_hired_haulers_each_fetch_their_own_thing() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	await _click_control(_card(&"hauler").buy_button)
	await _click_control(_card(&"hauler").buy_button)
	assert_eq(_main.haulers.size(), 3)
	assert_eq(_main.haulers[2].tint, Hauler.ORANGE)
	# Things spread out on the ground: more than one hauler carries at once.
	for i: int in 12:
		var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
		piece.position = Vector2(560 + i * 40, 800)
		_main.debris.throw(piece)
	var apart: bool = false
	var fetched: Array[bool] = [false, false, false]
	# They only carry here: nothing new comes loose.
	for hauler: Hauler in _main.haulers:
		hauler.mountain = null
		hauler.state = Hauler.State.IDLE
	for frame: int in 900:
		await wait_process_frames(1)
		var targets: Dictionary[MeshInstance2D, bool] = {}
		for i: int in 3:
			var hauler: Hauler = _main.haulers[i]
			fetched[i] = fetched[i] or hauler.carried() > 0
			if hauler.state == Hauler.State.FETCH:
				targets[_main.debris.claim(hauler.get_instance_id())] = true
		apart = apart or targets.size() == 3
		if apart and not fetched.has(false):
			break
	assert_true(apart, "the haulers never went for three different things")
	assert_eq(fetched, [true, true, true], "a hauler never fetched anything")
	var all_home: Callable = func() -> bool: return _main.stock.arrived == 12
	assert_true(await wait_until(all_home, 30.0), "something was lost on the way")


func test_helmets_are_worn_and_grow_and_bonks_get_rarer() -> void:
	_main.bonks.rules.bonk_chance = Main.CREW.bonk_chance
	_give(RICH)
	var chance: float = _main.bonks.chance()
	assert_true(_main.buy(Upgrades.Item.SMASHER))
	for level: int in range(1, 4):
		await _click_node(&"helmets")
		await wait_process_frames(1)
		for gremlin: Gremlin in _main.bonks.gremlins:
			assert_eq(gremlin.helmet(), level)
		assert_lt(_main.bonks.chance(), chance)
		chance = _main.bonks.chance()
	assert_true(_main.upgrades.tree.is_maxed(&"helmets"))
	# Someone hired later gets a helmet too.
	assert_true(_main.buy(Upgrades.Item.HAULER))
	await wait_process_frames(1)
	assert_eq(_main.haulers[1].helmet(), 3)


func test_bouncing_back_makes_the_stars_shorter() -> void:
	_main.bonks.rules.bonk_chance = 100.0
	_main.bonks.rules.bonk_grace_seconds = 0.0
	var bare: float = await _bonk_and_time_the_stars()
	_give(RICH)
	await _click_node(&"helmets")
	await _click_node(&"bounce_back")
	await _click_node(&"bounce_back")
	var quicker: float = await _bonk_and_time_the_stars()
	assert_almost_eq(bare, Main.CREW.daze_seconds, 0.2)
	assert_lt(quicker, bare * 0.7)


func test_big_mallets_and_harder_hits_are_held_and_hit_faster_and_harder() -> void:
	_give(RICH)
	await _click_node(&"big_mallet")
	await wait_process_frames(1)
	assert_eq(_main.smasher.tool_level(), 1)
	for i: int in 3:
		await _click_node(&"harder_hits")
	_main.smasher.knocked.connect(_on_knocked)
	_main.smasher.hit.connect(_on_hit)
	var three_hits: Callable = func() -> bool: return _hit_times.size() >= 3
	assert_true(await wait_until(three_hits, 6.0))
	var crew: CrewRules = Main.CREW
	var each_hit: float = _main.upgrades.things_per_hit(crew.things_per_hit)
	var harder: float = _main.upgrades.tree.node(&"harder_hits").values[-1]
	assert_almost_eq(each_hit, crew.things_per_hit * harder, 0.001, "nearly twice as much")
	var second_hit: int = _knocks_at_hit[1] - _knocks_at_hit[0]
	assert_between(second_hit, floori(each_hit), ceili(each_hit), "now 2, now 3")
	var bare_swing: float = crew.windup_seconds + crew.leap_seconds + crew.back_seconds
	var swing: float = (_hit_times[2] - _hit_times[1]) / 1000.0
	assert_lt(swing, bare_swing * 0.95, "the swing is not faster")


func test_a_mega_hit_brings_down_a_chunk_and_shakes_the_screen() -> void:
	# A tree where every hit is a mega hit, so the test need not wait for luck.
	var sure: TreeRules = Main.TREE.duplicate(true)
	for node: SkillNode in sure.nodes:
		if node.id == &"mega_hit":
			node.values = [1.0, 1.0]
	_main.upgrades.tree = SkillTree.new(sure)
	_give(RICH)
	# Fast mega hits soon slide the heavy grandfather clock into the rows they take (test_17).
	var grid: MountainGrid = _main.mountain.grid
	_main.mountain.remove(grid.locate(grid.clock_id, Main.RULES.clock_column), true)
	for id: StringName in [&"big_mallet", &"harder_hits", &"mega_hit"]:
		assert_true(_main.buy_node(id))
	_main.smasher.knocked.connect(_on_knocked)
	_main.smasher.hit.connect(_on_hit)
	watch_signals(_main.smasher)
	var shaken: Array[float] = []
	_main.smasher.mega_hit.connect(func(_at: Vector2) -> void: shaken.append(_main.shake.amount))
	var two_hits: Callable = func() -> bool: return _hit_times.size() >= 2
	assert_true(await wait_until(two_hits, 6.0))
	assert_signal_emitted(_main.smasher, "mega_hit")
	var mega: float = _main.upgrades.things_per_hit(Main.CREW.things_per_hit) * sure.mega_hit_times
	var fell: int = _knocks_at_hit[1] - _knocks_at_hit[0]
	assert_between(fell, floori(mega), ceili(mega), "a chunk")
	assert_false(shaken.is_empty())
	assert_gte(shaken[0], ScreenShake.MEGA_HIT, "the screen shakes a little")


func test_carts_wait_for_the_workshop_but_still_work() -> void:
	_give(RICH)
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(2)
	var cart: Card = _main.menus.machines_page.cards[&"cart"]
	assert_false(cart.buy_button.visible)
	assert_string_contains(cart.wait_label.text, "era 2")
	assert_false(_main.buy(Upgrades.Item.CART))
	# Until then every hauler pushes a wheelbarrow (spec 08 §4, #145).
	var hauler: Hauler = _main.hauler
	assert_eq(hauler.cart_shown(), 0, "a wheelbarrow from the start")
	assert_true(hauler._cart.visible)
	var barrow: int = hauler.capacity()
	assert_gte(barrow, Main.CREW.carry * 2, "much more than two paws hold")
	# Carts bought before spec 04 (an old save) are still pushed.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.upgrades.load_save({"CART": 1})
	await wait_process_frames(1)
	assert_eq(hauler.cart_level(), 1)
	assert_gt(hauler.capacity(), barrow)


func test_bigger_baskets_are_filled_higher() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	await _click_node(&"quick_feet")
	await _click_node(&"baskets")
	var hauler: Hauler = _main.hauler
	var first: int = Main.CREW.carry + Main.SHOP.cart_holds(0)
	assert_gt(hauler.capacity(), first)
	for i: int in hauler.capacity() + 2:
		var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
		piece.position = Vector2(700 + i * 8, 900)
		_main.debris.throw(piece)
	var full: Callable = func() -> bool: return hauler.carried() > first
	assert_true(await wait_until(full, 40.0), "it never carried more than before")


func test_quick_feet_make_haulers_walk_faster() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	var hauler: Hauler = _main.hauler
	# It only walks to what lies there, it does not dig.
	hauler.mountain = null
	hauler.state = Hauler.State.IDLE
	var bare: float = await _walking_speed(hauler)
	await _click_node(&"quick_feet")
	var quick: float = await _walking_speed(hauler)
	assert_almost_eq(bare, Main.CREW.walk_speed, Main.CREW.walk_speed * 0.1)
	assert_gt(quick, bare * 1.2)


func test_a_strong_fist_pulls_faster_and_punches_a_circle_loose() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	for i: int in 3:
		await _click_node(&"strong_fist")
	await _click_node(&"quick_hands")
	assert_lt(_main.hands.pull_seconds(), Main.RULES.pull_seconds)
	var at: Vector2i = Vector2i(_grid.face(3), 3)
	_hold(at, true)
	await wait_seconds(_main.hands.pull_seconds() + 0.05)
	_hold(at, false)
	assert_gt(_grid.removed_count, 1, "one press should knock loose more than one thing")
	await wait_physics_frames(2)
	var loose: int = _main.debris.count() + _main.hauler.carried() + _main.stock.arrived
	assert_eq(loose, _grid.removed_count, "nothing may get lost")


func test_the_shockwave_sends_out_a_ring_and_takes_more() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	for i: int in 3:
		assert_true(_main.buy_node(&"strong_fist"))
	assert_true(_main.buy_node(&"shockwave"))
	var at: Vector2i = Vector2i(_grid.face(3), 3)
	_hold(at, true)
	await wait_seconds(_main.hands.pull_seconds() + 0.05)
	_hold(at, false)
	var wide: bool = false
	for ring: Variant in _main.effects.rings:
		wide = wide or ring.size >= _main.upgrades.fist_radius()
	assert_true(wide, "no shockwave ring")
	assert_gt(
		_grid.removed_count, floori(Main.SHOP.fist_most[3]), "more than a plain fist could take"
	)


func test_a_bigger_press_grows_and_squeezes_out_more_diamonds() -> void:
	_give(RICH)
	var scale: float = _main.camp.press_width()
	assert_true(_main.buy_node(&"tents"))
	await _click_node(&"press")
	assert_gt(_main.camp.press_width(), scale)
	var before: int = _main.stock.diamonds
	_main._on_delivered([&"book", &"book"] as Array[StringName])
	var worth: int = Main.CAMP.worth_of(&"book") * 2
	assert_eq(_main.stock.diamonds - before, roundi(worth * _main.upgrades.press_factor()))
	assert_gt(_main.stock.diamonds - before, worth)


func test_more_tents_are_put_up_and_make_room() -> void:
	_give(RICH)
	assert_eq(_main.camp.tent_count(), 0)
	var room: int = _main.upgrades.room()
	for level: int in range(1, 4):
		await _click_node(&"tents")
		assert_eq(_main.camp.tent_count(), level)
		assert_eq(_main.upgrades.room(), room, "the builders put it up first")
		_main.upgrades.tree.tick(_main.upgrades.tree.node(&"tents").build_seconds)
		assert_gt(_main.upgrades.room(), room)
		room = _main.upgrades.room()


func test_word_of_mouth_makes_hires_cheaper() -> void:
	_give(RICH)
	_main.menus.open(Menus.Page.CREW)
	var price: int = _main.upgrades.price(Upgrades.Item.SMASHER)
	assert_true(_main.buy_node(&"helmets"))
	await _click_node(&"cheap_hires")
	_main.menus.open(Menus.Page.CREW)
	var cheaper: int = _main.upgrades.price(Upgrades.Item.SMASHER)
	assert_lt(cheaper, price)
	assert_string_contains(_card(&"smasher").buy_button.text, Short.number(cheaper))


func test_a_full_crew_has_to_wait_for_more_tents() -> void:
	_give(RICH)
	for i: int in 3:
		assert_true(_main.buy_node(&"tents"))
	_main.upgrades.tree.tick(_main.upgrades.tree.node(&"tents").build_seconds)
	var room: int = _main.upgrades.room()
	var hired: int = 0
	while _main.buy(Upgrades.Item.SMASHER if hired % 2 == 0 else Upgrades.Item.HAULER):
		hired += 1
	assert_eq(_main.smashers.size() + _main.haulers.size(), room)
	assert_eq(_main.bonks.gremlins.size(), room)
	_main.menus.open(Menus.Page.CREW)
	assert_true(_card(&"smasher").buy_button.disabled)
	assert_string_contains(_card(&"hauler").buy_button.text, "full")
	assert_string_contains(_main.menus.crew_label.text, "%d / %d" % [room, room])
	var start: int = _grid.removed_count
	# The hires walk out of the tent to the mountain first.
	var busy: Callable = func() -> bool: return _grid.removed_count > start + 20
	assert_true(await wait_until(busy, 25.0), "the big crew hardly smashes")
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 40.0))


func _on_knocked(_kind: ThingKind, _flyer: MeshInstance2D) -> void:
	_knocks += 1


func _on_hit(_at: Vector2) -> void:
	_hit_times.append(Time.get_ticks_msec())
	_knocks_at_hit.append(_knocks)


func _give(diamonds: int) -> void:
	_main.stock.diamonds += diamonds
	_main.menus.refresh()


func _card(kind: StringName) -> Card:
	return _main.menus.crew_cards[kind]


## A real left click on the middle of a control, through the viewport like a player's mouse.
func _click_control(control: Control) -> void:
	await _click_at(control.get_global_rect().get_center())


## Opens the skill tree, moves the map to this node (as a player drags it) and clicks it.
func _click_node(id: StringName) -> void:
	if _main.menus.page != Menus.Page.TREE:
		_main.menus.open(Menus.Page.TREE)
		await wait_process_frames(2)
	var map: TreeMap = _main.menus.tree_map
	map.look_at_node(id)
	await _click_at(map.get_global_rect().position + map.spot_of(id))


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


func _hold(at: Vector2i, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _grid.centre(at)
	event.pressed = pressed
	_main._unhandled_input(event)


## Sends the hauler on a long walk and measures how fast it goes, in pixels per second.
func _walking_speed(hauler: Hauler) -> float:
	hauler.wait_x = -3000.0
	await wait_seconds(0.3)
	var from: float = hauler.position.x
	await wait_seconds(0.5)
	return absf(hauler.position.x - from) / 0.5


## Drops a loose thing on the smasher's head and returns how long it then sees stars, in seconds.
func _bonk_and_time_the_stars() -> float:
	var smasher: Smasher = _main.smasher
	smasher.process_mode = Node.PROCESS_MODE_DISABLED
	smasher.position = Vector2(900, smasher.floor_y)
	smasher.process_mode = Node.PROCESS_MODE_INHERIT
	# On a slow computer a thing can fall past the head within one long frame: then the next one.
	for attempt: int in 6:
		var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
		piece.position = smasher.head() + Vector2(0, -260)
		_main.debris.throw(piece)
		for i: int in 90:
			if smasher.is_bonked() or not is_instance_valid(piece):
				break
			smasher.position.x = piece.position.x
			await wait_process_frames(1)
		if smasher.is_bonked():
			break
	assert_true(smasher.is_bonked(), "not bonked")
	var dazed: Callable = func() -> bool: return smasher.bonk_state == Gremlin.Bonk.DAZED
	await wait_until(dazed, 3.0)
	var from: int = Time.get_ticks_msec()
	var up: Callable = func() -> bool: return not smasher.is_bonked()
	await wait_until(up, 4.0)
	return (Time.get_ticks_msec() - from) / 1000.0
