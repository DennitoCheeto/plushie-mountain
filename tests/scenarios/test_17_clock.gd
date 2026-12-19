extends GutTest
## Spec 04 (#31): the grandfather clock is in view from the start; hands only crack it. Bringing it
## down is the first big moment: it strikes, the whole crew cheers, and then the game goes on.

const RICH: int = 10_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0
## Longer than one pull.
const HOLD: float = 0.6

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_the_clock_is_in_view_from_the_start() -> void:
	var at: Vector2i = _clock_cell()
	assert_true(_main.view_rect().has_point(_grid.centre(at)), "seen at the first look")
	assert_true(_main.mountain.is_shown(_grid.clock_id))
	assert_eq(ThingLook.kind_of(_grid, _grid.clock_id).id, &"clock")
	assert_gt(
		ThingLook.shape_of(_grid, _grid.clock_id).scale_by,
		ThingLook.shape_of(_grid, _grid.id_at(at - Vector2i(0, 1))).scale_by,
		"drawn bigger than the things around it"
	)


func test_a_punch_only_cracks_the_clock() -> void:
	var at: Vector2i = _clock_cell()
	_button(at, true)
	await wait_seconds(HOLD)
	# The punch takes what lies around it; the clock itself shakes and cracks (spec 07 §6).
	assert_ne(_clock_cell(), Finds.NOWHERE, "it stays in the mountain")
	assert_eq(_main.hands.target_id, _grid.clock_id, "it is held and shakes")
	assert_eq(_main.note_label.text, Main.TOO_HEAVY_NOTE)
	_button(at, false)
	assert_gt(_grid.cracks.get(_grid.clock_id, 0), 0, "it cracked")


func test_no_find_ever_turns_up_in_the_clock() -> void:
	assert_false(_main.finds.place(_clock_cell()))
	assert_false(_grid.finds.has(_grid.clock_id))


func test_bringing_down_the_clock_makes_the_whole_crew_cheer_then_the_game_goes_on() -> void:
	_dig_until_the_clock_is_at_the_foot()
	_main.upgrades.tree.load_save({"workshop": 1})
	assert_true(_main.buy(Upgrades.Item.BIG))
	var big: BigGremlin = _main.bigs[0]
	# It aims at the lowest rows only, so the test does not wait for it to pick them.
	big.rules = Main.CREW.duplicate()
	big.rules.reach_rows = 1
	# Nobody hauls here: it would help carry its own pile all the time.
	big.rules.help_from = 1.0
	big.position.x = big.stand_x()
	var heard: Array[StringName] = []
	_main.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	var down: Callable = func() -> bool: return _grid.locate(_grid.clock_id, 0) == Vector2i(-1, -1)
	# It takes `clock_hits` cracks: a few of its slow smashes.
	Engine.time_scale = 3.0
	assert_true(await wait_until(down, 45.0), "the big gremlin never brought it down")
	Engine.time_scale = 1.0
	await wait_physics_frames(2)
	assert_eq(_main.note_label.text, Main.CLOCK_NOTE)
	assert_has(heard, Sounds.CLOCK, "the clock strikes")
	for gremlin: Gremlin in _main.everyone() + _main.builders:
		assert_true(gremlin.is_cheering(), "everyone cheers")
	var sparkles: int = 0
	for node: Node in _main.world.get_children():
		if node is Sparkle:
			sparkles += 1
	assert_gte(sparkles, Main.CLOCK_CONFETTI, "confetti")
	# Then everyone goes back to work.
	var hits: Array[int] = [0]
	big.hit.connect(func(_at: Vector2) -> void: hits[0] += 1)
	await wait_seconds(Main.CLOCK_CHEER_SECONDS + 0.2)
	for gremlin: Gremlin in _main.everyone() + _main.builders:
		# The test switched the first smasher and hauler off, so their time stands still.
		if gremlin.can_process():
			assert_false(gremlin.is_cheering())
	var working: Callable = func() -> bool: return hits[0] > 0
	assert_true(await wait_until(working, 10.0), "the big gremlin hits again")


## Where the clock is now.
func _clock_cell() -> Vector2i:
	return _grid.locate(_grid.clock_id, Main.RULES.clock_column)


## Takes the front of the lowest row until the clock lies at the front of one of the rows a big
## gremlin's chunk takes, and looks at it.
func _dig_until_the_clock_is_at_the_foot() -> void:
	var at: Vector2i = _clock_cell()
	for i: int in 5000:
		at = _clock_cell()
		if at.y < Main.CREW.big_chunk_rows and at.x == _grid.face(at.y):
			break
		_grid.remove(Vector2i(_grid.face(0), 0))
		while not _grid.is_settled():
			_grid.settle_step()
	assert_true(at.y < Main.CREW.big_chunk_rows and at.x == _grid.face(at.y), "dug to the clock")
	_main.look_at_point(_grid.centre(at))
	# Draw the dug mountain again from scratch.
	var view: Rect2 = _main.mountain.view
	_main.mountain.set_view(view, false)
	_main.mountain.set_view(view, true)
	_main.mountain.fill_all()


func _button(at: Vector2i, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = _main.to_screen(_grid.centre(at))
	event.pressed = pressed
	_main._unhandled_input(event)
