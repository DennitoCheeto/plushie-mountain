extends GutTest
## Spec 07 §8 and choice 4A (#114): a calmer screen. The crew's hits barely shake the screen; your
## fist and a golem's stomp do. A slider in the settings sets how much it shakes, from off to full,
## and is saved. The belt's sign stands on a board high above the belt's start, and its letters are
## big enough to read at every near zoom stop.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0
const SAVE: String = "user://test_38_calm_screen.dat"
## The most the screen may shake while only the crew works: barely.
const BARELY: float = 1.0
const ROW: int = 2
## Frames after a big slide in which the screen may still shake from it.
const SLIDE_FRAMES: int = 10

var _main: Main


func before_each() -> void:
	seed(114)
	SaveFile.erase(SAVE)
	DirAccess.remove_absolute(SAVE + ".options")
	_main = await _start()
	_main.stock.diamonds = RICH


func after_each() -> void:
	Engine.time_scale = 1.0
	SaveFile.erase(SAVE)
	DirAccess.remove_absolute(SAVE + ".options")


func test_the_crews_hits_barely_shake_the_screen_but_your_fist_and_a_golem_do() -> void:
	var tree: SkillTree = _main.upgrades.tree
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels["tents"] = 3
	GearKit.give(_main.upgrades, levels)
	for i: int in 5:
		assert_true(_main.buy(Upgrades.Item.SMASHER))
	var most: Array[float] = [0.0]
	# A big slide the crew sets off may shake the screen; only the frames after it settled count.
	var since_slide: Array[int] = [SLIDE_FRAMES]
	_main.mountain.slid.connect(func(_at: Vector2) -> void: since_slide[0] = 0)
	var hits: Array[int] = [0]
	for smasher: Smasher in _main.smashers:
		smasher.hit.connect(func(_at: Vector2) -> void: hits[0] += 1)
	var watch: Callable = func() -> void:
		since_slide[0] += 1
		if since_slide[0] > SLIDE_FRAMES:
			most[0] = maxf(most[0], _main.shake.amount)
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var worked: Callable = func() -> bool: return hits[0] >= 20
	assert_true(await wait_until(worked, 30.0), "the crew hit the mountain")
	get_tree().process_frame.disconnect(watch)
	Engine.time_scale = 1.0
	assert_lt(most[0], BARELY, "the crew's hits barely shake the screen")
	for smasher: Smasher in _main.smashers:
		smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var pulled: Array[float] = []
	_main.hands.pulled.connect(
		func(_kind: ThingKind, _flyer: MeshInstance2D) -> void: pulled.append(_main.shake.amount)
	)
	var at: Vector2i = _light_face(ROW)
	_button(at, true)
	var popped: Callable = func() -> bool: return not pulled.is_empty()
	assert_true(await wait_until(popped, 2.0), "the fist pulled a thing")
	_button(at, false)
	assert_gte(pulled[0], ScreenShake.FIST, "your fist shakes the screen")
	assert_gt(pulled[0], BARELY)
	_main.shake.amount = 0.0
	var golem: Golem = _main._add_golem(Main.RULES.face_x - 200.0)
	var stomped: Array[float] = []
	golem.stomped.connect(
		func(_at: Vector2, _radius: float) -> void: stomped.append(_main.shake.amount)
	)
	Engine.time_scale = 4.0
	var stomp: Callable = func() -> bool: return not stomped.is_empty()
	assert_true(await wait_until(stomp, 30.0), "the golem stomped")
	assert_gt(stomped[0], BARELY * 3.0, "a golem's stomp shakes the screen")


