extends GutTest
## Spec 06 §9 (#93): the fist hits an area. A click anywhere takes what can be taken inside the
## circle around the pointer, nearest first; fist upgrades make the circle bigger and take more per
## punch; a click on empty air makes a small puff and nothing else. (Heavy things in the circle shake
## but stay: test_16 and test_17.)

const RICH: int = 2_000_000_000
const ROW: int = 3
## Home right next to the mountain, as in the other tests about your hands.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _grid: MountainGrid
## The drawings `Hands.pulled` handed over, in order.
var _pulled: Array[MeshInstance2D] = []


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	# Only the test removes things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_grid = _main.mountain.grid
	_pulled.clear()
	_main.hands.pulled.connect(
		func(_kind: ThingKind, flyer: MeshInstance2D) -> void: _pulled.append(flyer)
	)
	await wait_physics_frames(2)


func test_a_click_in_the_air_next_to_the_mountain_takes_the_nearest_things() -> void:
	var face: Vector2i = _light_face(ROW)
	var id: int = _grid.id_at(face)
	# Most of a cell to the left of the front thing: in the air, not on it.
	var point: Vector2 = _grid.centre(face) + Vector2(-0.8 * _grid.rules.cell, 0.0)
	assert_false(_grid.is_solid(_grid.cell_at(point)), "the click is in the air")
	await _click(point)
	assert_between(_pulled.size(), 1, ceili(_main.upgrades.fist_most()), "one punch")
	assert_eq(_pulled[0].get_meta(Mountain.THING), id, "the nearest thing first")
	assert_ne(_grid.id_at(face), id)
	var reach: float = _main.hands.radius() + _grid.rules.cell
	for flyer: MeshInstance2D in _pulled:
		assert_lt(flyer.position.distance_to(point), reach, "only from inside the circle")


func test_fist_upgrades_make_the_circle_bigger_and_take_more_per_punch() -> void:
	var bare: float = _main.hands.radius()
	assert_gt(bare, 0.0, "bare hands already have a circle")
	await _click(_grid.centre(_light_face(ROW)))
	var bare_punch: int = _pulled.size()
	assert_between(bare_punch, 1, ceili(Main.SHOP.fist_most[0]))
	_main.stock.diamonds = RICH
	for i: int in 3:
		assert_true(_main.buy_node(&"strong_fist"))
	assert_gt(_main.hands.radius(), bare * 3.0, "a much bigger circle")
	assert_true(await wait_until(_grid.is_settled, 5.0), "the mountain never settled")
	_pulled.clear()
	await _click(_grid.centre(_light_face(ROW)))
	assert_gt(_pulled.size(), bare_punch, "more things per punch")


func test_a_click_on_empty_air_makes_a_small_puff_and_nothing_else() -> void:
	var point: Vector2 = _grid.centre(Vector2i(_grid.face(ROW) - 15, ROW + 15))
	assert_false(_main.mountain.has_any(point, _main.hands.radius()), "nothing near")
	watch_signals(_main.hands)
	var rings: int = _main.effects.rings.size()
	await _click(point)
	assert_signal_emitted(_main.hands, "puffed")
	assert_eq(_grid.removed_count, 0)
	assert_false(_main.note_label.visible, "nothing to say")
	assert_eq(_main.effects.rings.size(), rings + 1, "one small puff")
	var puff: Variant = _main.effects.rings[-1]
	assert_eq(puff.color, Effects.DUST)
	assert_eq(puff.size, Main.PUFF_SIZE)


## Presses and lets go at once, then waits until the punch has landed.
func _click(point: Vector2) -> void:
	_button(point, true)
	await wait_physics_frames(1)
	_button(point, false)
	var resting: Callable = func() -> bool: return _main.hands.target == Mountain.NONE
	assert_true(await wait_until(resting, 2.0), "the fist never rested")


func _button(point: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _main.to_screen(point)
	event.pressed = pressed
	_main._unhandled_input(event)


## The front thing of the first row from `row` up that is not heavy.
func _light_face(row: int) -> Vector2i:
	while _grid.is_heavy(_grid.id_at(Vector2i(_grid.face(row), row))):
		row += 1
	return Vector2i(_grid.face(row), row)
