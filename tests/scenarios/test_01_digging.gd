extends GutTest
## Holding the mouse on a reachable thing removes it for good; a quick click lands one punch;
## buried ones stay and say why; the percentage matches; the mountain is far bigger than the screen.

## Longer than one pull.
const HOLD: float = 0.6
const ROW: int = 3

## Home right next to the mountain, as before spec 04.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	# These tests are about digging, hauling and buying, not the long road (test_09).
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	# Only the test removes things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


func test_holding_on_a_thing_removes_it_for_good() -> void:
	var at: Vector2i = _face(ROW)
	var id: int = _grid.id_at(at)
	_press(at)
	await wait_seconds(HOLD)
	_release(at)
	# A punch on its way still lands, then the fist rests.
	var resting: Callable = func() -> bool: return _main.hands.target == Mountain.NONE
	assert_true(await wait_until(resting, 2.0), "the fist never rested")
	assert_ne(_grid.id_at(at), id)
	assert_false(_main.mountain.is_drawn(id))


func test_a_thing_pops_loose_within_a_quarter_second() -> void:
	var at: Vector2i = _face(ROW)
	var id: int = _grid.id_at(at)
	_press(at)
	await wait_seconds(0.25)
	assert_ne(_grid.id_at(at), id)
	_release(at)


func test_a_quick_click_still_lands_its_punch_and_then_the_fist_rests() -> void:
	var at: Vector2i = _face(ROW)
	var id: int = _grid.id_at(at)
	_press(at)
	await wait_physics_frames(1)
	assert_eq(_main.hands.target, at, "it shakes")
	_release(at)
	await wait_seconds(HOLD)
	assert_ne(_grid.id_at(at), id, "the punch landed")
	var removed: int = _grid.removed_count
	assert_between(removed, 1, ceili(_main.upgrades.fist_most()), "one punch, no more")
	assert_eq(_main.hands.target, Mountain.NONE)
	await wait_seconds(HOLD)
	assert_eq(_grid.removed_count, removed, "the fist rests")


func test_a_buried_thing_stays_and_says_why() -> void:
	var at: Vector2i = _face(ROW) + Vector2i(6, 0)
	assert_false(_main.note_label.visible)
	_press(at)
	await wait_seconds(HOLD)
	assert_true(_grid.is_solid(at))
	assert_eq(_grid.removed_count, 0)
	assert_true(_main.note_label.visible)
	assert_eq(_main.note_label.text, Main.BURIED_NOTE)


func test_the_percentage_matches_what_was_removed() -> void:
	# It only carries here: nothing new comes loose.
	_main.hauler.mountain = null
	_main.hauler.state = Hauler.State.IDLE
	assert_eq(_main.percent_label.text, "Mountain removed: 0.000000%")
	for i: int in 3:
		# Click where nothing is sliding any more.
		assert_true(await wait_until(_grid.is_settled, 5.0), "the mountain never settled")
		var at: Vector2i = _light_face(ROW + i * 3)
		_press(at)
		await wait_physics_frames(_pull_frames())
		_release(at)
		# A punch on its way still lands.
		var resting: Callable = func() -> bool: return _main.hands.target == Mountain.NONE
		assert_true(await wait_until(resting, 2.0), "the fist never rested")
		assert_gt(_grid.removed_count, i)
	# It counts once the hauler has brought it all home.
	var removed: int = _grid.removed_count
	var all_home: Callable = func() -> bool: return _main.stock.arrived == removed
	assert_true(await wait_until(all_home, 60.0), "not everything came home")
	var share: String = Percent.text(removed, _main.mountain.grid.total)
	assert_eq(_main.percent_label.text, "Mountain removed: " + share)


func test_the_mountain_runs_off_the_screen_and_only_the_visible_part_is_drawn() -> void:
	var middle: int = _grid.rules.columns >> 1
	var far_corner: Vector2i = Vector2i(middle, _grid.height(middle) - 1)
	assert_true(_grid.is_solid(far_corner))
	assert_false(Rect2(Vector2.ZERO, Main.SCREEN).has_point(_grid.centre(far_corner)))
	assert_false(_main.mountain.is_drawn(_grid.id_at(far_corner)))
	assert_true(_main.mountain.is_drawn(_grid.id_at(_face(ROW))))


func _face(row: int) -> Vector2i:
	return Vector2i(_grid.face(row), row)


func _pull_frames() -> int:
	return ceili(_grid.rules.pull_seconds * Engine.physics_ticks_per_second) + 3


func _press(at: Vector2i) -> void:
	_button(at, true)


func _release(at: Vector2i) -> void:
	_button(at, false)


func _button(at: Vector2i, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _grid.centre(at)
	event.pressed = pressed
	_main._unhandled_input(event)


## The front thing of the first row from `row` up that is not heavy (a hand cannot take those).
func _light_face(row: int) -> Vector2i:
	while _grid.is_heavy(_grid.id_at(_face(row))):
		row += 1
	return _face(row)
