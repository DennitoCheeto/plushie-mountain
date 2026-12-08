extends GutTest
## Spec 04 (#30): heavy things (a suitcase, an armchair) do not budge for hands or small tools and
## say so; a big gremlin or a smasher with the drill breaks them loose.

const RICH: int = 10_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0
## Longer than one pull.
const HOLD: float = 0.6
## Every tool up to the drill.
const DRILL: Dictionary = {"big_mallet": 1, "pickaxe": 1, "drill": 1}

var _main: Main
var _grid: MountainGrid
## The heavy thing at the foot of the mountain, and its id.
var _at: Vector2i
var _id: int


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	_grid = _main.mountain.grid
	_dig_to_a_heavy_thing()
	await wait_physics_frames(2)


func test_a_heavy_thing_shakes_in_your_hand_says_it_is_too_heavy_and_stays() -> void:
	assert_false(_main.note_label.visible)
	_button(true)
	await wait_seconds(HOLD)
	assert_eq(_grid.id_at(_at), _id, "it does not budge")
	assert_eq(_main.hands.target, _at, "it is held and shakes")
	assert_true(_main.note_label.visible)
	assert_eq(_main.note_label.text, Main.TOO_HEAVY_NOTE)
	_button(false)
	var resting: Callable = func() -> bool: return _main.hands.target == Mountain.NONE
	assert_true(await wait_until(resting, 2.0), "the fist never rested")
	await wait_physics_frames(2)
	assert_true(_main.mountain.is_shown(_id), "it lies where it was")
	assert_eq(_grid.id_at(_at), _id, "the punch took only what lay around it")


func test_a_smasher_with_a_little_mallet_leaves_it_lying() -> void:
	var smasher: Smasher = _main.smasher
	assert_false(smasher.is_strong())
	var knocked: Array[StringName] = []
	smasher.knocked.connect(
		func(kind: ThingKind, _flyer: MeshInstance2D) -> void: knocked.append(kind.id)
	)
	smasher.position.x = smasher.stand_x()
	smasher.process_mode = Node.PROCESS_MODE_INHERIT
	var busy: Callable = func() -> bool: return knocked.size() >= 6
	assert_true(await wait_until(busy, 15.0), "it digs on around the heavy thing")
	assert_eq(_grid.locate(_id, _at.x), _at, "the heavy thing is still there")
	for kind: StringName in knocked:
		assert_false(kind in [&"suitcase", &"armchair"])


func test_the_drill_breaks_heavy_things() -> void:
	assert_eq(Smasher.cell_in_row(_grid, 0, _main.smasher.is_strong()), Mountain.NONE)
	_main.upgrades.tree.load_save(DRILL)
	assert_eq(_main.upgrades.tool_level(), Main.CREW.heavy_tool_level)
	assert_true(_main.smasher.is_strong())
	assert_eq(Smasher.cell_in_row(_grid, 0, _main.smasher.is_strong()), _at, "it aims at it")


func test_a_big_gremlin_breaks_it_loose_with_a_crack() -> void:
	_main.upgrades.tree.load_save({"workshop": 1})
	assert_true(_main.buy(Upgrades.Item.BIG))
	var big: BigGremlin = _main.bigs[0]
	assert_true(big.is_strong(), "with any tool")
	# It aims at the lowest row only, so the test does not wait for it to pick that row.
	big.rules = Main.CREW.duplicate()
	big.rules.reach_rows = 1
	big.position.x = big.stand_x()
	var heard: Array[StringName] = []
	_main.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	var broken: Callable = func() -> bool: return _grid.locate(_id, _at.x) == Vector2i(-1, -1)
	assert_true(await wait_until(broken, 15.0), "the big gremlin never broke it")
	assert_string_contains(_main.note_label.text, "broke loose")
	assert_has(heard, Sounds.THUD)
	var loose: bool = false
	for node: Node in _main.debris.things():
		if node.has_meta(Mountain.THING) and node.get_meta(Mountain.THING) == _id:
			loose = true
	assert_true(loose, "it lies around for the haulers")


## Takes the front of the lowest row until a heavy thing lies there, and looks at it.
func _dig_to_a_heavy_thing() -> void:
	for i: int in 5000:
		_at = Vector2i(_grid.face(0), 0)
		var id: int = _grid.id_at(_at)
		# The grandfather clock has its own test (test_17).
		if _grid.is_heavy(id) and not _grid.is_clock(id):
			break
		_grid.remove(_at)
		while not _grid.is_settled():
			_grid.settle_step()
	_id = _grid.id_at(_at)
	assert_true(_grid.is_heavy(_id), "no heavy thing came to the front")
	_main.look_at_point(_grid.centre(_at))
	# Draw the dug mountain again from scratch.
	var view: Rect2 = _main.mountain.view
	_main.mountain.set_view(view, false)
	_main.mountain.set_view(view, true)
	_main.mountain.fill_all()


func _button(pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _main.to_screen(_grid.centre(_at))
	event.pressed = pressed
	_main._unhandled_input(event)
