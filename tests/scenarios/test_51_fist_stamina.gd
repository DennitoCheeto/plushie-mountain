extends GutTest
## Spec 08 §4 (#146): held down, the fist punches at full strength for about 8 seconds, then it is
## tired: weak punches, a red bar under the pointer and a word about it, but it never stops. Let go
## and it is rested after about 6 seconds. Stamina survives closing the game.

const PATH: String = "user://test_fist_stamina.dat"
const ROW: int = 3
const SHORT_ROAD_HOME: float = 90.0
const RICH: int = 10_000_000

var _main: Main
var _hands: Hands
var _grid: MountainGrid


func before_each() -> void:
	SaveFile.erase(PATH)
	_main = _start()
	await wait_physics_frames(2)


func after_each() -> void:
	SaveFile.erase(PATH)


func _start() -> Main:
	var scene: PackedScene = load("res://src/main/main.tscn")
	var main: Main = scene.instantiate()
	main.crew = Main.CREW.duplicate()
	main.crew.home_x = SHORT_ROAD_HOME
	main.crew.load_seconds = GearKit.QUICK_LOAD
	main.save_path = PATH
	add_child_autofree(main)
	# Only the fist removes things here.
	main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_hands = main.hands
	_grid = main.mountain.grid
	return main


func test_a_fist_held_down_gets_tired_but_never_stops() -> void:
	assert_false(_hands.bar.visible, "nothing to see while it rests")
	var full: float = _hands.stamina.full_seconds()
	var spent: float = await _hold(full * 0.5)
	assert_true(_hands.bar.visible, "the bar shows")
	assert_between(_hands.bar.filled(), 3, StaminaBar.WIDE - 3, "half gone")
	assert_eq(_hands.bar.colour(), StaminaBar.FRESH)
	assert_eq(_hands.bar.position, _hands.pointer, "by the pointer")
	var fresh: float = _grid.removed_count / spent
	assert_false(_main.note_label.visible)
	var tired: Callable = func() -> bool: return _hands.is_tired()
	while not tired.call() and spent < full * 2.0:
		spent += await _hold(0.2)
	assert_between(spent, full * 0.9, full * 1.4, "about 8 seconds of punches")
	await _hold(1.5)
	assert_eq(_main.note_label.text, Hands.TIRED_NOTE, "it says so")
	assert_eq(_hands.bar.colour(), StaminaBar.TIRED, "the bar is red")
	var before: int = _grid.removed_count
	var weak_seconds: float = await _hold(10.0)
	var weak: float = (_grid.removed_count - before) / weak_seconds
	assert_gt(weak, 0.0, "never locked out")
	assert_lt(weak, fresh * 0.4, "but weak: %.1f a second, rested %.1f" % [weak, fresh])
	assert_true(_hands.is_tired(), "holding on is no rest")


## Where much slides, what a tired fist aims at is often gone before its slow punch lands.
func test_a_weak_punch_lands_even_when_its_thing_slides_away() -> void:
	_hands.stamina.share = 0.0
	_hands.press(_grid.centre(Vector2i(_grid.face(ROW), ROW)))
	_hands.progress = 0.8
	assert_true(_main.mountain.remove(_hands.target), "somebody else took it")
	_hands.pointer = _grid.centre(Vector2i(_grid.face(ROW), ROW))
	_hands._process(0.001)
	assert_ne(_hands.target, Mountain.NONE, "it aims at the next thing")
	assert_gte(_hands.progress, 0.8, "and the punch goes on")


## While far too much lies around the fist cannot fill the ground further: what is pressed for lack of
## room is paid although nobody carried it.
func test_punches_are_weak_while_too_much_lies_around() -> void:
	var all: int = Main.CREW.piles_most + Main.CREW.fist_extra
	assert_lt(all, Main.RULES.most_loose, "the crew and the fist together")
	_main.crew.pile_limit = 1
	_main.crew.pile_per_carry = 0
	_main.crew.fist_extra = 3
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	while not _hands.is_crowded():
		await _hold(0.1)
	_hands.stamina.share = 1.0
	_hands.release()
	await wait_until(func() -> bool: return _hands.target == Mountain.NONE, 2.0)
	_main.note_label.text = ""
	_hands.stamina.share = 1.0
	await wait_process_frames(2)
	_hands.press(_grid.centre(Vector2i(_grid.face(ROW), ROW)))
	assert_true(_hands.is_crowded())
	assert_eq(_main.note_label.text, Hands.FULL_NOTE, "it says why")
	assert_gt(_hands._this_pull(), _hands.pull_seconds(), "a weak punch")
	await _hold(0.5)
	assert_eq(_hands.stamina.share, 1.0, "that costs nothing")
	assert_eq(_hands.bar.colour(), StaminaBar.TIRED)
	_main.crew.fist_extra = 1000
	assert_false(_hands.is_crowded(), "room again")


func test_letting_go_rests_the_fist() -> void:
	_hands.stamina.share = 0.0
	var rest: float = _hands.stamina.rest_seconds()
	var time: float = 0.0
	while not _hands.stamina.is_full() and time < rest * 2.0:
		await get_tree().process_frame
		time += get_process_delta_time()
	assert_between(time, rest * 0.9, rest * 1.3)
	await wait_process_frames(2)
	assert_false(_hands.bar.visible, "rested: the bar goes away")


func test_stamina_nodes_make_the_burst_longer() -> void:
	_main.stock.diamonds = RICH
	assert_true(_main.buy_node(&"strong_fist"))
	var before: float = _hands.stamina.full_seconds()
	assert_true(_main.buy_node(&"deep_breath"))
	assert_gt(_hands.stamina.full_seconds(), before * 1.2)


func test_the_bar_can_be_read_at_every_zoom() -> void:
	_hands.stamina.share = 0.5
	for stop: float in _main.pixels.stops():
		_main.zoom_to(stop)
		_hands.stamina.share = 0.5
		await wait_process_frames(2)
		assert_true(_hands.bar.visible)
		var pixel: float = _hands.bar.scale.x * _main.camera.zoom.x
		assert_gte(pixel, StaminaBar.LEAST - 0.001, "zoom %s" % stop)


func test_stamina_survives_closing_the_game() -> void:
	_hands.stamina.share = 0.25
	var before: Dictionary = _main.save_data()
	assert_true(_main.save())
	remove_child(_main)
	var second: Main = _start()
	assert_eq(second.hands.stamina.share, 0.25)
	assert_eq_deep(second.save_data()["stamina"], before["stamina"])


## Holds the fist on the face, following it as it moves back, for `seconds` of game time. Gives how
## long it really was.
func _hold(seconds: float) -> float:
	var time: float = 0.0
	while time < seconds:
		var at: Vector2 = _grid.centre(Vector2i(_grid.face(ROW), ROW))
		if _hands.holding:
			_hands.move(at)
		else:
			_hands.press(at)
		await get_tree().process_frame
		time += get_process_delta_time()
	return time
