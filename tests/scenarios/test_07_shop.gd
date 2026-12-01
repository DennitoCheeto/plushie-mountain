extends GutTest
## Spec 03: every purchase can be bought when affordable and visibly changes the game; a helmet makes
## bonks rarer and shorter. Purchases are made by clicking the shop buttons.

const RICH: int = 10000000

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
	for item: Upgrades.Item in Upgrades.Item.values():
		assert_true(_main.shop.buttons[item].disabled)
	await _click(Upgrades.Item.SMASHER)
	assert_eq(_main.smashers.size(), 1)
	assert_eq(_main.upgrades.level(Upgrades.Item.SMASHER), 0)


func test_a_button_lights_up_once_it_can_be_paid() -> void:
	var price: int = _main.upgrades.price(Upgrades.Item.HAULER)
	_give(price - 1)
	assert_true(_main.shop.buttons[Upgrades.Item.HAULER].disabled)
	_give(1)
	assert_false(_main.shop.buttons[Upgrades.Item.HAULER].disabled)
	var text: String = _main.shop.buttons[Upgrades.Item.HAULER].text
	assert_string_contains(text, "%s diamonds" % Short.number(price))


func test_hiring_a_smasher_adds_a_teal_gremlin_that_gets_to_work() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var price: int = _main.upgrades.price(Upgrades.Item.SMASHER)
	_give(price + 5)
	await _click(Upgrades.Item.SMASHER)
	assert_eq(_main.smashers.size(), 2)
	assert_eq(_main.stock.diamonds, 5)
	assert_eq(_main.diamonds_label.text, "Diamonds: 5")
	var hired: Smasher = _main.smashers[1]
	assert_true(hired.is_inside_tree())
	assert_eq(hired.tint, Smasher.TEAL)
	assert_true(_main.bonks.gremlins.has(hired), "it can be bonked like the others")
	var hit: Callable = func() -> bool: return _grid.removed_count > 0
	assert_true(await wait_until(hit, 6.0), "the new smasher never hit")


func test_hired_haulers_each_fetch_their_own_thing() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	await _click(Upgrades.Item.HAULER)
	await _click(Upgrades.Item.HAULER)
	assert_eq(_main.haulers.size(), 3)
	assert_eq(_main.haulers[2].tint, Hauler.ORANGE)
	# Things spread out on the ground: more than one hauler carries at once.
	for i: int in 12:
		var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
		piece.position = Vector2(560 + i * 40, 800)
		_main.debris.throw(piece)
	var apart: bool = false
	var fetched: Array[bool] = [false, false, false]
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
	await _click(Upgrades.Item.SMASHER)
	for level: int in range(1, 4):
		await _click(Upgrades.Item.HELMET)
		await wait_process_frames(1)
		for gremlin: Gremlin in _main.bonks.gremlins:
			assert_eq(gremlin.helmet(), level)
		assert_lt(_main.bonks.chance(), chance)
		chance = _main.bonks.chance()
	assert_true(_main.shop.buttons[Upgrades.Item.HELMET].disabled)
	assert_string_contains(_main.shop.buttons[Upgrades.Item.HELMET].text, "all bought")
	# Someone hired later gets a helmet too.
	await _click(Upgrades.Item.HAULER)
	await wait_process_frames(1)
	assert_eq(_main.haulers[1].helmet(), 3)


func test_a_helmet_makes_the_stars_shorter() -> void:
	_main.bonks.rules.bonk_chance = 100.0
	_main.bonks.rules.bonk_grace_seconds = 0.0
	var bare: float = await _bonk_and_time_the_stars()
	_give(RICH)
	await _click(Upgrades.Item.HELMET)
	await _click(Upgrades.Item.HELMET)
	var helmeted: float = await _bonk_and_time_the_stars()
	assert_almost_eq(bare, Main.CREW.daze_seconds, 0.2)
	assert_lt(helmeted, bare * 0.7)


func test_better_tools_are_held_and_hit_faster_and_harder() -> void:
	_give(RICH)
	for level: int in range(1, 4):
		await _click(Upgrades.Item.TOOL)
		await wait_process_frames(1)
		assert_eq(_main.smasher.tool_level(), level)
	_main.smasher.knocked.connect(_on_knocked)
	_main.smasher.hit.connect(_on_hit)
	var three_hits: Callable = func() -> bool: return _hit_times.size() >= 3
	assert_true(await wait_until(three_hits, 6.0))
	var second_hit: int = _knocks_at_hit[1] - _knocks_at_hit[0]
	assert_eq(second_hit, _main.upgrades.things_per_hit(Main.CREW.things_per_hit))
	assert_gt(second_hit, Main.CREW.things_per_hit)
	var crew: CrewRules = Main.CREW
	var bare_swing: float = crew.windup_seconds + crew.leap_seconds + crew.back_seconds
	var swing: float = (_hit_times[2] - _hit_times[1]) / 1000.0
	assert_lt(swing, bare_swing * 0.75, "the swing is not faster")


