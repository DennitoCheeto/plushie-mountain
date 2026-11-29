extends GutTest
## Removing things is heard, each material in its own way.

var _main: Main
var _heard: Array[StringName] = []


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	# Only the test removes things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)
	_heard.clear()
	_main.sounds.played.connect(func(sound: StringName) -> void: _heard.append(sound))


func test_pulling_each_material_plays_its_own_sound() -> void:
	var grid: MountainGrid = _main.mountain.grid
	var wanted: Array = ThingKind.Stuff.values()
	for row: int in 20:
		var at: Vector2i = Vector2i(grid.face(row), row)
		var id: int = grid.id_at(at)
		var stuff: ThingKind.Stuff = ThingLook.kind_of(grid, id).stuff
		if not wanted.has(stuff) or not grid.is_reachable(at):
			continue
		wanted.erase(stuff)
		await wait_seconds(0.4)
		_heard.clear()
		_main.hands.press(grid.centre(at))
		await wait_seconds(0.6)
		_main.hands.release()
		assert_ne(grid.id_at(at), id)
		# Once when grabbed, once when it pops loose.
		assert_gt(_heard.count(Sounds.of_stuff(stuff)), 1)
	assert_eq(wanted.size(), 0, "no thing of these materials at the face: %s" % [wanted])
