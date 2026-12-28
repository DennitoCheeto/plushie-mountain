extends GutTest
## Spec 04 (#30), spec 07 §6 (#117): heavy things (a suitcase, an armchair) crack with every hit
## and break into normal junk in the end. Hands and every tool crack them; the drill and a bear
## break one in a few hits. They never block a face for long.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0
## Longer than one pull.
const HOLD: float = 0.6
## Every tool up to the drill.
const DRILL: Dictionary = {"big_mallet": 1, "pickaxe": 1, "drill": 1}
const SAVE: String = "user://test_16_heavy.dat"
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main
var _grid: MountainGrid
## The heavy thing at the foot of the mountain, and its id.
var _at: Vector2i
var _id: int


func before_each() -> void:
	seed(117)
	var scene: PackedScene = MAIN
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
	_dig_to_a_heavy_thing()
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_punch_cracks_it_with_a_note_and_cracks_show() -> void:
	assert_false(_main.note_label.visible)
	_button(true)
	await wait_seconds(HOLD)
	_button(false)
	assert_eq(_grid.id_at(_at), _id, "one punch does not break it")
	assert_true(_main.note_label.visible)
	assert_eq(_main.note_label.text, Main.TOO_HEAVY_NOTE)
	assert_gt(_grid.cracks.get(_id, 0), 0, "it cracked")
	var resting: Callable = func() -> bool: return _main.hands.target == Mountain.NONE
	assert_true(await wait_until(resting, 2.0), "the fist never rested")
	await wait_physics_frames(2)
	assert_true(_main.mountain.is_shown(_id), "it lies where it was")
	assert_gt(CrackMarks.lines_for(_grid.crack_share(_id)), 0, "the cracks are drawn")


func test_enough_punches_break_it_into_junk_that_comes_off() -> void:
	var pulled: Array[int] = []
	_main.hands.pulled.connect(
		func(kind: ThingKind, flyer: MeshInstance2D) -> void:
			if flyer.get_meta(Mountain.THING, -1) == _id:
				assert_false(kind.heavy, "normal junk")
				pulled.append(_id)
	)
	_button(true)
	var off: Callable = func() -> bool: return not pulled.is_empty()
	assert_true(await wait_until(off, 10.0), "punching never broke it")
	_button(false)
	assert_true(_grid.broken.has(_id))
	assert_gte(_big_chips(), Main.HEAVY_CHIPS, "it bursts")
	assert_false(_main.note_label.text.contains("broke"), "without words (spec 08 §7)")


## Spec 08b §5 (#181): a big circle with a big thing in it hits the big thing, wherever the pointer is in it.
func test_a_big_thing_anywhere_in_the_circle_is_hit() -> void:
	_main.upgrades.tree.load_save({"strong_fist": 3})
	var beside: Vector2 = _grid.centre(_at) + Vector2(-_main.hands.radius() * 0.7, 0.0)
	assert_ne(_main.mountain.pick(beside), _at, "the pointer is not on it")
	_main.hands.press(beside)
	assert_eq(_main.hands.target_id, _id)
	_main.hands.release()
	var cracked: Callable = func() -> bool: return _grid.cracks.has(_id)
	assert_true(await wait_until(cracked, 2.0))
	assert_eq(_grid.cracks[_id], Main.RULES.hand_cracks + 3, "a crack more for each fist level")


func test_a_little_mallet_breaks_it_in_the_end() -> void:
	var smasher: Smasher = _main.smasher
	assert_eq(smasher.crack_power(), Main.CREW.tool_cracks[0])
	var broke: Array[int] = _watch_breaks()
	_only_the_lowest_row(smasher)
	smasher.position.x = smasher.stand_x()
	smasher.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 4.0
	var done: Callable = func() -> bool: return broke.has(_id)
	assert_true(await wait_until(done, 40.0), "the little mallet never broke it")


