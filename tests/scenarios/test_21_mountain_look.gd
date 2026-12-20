extends GutTest
## Spec 05 §8, step 2 (#71): the junk mountain and the dusk junkyard. Deeper things are darker and
## the dug edge is lit; a hit thing jumps, a heavy one shakes, falling things tumble by quarter
## turns, a find sparkles; the sky's horizon stays on the ground line, in whole pixels.

var _main: Main
var _mountain: Mountain
var _grid: MountainGrid


func before_each() -> void:
	seed(71)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.bonks.process_mode = Node.PROCESS_MODE_DISABLED
	_mountain = _main.mountain
	_grid = _mountain.grid
	await wait_physics_frames(2)


func test_the_edge_is_in_full_colour_and_lit_where_it_sees_the_sky_deeper_is_darker() -> void:
	var deep: int = 0
	var lit_tops: int = 0
	for at: Vector2i in _cells_in_view():
		var id: int = _grid.id_at(at)
		if _grid.finds.has(id) or _grid.is_heavy(id):
			continue
		var look: Color = _mountain.look_of(id)
		var depth: int = _grid.depth(at, 9)
		if depth == 0:
			assert_eq(look.r, 0.0, "a thing at the edge shows its own colours (%s)" % at)
		elif depth >= 3:
			assert_gte(look.r, 0.5, "a thing 3 deep is drawn at least 2 steps darker (%s)" % at)
			deep += 1
		var sky_above: bool = not _grid.is_solid(at + Vector2i(0, 1))
		assert_eq(look.g > 0.5, sky_above, "its top is lit only under open sky (%s)" % at)
		assert_eq(look.b > 0.5, not _grid.is_solid(at + Vector2i.LEFT), "left side (%s)" % at)
		lit_tops += int(sky_above)
	assert_gt(deep, 100, "most of the mountain in view lies deep")
	assert_gt(lit_tops, 4, "the top of the slope catches the sun")


func test_digging_brings_light_to_what_comes_to_the_edge_and_every_look_stays_right() -> void:
	var before: Dictionary[int, float] = {}
	for at: Vector2i in _cells_in_view():
		before[_grid.id_at(at)] = _mountain.look_of(_grid.id_at(at)).r
	var face: Vector2 = _grid.centre(Vector2i(_grid.face(2) + 2, 2))
	var each: Callable = func(_kind: ThingKind, flyer: MeshInstance2D) -> void: flyer.free()
	assert_gt(_mountain.loosen(face, 160.0, 25, each), 15)
	var still: Callable = func() -> bool: return _mountain.is_still()
	assert_true(await wait_until(still, 15.0), "the slides came to rest")
	await wait_process_frames(2)
	var came_to_light: int = 0
	for at: Vector2i in _cells_in_view():
		var id: int = _grid.id_at(at)
		var look: Color = _mountain.look_of(id)
		assert_eq(look, ThingLook.look(_grid, id, at), "the look fits where it lies (%s)" % at)
		came_to_light += int(before.get(id, 0.0) > 0.0 and look.r == 0.0)
	assert_gt(came_to_light, 3, "things that were inside are at the edge now, in full colour")


func test_a_hit_thing_jumps_and_a_heavy_one_shakes_on_whole_pixels() -> void:
	var heavy: int = -1
	var junk: int = -1
	for at: Vector2i in _cells_in_view():
		var id: int = _grid.id_at(at)
		if heavy < 0 and _grid.is_heavy(id) and _mountain.is_resting(id):
			heavy = id
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
				var other: int = _grid.id_at(at + side)
				if _grid.is_solid(at + side) and not _grid.is_heavy(other):
					junk = other
			_mountain.jolt(_grid.centre(at), _grid.rules.cell * 1.5)
	assert_gte(heavy, 0, "a heavy thing in view")
	assert_gte(junk, 0, "with junk next to it")
	var rose: bool = false
	var shook: bool = false
	for frame: int in 40:
		await wait_process_frames(1)
		for id: int in [heavy, junk]:
			var offset: Vector2 = _mountain.shown_pose(id).origin - _mountain.drawn_pose(id).origin
			assert_almost_eq(fposmod(offset.x, PixelArt.ART), 0.0, 0.001, "whole pixels")
			assert_almost_eq(fposmod(offset.y, PixelArt.ART), 0.0, 0.001, "whole pixels")
			if id == heavy:
				assert_eq(offset.y, 0.0, "a heavy thing does not jump")
				shook = shook or offset.x != 0.0
			else:
				assert_eq(offset.x, 0.0, "a light thing jumps straight up")
				assert_lte(offset.y, 0.0)
				rose = rose or offset.y < 0.0
	assert_true(rose, "the junk jumped")
	assert_true(shook, "the heavy thing shook")
	for id: int in [heavy, junk]:
		assert_false(_mountain.is_jolting(id), "and it is back down")
		assert_eq(_mountain.shown_pose(id), _mountain.drawn_pose(id))