func test_carts_are_pushed_and_carry_more() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	await _click(Upgrades.Item.CART)
	await wait_process_frames(1)
	var hauler: Hauler = _main.hauler
	assert_eq(hauler.cart_level(), 1)
	assert_gt(hauler.capacity(), Main.CREW.carry)
	for i: int in hauler.capacity() + 2:
		var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
		piece.position = Vector2(700 + i * 8, 900)
		_main.debris.throw(piece)
	var full: Callable = func() -> bool: return hauler.carried() > Main.CREW.carry
	assert_true(await wait_until(full, 12.0), "it never carried more than before")


func test_a_strong_fist_pulls_faster_and_punches_a_circle_loose() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_give(RICH)
	for i: int in 3:
		await _click(Upgrades.Item.FIST)
	assert_lt(_main.hands.pull_seconds(), Main.RULES.pull_seconds)
	var at: Vector2i = Vector2i(_grid.face(3), 3)
	_hold(at, true)
	await wait_seconds(_main.hands.pull_seconds() + 0.05)
	_hold(at, false)
	assert_gt(_grid.removed_count, 3, "one press should knock loose a whole circle")
	await wait_physics_frames(2)
	var loose: int = _main.debris.count() + _main.hauler.carried() + _main.stock.arrived
	assert_eq(loose, _grid.removed_count, "nothing may get lost")


func test_number_keys_buy_too() -> void:
	_give(RICH)
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_2
	key.pressed = true
	_main._unhandled_input(key)
	assert_eq(_main.haulers.size(), 2)


func test_a_full_crew_of_forty_still_works() -> void:
	_give(RICH)
	for i: int in Main.SHOP.max_gremlins:
		_main.buy(Upgrades.Item.SMASHER if i % 2 == 0 else Upgrades.Item.HAULER)
	assert_eq(_main.smashers.size() + _main.haulers.size(), Main.SHOP.max_gremlins)
	assert_eq(_main.bonks.gremlins.size(), Main.SHOP.max_gremlins)
	assert_true(_main.shop.buttons[Upgrades.Item.SMASHER].disabled)
	assert_string_contains(_main.shop.buttons[Upgrades.Item.HAULER].text, "crew is full")
	assert_lt(_main.smasher.brightness, 1.0, "a big crew is dimmed so it does not burn to white")
	var start: int = _grid.removed_count
	# The hires walk out of the tent to the mountain first.
	var busy: Callable = func() -> bool: return _grid.removed_count > start + 20
	assert_true(await wait_until(busy, 10.0), "the big crew hardly smashes")
	var home: Callable = func() -> bool: return _main.stock.arrived > 0
	assert_true(await wait_until(home, 10.0))


func _on_knocked(_kind: ThingKind, _flyer: MeshInstance2D) -> void:
	_knocks += 1


func _on_hit(_at: Vector2) -> void:
	_hit_times.append(Time.get_ticks_msec())
	_knocks_at_hit.append(_knocks)


func _give(diamonds: int) -> void:
	_main.stock.diamonds += diamonds
	_main.shop.refresh(_main.stock.diamonds)


## A real left click on the shop button, through the viewport like a player's mouse.
func _click(item: Upgrades.Item) -> void:
	var at: Vector2 = _main.shop.buttons[item].get_global_rect().get_center()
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


## Drops a loose thing on the smasher's head and returns how long it then sees stars, in seconds.
func _bonk_and_time_the_stars() -> float:
	var smasher: Smasher = _main.smasher
	smasher.process_mode = Node.PROCESS_MODE_DISABLED
	smasher.position = Vector2(900, smasher.floor_y)
	smasher.process_mode = Node.PROCESS_MODE_INHERIT
	var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
	piece.position = smasher.head() + Vector2(0, -260)
	_main.debris.throw(piece)
	for i: int in 90:
		if smasher.is_bonked() or not is_instance_valid(piece):
			break
		piece.position.x = smasher.head().x
		await wait_process_frames(1)
	assert_true(smasher.is_bonked(), "not bonked")
	var dazed: Callable = func() -> bool: return smasher.bonk_state == Gremlin.Bonk.DAZED
	await wait_until(dazed, 3.0)
	var from: int = Time.get_ticks_msec()
	var up: Callable = func() -> bool: return not smasher.is_bonked()
	await wait_until(up, 4.0)
	return (Time.get_ticks_msec() - from) / 1000.0