func test_the_shake_slider_goes_from_off_to_full_and_is_saved() -> void:
	var menu: GameMenu = _main.app.menu
	assert_almost_eq(_main.shake.strength, 1.0, 0.001, "a new game shakes fully")
	_main.app.open()
	menu.options_button.pressed.emit()
	assert_true(menu.shake_slider.is_visible_in_tree(), "the slider is in the options")
	assert_eq(menu.shake_label.text, "Full")
	menu.shake_slider.value = 0.0
	assert_almost_eq(_main.shake.strength, 0.0, 0.001)
	assert_eq(menu.shake_label.text, "Off")
	_main.shake.full()
	var moved: Array[bool] = [false]
	var watch: Callable = func() -> void:
		moved[0] = moved[0] or _main.world.position != Vector2.ZERO
	get_tree().process_frame.connect(watch)
	await wait_process_frames(5)
	get_tree().process_frame.disconnect(watch)
	assert_false(moved[0], "off: the world never moves")
	menu.shake_slider.value = 0.5
	assert_eq(menu.shake_label.text, "50%")
	assert_almost_eq(_main.shake.strength, 0.5, 0.001)
	_main.shake.full()
	await wait_process_frames(1)
	assert_lte(_main.world.position.length(), ScreenShake.MOST * 0.5 * sqrt(2.0) + 0.01)
	assert_true(_main.save())
	_main.free()
	var again: Main = await _start()
	assert_almost_eq(again.shake.strength, 0.5, 0.001, "the slider is saved")
	assert_almost_eq(again.app.menu.shake_slider.value, 0.5, 0.001, "and shown")
	assert_eq(again.app.menu.shake_label.text, "50%")


func test_the_belt_sign_stands_above_the_belts_start_and_reads_at_every_near_stop() -> void:
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 600.0
	_main.pit.rules = rules
	_main.spread_left = 1e9
	var tree: SkillTree = _main.upgrades.tree
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge(
		{"tents": 3, "workshop": 1, "big_mallet": 1, "ladders": 1, "level_1": 1, "lift": 1}, true
	)
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	GearKit.add(_main.upgrades, &"crank_belt")
	GearKit.add(_main.upgrades, &"belt")
	var runs: Callable = func() -> bool: return _main.belts.home_running()
	assert_true(await wait_until(runs, 10.0), "the belt never ran")
	var conveyors: Conveyors = _main.conveyors
	var signs: BeltSigns = conveyors.signs
	var signed: Array[Belt] = signs.signed_belts()
	assert_eq(signed.size(), 1, "one sign for the belt home")
	var belt: Belt = signed[0]
	for stop: float in _main.pixels.stops():
		if not _main.pixels.is_near(stop):
			continue
		_main.camera.zoom = Vector2.ONE * stop
		await wait_process_frames(1)
		var board: Rect2 = signs.small_rect(belt)
		var font_pixel: float = signs.sign_scale() * PixelArt.ART * stop
		assert_gte(font_pixel, BeltSigns.SCREEN_PIXELS, "letters big enough at %.2f" % stop)
		assert_almost_eq(board.get_center().x, belt.right, PixelArt.ART, "above the belt's start")
		assert_lt(board.end.y, conveyors.band_y(belt) - 30.0, "above the band")


func _start() -> Main:
	var scene: PackedScene = load("res://src/main/main.tscn")
	var made: Main = scene.instantiate()
	made.crew = Main.CREW.duplicate()
	made.crew.home_x = SHORT_ROAD_HOME
	made.crew.load_seconds = GearKit.QUICK_LOAD
	made.save_path = SAVE
	made.options_path = SAVE + ".options"
	add_child_autofree(made)
	made.bonks.rules = Main.CREW.duplicate()
	made.bonks.rules.bonk_chance = 0.0
	await wait_physics_frames(2)
	return made


## The front thing of the first row from `row` up that is not heavy (a hand cannot take those).
func _light_face(row: int) -> Vector2i:
	var grid: MountainGrid = _main.mountain.grid
	var at: Vector2i = Vector2i(grid.face(row), row)
	while grid.is_heavy(grid.id_at(at)):
		row += 1
		at = Vector2i(grid.face(row), row)
	return at


func _button(at: Vector2i, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _main.mountain.grid.centre(at)
	event.pressed = pressed
	_main._unhandled_input(event)