func test_a_smasher_hit_makes_the_things_around_it_jump() -> void:
	var jumped: Array[int] = [0]
	_main.smasher.hit.connect(
		func(at: Vector2) -> void:
			var cell: Vector2i = _grid.cell_at(at)
			for row: int in range(cell.y - 1, cell.y + 2):
				for column: int in range(cell.x - 1, cell.x + 2):
					var spot: Vector2i = Vector2i(column, row)
					if _grid.is_solid(spot):
						jumped[0] += int(_mountain.is_jolting(_grid.id_at(spot)))
	)
	_main.smasher.process_mode = Node.PROCESS_MODE_INHERIT
	var hit: Callable = func() -> bool: return jumped[0] > 0
	assert_true(await wait_until(hit, 10.0), "things jumped where the tool landed")


func test_falling_things_tumble_by_quarter_turns_on_whole_pixels() -> void:
	var each: Callable = func(_kind: ThingKind, flyer: MeshInstance2D) -> void: flyer.free()
	var turned: int = 0
	var seen: int = 0
	for dig: int in 4:
		_mountain.loosen(_grid.centre(Vector2i(_grid.face(1), 1)), 120.0, 12, each)
		for frame: int in 30:
			await wait_process_frames(1)
			for id: int in _mountain.falling(0.0):
				var pose: Transform2D = _mountain.shown_pose(id)
				var quarters: float = pose.get_rotation() / (PI / 2.0)
				assert_almost_eq(quarters, roundf(quarters), 0.001, "a whole quarter turn")
				assert_almost_eq(fposmod(pose.origin.x, PixelArt.ART), 0.0, 0.001)
				assert_almost_eq(fposmod(pose.origin.y, PixelArt.ART), 0.0, 0.001)
				seen += 1
				turned += int(absf(quarters) > 0.5)
	assert_gt(seen, 20, "things fell")
	assert_gt(turned, 0, "some tumbled on their way")


func test_a_find_glints_a_few_stars_one_after_the_other() -> void:
	var finds: Finds = _main.finds
	var at: Vector2i = Vector2i(_grid.face(Main.CREW.reach_rows + 2), Main.CREW.reach_rows + 2)
	assert_true(finds.place(at))
	assert_eq(_mountain.look_of(_grid.id_at(at)), Color(0, 1, 1, 0), "a find is always bright")
	var frames: Dictionary[int, bool] = {}
	var lit: Dictionary[int, bool] = {}
	for i: int in roundi(Finds.GLINT_ROUND * 20.0):
		finds._time = i / 20.0
		var at_once: int = 0
		for glint: int in Finds.GLINTS.size():
			var picture: int = finds.glint_picture(glint)
			if picture >= 0:
				at_once += 1
				lit[glint] = true
				frames[picture] = true
		assert_lte(at_once, 2, "never a shimmer of many at once")
	assert_eq(lit.size(), Finds.GLINTS.size(), "every glint lights up")
	assert_eq(frames.size(), PixelArt.SPARKLE_FRAMES, "every picture of the star showed")


func test_the_sky_sits_on_the_ground_line_in_whole_pixels_at_every_stop() -> void:
	var backdrop: Backdrop = _main.backdrop
	var stops: PackedFloat32Array = _main.pixels.stops()
	for zoom: float in [stops[0], stops[1], stops[3], stops[stops.size() - 1]]:
		_main.zoom_to(zoom, Vector2(900, 500))
		await wait_process_frames(2)
		var view: Transform2D = _main.get_viewport().get_canvas_transform()
		var line: float = (view * Vector2(0, backdrop.ground_line())).y
		assert_almost_eq(backdrop.horizon().y, line, 1.0, "horizon on the ground line")
		var on_screen: float = backdrop.sky_pixel * _main.pixels.screen_scale
		assert_almost_eq(on_screen, roundf(on_screen), 0.0001, "whole screen pixels")
		assert_gte(on_screen, 1.0)
		if _main.pixels.is_near(_main.camera.zoom.x):
			var world: float = _main.camera.zoom.x * PixelArt.ART * _main.pixels.screen_scale
			assert_almost_eq(on_screen, world, 0.0001, "as big as the world's pixels")


## The cells of the mountain whose things are drawn one by one right now.
func _cells_in_view() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var first: Vector2i = _grid.cell_at(_mountain.view.position)
	var last: Vector2i = _grid.cell_at(_mountain.view.end)
	for column: int in range(maxi(first.x, -_grid.rules.apron), last.x + 1):
		for row: int in range(0, mini(_grid.height(column), first.y + 1)):
			var at: Vector2i = Vector2i(column, row)
			if _mountain.is_drawn(_grid.id_at(at)):
				cells.append(at)
	return cells
