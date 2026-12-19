extends GutTest
## Spec 05, step 1 (#70): the crew are pixel-art raccoons whose picture follows what they do, the
## mountain is made of pixel art, and the wheel zooms in whole-pixel stops with a short slide.

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


func test_the_whole_crew_is_pixel_art() -> void:
	var crew: Array[Gremlin] = [_main.smasher, _main.hauler]
	crew.append_array(_main.builders)
	crew.append(add_child_autofree(BigGremlin.new(_main.mountain, Main.CREW, _main.upgrades)))
	crew.append(add_child_autofree(Golem.new(_main.mountain, Main.CREW, _main.upgrades)))
	for each: Gremlin in crew:
		assert_eq(each._sprite.texture.resource_path, each._sheet().path, "a picture of its sheet")
		assert_gte(each.frame(), 0)


func test_the_smasher_winds_up_hits_and_walks_in_its_pictures() -> void:
	var seen: Dictionary[int, bool] = {}
	var frames: Dictionary[int, bool] = {}
	_main.smasher.position.x -= 300.0
	for i: int in 240:
		await wait_process_frames(1)
		var frame: int = _main.smasher.frame()
		var anim: PixelArt.Anim = _main.smasher.anim()
		var first: int = PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, anim, 0)
		assert_between(
			frame, first, first + PixelArt.FRAMES[anim] - 1, "the frame shows its action"
		)
		seen[anim] = true
		frames[frame] = true
	assert_true(seen.has(PixelArt.Anim.WALK), "it walked up to the mountain")
	assert_true(seen.has(PixelArt.Anim.WORK), "it swung its tool")
	var wind_up: int = PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, PixelArt.Anim.WORK, 0)
	assert_true(frames.has(wind_up), "wound up")
	assert_true(frames.has(wind_up + 1), "and hit")
	var walk: int = PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, PixelArt.Anim.WALK, 0)
	var steps: int = 0
	for step: int in PixelArt.FRAMES[PixelArt.Anim.WALK]:
		steps += int(frames.has(walk + step))
	assert_eq(steps, PixelArt.FRAMES[PixelArt.Anim.WALK], "every step of the walk played")


func test_a_hauler_walks_with_a_load_in_the_carry_pictures_facing_its_way() -> void:
	# No bonks: getting up, it already walks in the getting-up picture (test_22 is about bonks).
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	var hauler: Hauler = _main.hauler
	# A full load takes 39 s: quick loading, or one trip hardly fits (#145 made loading slow).
	hauler.rules = Main.CREW.duplicate()
	hauler.rules.load_seconds = GearKit.QUICK_LOAD
	# A way back from the mountain, so that it walks out empty-handed first.
	hauler.position.x -= 300.0
	# Its own pile at the face, laid now: the smasher runs in real time but the hauler in the test's
	# steps, so a slow or fast machine had a different amount knocked loose in time (a CI flake).
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in 12:
		_main.debris.lay(_loose_thing(Vector2(_main.smasher.position.x, Main.RULES.ground_y)))
	# The test moves it on frame by frame itself, so that each step is seen on its own.
	hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var carried_left: int = 0
	var walked_empty: int = 0
	for i: int in 6000:
		await wait_process_frames(1)
		var before: float = hauler.position.x
		hauler._process(1.0 / 60.0)
		var moved: float = hauler.position.x - before
		# Its first steps show it pushing off (test_34).
		if absf(moved) < 0.01 or hauler.is_bonked() or hauler.anim() == PixelArt.Anim.START:
			continue
		assert_eq(hauler._sprite.flip_h, moved < 0.0, "it faces the way it walks")
		if hauler.carried() > 0:
			assert_eq(hauler.anim(), PixelArt.Anim.PUSH)
			carried_left += int(moved < 0.0)
		else:
			assert_eq(hauler.anim(), PixelArt.Anim.PUSH, "the empty wheelbarrow")
			walked_empty += 1
		if carried_left > 30 and walked_empty > 3:
			break
	assert_gt(carried_left, 30, "it carried a load home")
	assert_gt(walked_empty, 3, "and walked empty-handed to a loose thing")


## A thing taken off the mountain's top, lying loose at `at`.
func _loose_thing(at: Vector2) -> MeshInstance2D:
	var column: int = 900
	var cell: Vector2i = Vector2i(column, _grid.height(column) - 1)
	while _grid.is_heavy(_grid.id_at(cell)):
		column += 1
		cell = Vector2i(column, _grid.height(column) - 1)
	var kind: ThingKind = ThingLook.kind_of(_grid, _grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell, true))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	return node


func test_a_raccoon_standing_still_blinks_now_and_then() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var hauler: Hauler = _main.hauler
	hauler.process_mode = Node.PROCESS_MODE_DISABLED
	hauler.state = Hauler.State.IDLE
	hauler._walked = false
	var open: int = PixelArt.raccoon_frame(PixelArt.Kind.HAULER, PixelArt.Anim.IDLE, 0)
	var shut: int = open + 1
	var seen: Dictionary[int, bool] = {}
	# Its job stands still; only the look goes on.
	for i: int in 600:
		hauler._animate()
		hauler._blink -= 1.0 / 60.0
		if hauler._blink < -2.0:
			hauler._blink = 0.12
		seen[hauler.frame()] = true
	assert_true(seen.has(open), "eyes open")
	assert_true(seen.has(shut), "and a blink")


func test_the_mountain_is_drawn_in_whole_art_pixels_and_lies_upright() -> void:
	for row: int in 6:
		var at: Vector2i = Vector2i(_grid.face(row) + 2, row)
		var id: int = _grid.id_at(at)
		var pose: Transform2D = ThingLook.pose(_grid, id, at)
		assert_eq(pose.get_rotation(), 0.0)
		assert_almost_eq(fposmod(pose.origin.x, PixelArt.ART), 0.0, 0.001)
		assert_almost_eq(fposmod(pose.origin.y, PixelArt.ART), 0.0, 0.001)
		var mesh: ArrayMesh = ThingLook.shape_of(_grid, id).mesh()
		var points: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for point: Vector2 in points:
			assert_almost_eq(fposmod(point.x, PixelArt.ART), 0.0, 0.001)


func test_the_wheel_rests_only_where_art_pixels_are_whole_screen_pixels() -> void:
	var pointer: Vector2 = Vector2(1200, 600)
	for outwards: bool in [true, true, true, false, true, true]:
		_wheel(outwards, pointer)
		await wait_process_frames(2)
		assert_true(_main.is_sliding(), "it slides")
		await wait_seconds(PixelZoom.SLIDE_SECONDS + 0.1)
		assert_false(_main.is_sliding())
		var zoom: float = _main.camera.zoom.x
		assert_true(zoom in _main.pixels.stops(), "it rests on a stop")
		if _main.pixels.is_near(zoom):
			var on_screen: float = zoom * PixelArt.ART * _main.pixels.screen_scale
			assert_almost_eq(on_screen, roundf(on_screen), 0.0001, "whole pixels")


func _wheel(outwards: bool, at: Vector2) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_DOWN if outwards else MOUSE_BUTTON_WHEEL_UP
	event.position = at
	event.pressed = true
	_main._unhandled_input(event)