func test_the_drill_breaks_it_in_a_few_hits() -> void:
	_main.upgrades.tree.load_save(DRILL)
	var smasher: Smasher = _main.smasher
	assert_eq(smasher.crack_power(), Main.CREW.tool_cracks[3])
	var broke: Array[int] = _watch_breaks()
	var cracks: Array[int] = [0]
	_main.mountain.cracked.connect(
		func(_where: Vector2, _kind: ThingKind, _broke: bool) -> void: cracks[0] += 1
	)
	_only_the_lowest_row(smasher)
	smasher.position.x = smasher.stand_x()
	smasher.process_mode = Node.PROCESS_MODE_INHERIT
	var done: Callable = func() -> bool: return broke.has(_id)
	assert_true(await wait_until(done, 15.0), "the drill never broke it")
	assert_lte(cracks[0], ceili(float(Main.RULES.heavy_hits) / Main.CREW.tool_cracks[3]))


func test_a_bear_breaks_it_with_a_crack() -> void:
	_main.upgrades.tree.load_save({"workshop": 1})
	assert_true(_main.buy(Upgrades.Item.BIG))
	var big: BigGremlin = _main.bigs[0]
	assert_eq(big.crack_power(), Main.CREW.big_cracks, "with any tool")
	_only_the_lowest_row(big)
	big.position.x = big.stand_x()
	var heard: Array[StringName] = []
	_main.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	var broke: Array[int] = _watch_breaks()
	var done: Callable = func() -> bool: return broke.has(_id)
	Engine.time_scale = 2.0
	assert_true(await wait_until(done, 30.0), "the bear never broke it")
	assert_gte(_big_chips(), Main.HEAVY_CHIPS, "it bursts")
	assert_has(heard, Sounds.THUD)


func test_big_things_never_block_a_face_for_long() -> void:
	# From here on everything in the mountain is a big thing: the little mallet must get through.
	var rules: MountainRules = Main.RULES.duplicate()
	rules.heavy_first_column = -rules.apron
	rules.heavy_per_mille = 1000
	rules.pit_heavy_per_mille = -1000 * rules.pit_rows
	_grid.rules = rules
	var face: int = _grid.face(0)
	var broke: Array[int] = _watch_breaks()
	_main.smasher.position.x = _main.smasher.stand_x()
	_main.smasher.process_mode = Node.PROCESS_MODE_INHERIT
	_main.hauler.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 4.0
	var through: Callable = func() -> bool: return broke.size() >= 2
	assert_true(await wait_until(through, 60.0), "a face of big things blocked the little mallet")
	assert_gte(_main.loosened, 2, "the broken ones came loose as junk")
	assert_gte(_grid.face(0), face, "the face moved on or stayed")


func test_cracks_and_broken_big_things_are_saved() -> void:
	_main.save_path = SAVE
	_main.mountain.crack(_at, 5)
	# A big thing deep in the mountain broke (in a long fall, say): junk from then on.
	var deep: int = -1
	for id: int in _grid.stack_of(60):
		if _grid.is_heavy(id):
			deep = id
			break
	assert_true(_grid.crack(deep, Main.RULES.heavy_hits))
	assert_true(_main.save())
	var second: Main = MAIN.instantiate()
	second.save_path = SAVE
	add_child_autofree(second)
	await wait_physics_frames(2)
	var grid: MountainGrid = second.mountain.grid
	assert_eq(grid.cracks, _grid.cracks, "the cracks are all there")
	assert_eq(grid.broken, _grid.broken)
	assert_true(grid.is_heavy(_id), "still big, still cracked")
	assert_false(ThingLook.kind_of(grid, deep).heavy, "the broken one is junk")
	SaveFile.erase(SAVE)


## The ids of the heavy things that break from now on.
func _watch_breaks() -> Array[int]:
	var broke: Array[int] = []
	var before: Dictionary[int, bool] = _grid.broken.duplicate()
	_main.mountain.cracked.connect(
		func(_where: Vector2, _kind: ThingKind, did_break: bool) -> void:
			if not did_break:
				return
			for id: int in _grid.broken:
				if not before.has(id):
					before[id] = true
					broke.append(id)
	)
	return broke


## It aims at the lowest row only, so the test does not wait for it to pick that row.
func _only_the_lowest_row(smasher: Smasher) -> void:
	smasher.rules = Main.CREW.duplicate()
	smasher.rules.reach_rows = 1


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


## How many big chips of something that burst fly around now.
func _big_chips() -> int:
	var big: Callable = func(spark: Effects.Spark) -> bool:
		return spark.pixels == Effects.BURST_PIXELS
	return _main.effects.sparks.filter(big).size()
