extends GutTest
## Spec 08b §6 (#182): easy to read at the mountain. The signs at the belts never overlap each other or
## another depth, and say more when you point at a belt's start; the heap lies behind the crew and never
## over the mountain; the walkway, the belt and the road look different; the road and the earth follow
## what was dug away.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 10_000_000
const SHORT_ROAD_HOME: float = -300.0
const COLUMN: int = 60

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	seed(182)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_no_two_signs_overlap_and_none_covers_another_depth() -> void:
	await _start_late()
	# The belts are too short now, so that their boards have the most to say.
	var machines: Machines = _main.upgrades.machines
	var saved: Dictionary = machines.to_save()
	for i: int in 18:
		saved["bought"].erase("longer_%d" % i)
	machines.load_save(saved)
	_main.pit.rules = _main.pit.rules.duplicate()
	_main.pit.rules.belt_reach = 500.0
	var signs: BeltSigns = _main.conveyors.signs
	for level: int in _main.pit.levels():
		_main.belts.level_belt(level).pile.assign(_things(40))
	var said: int = 0
	for stop: float in _main.pixels.stops():
		for level: int in _main.pit.levels():
			var belt: Belt = _main.belts.level_belt(level)
			_main.zoom_to(stop)
			_main.look_at_point(Vector2(belt.right, _main.conveyors.band_y(belt)))
			_point_at(Vector2(belt.right, _main.conveyors.band_y(belt)))
			_main._follow_view()
			var boards: Array[Rect2] = signs.boards()
			for i: int in boards.size():
				for other: int in i:
					assert_false(
						boards[i].intersects(boards[other]),
						"boards %d and %d, depth %d, zoom %.2f" % [i, other, level, stop]
					)
			if not _main.pixels.is_near(stop):
				assert_eq(boards.size(), 0, "no boards from far away")
				continue
			said += 1
			assert_eq(signs.pointed_belt(), belt, "it is pointed at")
			assert_string_contains(signs.details(belt), "40 waiting")
			assert_string_contains(signs.details(belt), "further on")
			for board: Rect2 in [signs.small_rect(belt), signs.details_rect(belt)]:
				assert_lt(board.end.y, _main.pit.level_y(level), "over its own walkway")
				if level > 0:
					var above: float = _main.pit.level_y(level - 1) + Shaft.PLANK_BELOW
					assert_gt(board.position.y, above, "under the depth above")
	assert_gt(said, _main.pit.levels(), "looked at every belt")


func test_pointing_at_a_belts_start_says_more_until_the_fist_works() -> void:
	await _start_late()
	var signs: BeltSigns = _main.conveyors.signs
	var belt: Belt = _main.belts.level_belt(1)
	_main.look_at_point(Vector2(belt.right, _main.conveyors.band_y(belt)))
	_point_at(Vector2(belt.right - 900.0, _main.conveyors.band_y(belt)))
	_main._follow_view()
	var small: int = signs.boards().size()
	assert_eq(small, signs.signed_belts().size(), "one small board a belt")
	_point_at(Vector2(belt.right, _main.conveyors.band_y(belt)))
	_main._follow_view()
	assert_eq(signs.boards().size(), small + 1, "and one with the details")
	assert_gt(signs._front.z_index, 0, "in front of the crew")
	_main.hands.holding = true
	_main._follow_view()
	assert_eq(signs.boards().size(), small, "not while punching there")


func test_the_heap_lies_in_front_of_the_face_and_behind_the_crew() -> void:
	await _start_late()
	Engine.time_scale = 4.0
	var over: Array[String] = []
	var looked: Array[int] = [0]
	var watch: Callable = func() -> void:
		for node: MeshInstance2D in _main.debris._lying:
			var level: int = Debris.level_of(node)
			looked[0] += 1
			if node.position.x > _main.pit.face_x(_grid, level):
				over.append("depth %d at %.0f" % [level, node.position.x])
	get_tree().process_frame.connect(watch)
	for level: int in [0, 1, 2]:
		var at: Vector2i = Vector2i(
			_grid.face(_main.pit.level_row(level)), _main.pit.level_row(level)
		)
		_main.mountain.loosen(_grid.centre(at), 300.0, 60, _main._on_loose, true)
	await wait_seconds(12.0)
	get_tree().process_frame.disconnect(watch)
	assert_gt(looked[0], 1000, "things lay around")
	assert_eq(over.slice(0, 5), [] as Array[String], "nothing lies over the mountain")
	for gremlin: Gremlin in _main.everyone():
		assert_gt(gremlin.get_index(), _main.debris.get_index(), "drawn in front of the heap")
	assert_gt(_main.debris.get_index(), _main.conveyors.get_index(), "which hides no one")


func test_the_mountain_pushes_the_heap_along_when_it_slides_over_it() -> void:
	await _start_fresh()
	var foot: float = _main.pit.face_x(_grid, 0)
	var things: Array[MeshInstance2D] = _things(30)
	for i: int in things.size():
		things[i].position = Vector2(foot - 30.0 - i, Main.RULES.ground_y + 5.0)
		_main.debris.lay(things[i])
	await wait_process_frames(2)
	# As if the mountain had come down three columns further left.
	_main.debris.pit = Pit.new(Main.PIT, _moved_rules(-120.0), _main.upgrades)
	await wait_process_frames(2)
	assert_eq(_main.debris.lying_count(), 30, "nothing is lost")
	var last: float = -INF
	var in_spots: int = 0
	for node: MeshInstance2D in things:
		last = maxf(last, node.position.x)
	assert_lt(last, foot - 120.0, "in front of the new face")
	for spot: int in _main.debris._spots:
		var here: Array = _main.debris._spots[spot]
		in_spots += here.size()
		for i: int in here.size():
			assert_eq(_main.debris._spot_of(here[i]), spot, "where it is found again")
			assert_eq(_main.debris.is_shown(here[i]), i < Debris.SHOWN_PER_SPOT, "heap of %d" % i)
			if i > 0:
				assert_true(Debris._is_older(here[i - 1], here[i]), "oldest first")
	assert_eq(in_spots, 30)


## #199: a big message never writes over the lines at the top.
func test_a_big_message_covers_no_line_at_the_top() -> void:
	await _start_fresh()
	var guide: Guide = _main.guide
	await wait_seconds(1.0)
	assert_true(guide.next_line.visible, "there is a Next line")
	_main._on_clock_down(Vector2.ZERO)
	await wait_process_frames(2)
	_assert_clear([guide.flow_bar, guide.next_line])
	_main.hud.find_toast.show_find(&"duck", "Rubber duck", "Gives something.")
	await wait_seconds(1.0)
	_assert_clear([guide.flow_bar, guide.next_line, _main.hud.find_toast])


func _assert_clear(lines: Array) -> void:
	assert_true(_main.note_label.visible, "the message shows")
	var note: Rect2 = _main.note_label.get_global_rect()
	for line: Control in lines:
		assert_false(note.intersects(line.get_global_rect()), "over %s" % line.get_class())
	assert_almost_eq(note.get_center().x, Main.SCREEN.x / 2.0, 1.0, "in the middle")


func test_walkway_belt_and_road_have_different_colours() -> void:
	var metal: Dictionary = _colours(PixelArt.image(PixelArt.GRATE))
	var belt: Dictionary = _colours(PixelArt.image(PixelArt.BELT))
	belt.merge(_colours(PixelArt.image(PixelArt.BELT_FRAME)))
	var road: Image = PixelArt.image(PixelArt.ROAD).get_region(
		Rect2i(0, 0, 480, PixelArt.ROAD_TALL)
	)
	for wood: String in ["b86f50", "733e39"]:
		assert_false(metal.has(wood), "no wood in the walkway")
	assert_true(belt.has("feae34"), "yellow cleats on the belt")
	assert_false(metal.has("feae34"))
	assert_false(_colours(road).has("8b9bb4"), "the dirt road has no metal in it")
	var grate: Image = PixelArt.image(PixelArt.GRATE)
	var holes: int = 0
	for y: int in grate.get_height():
		for x: int in grate.get_width():
			holes += int(grate.get_pixel(x, y).a < 0.5)
	assert_gte(holes, 8, "the ground shows through the grid")
	assert_lte(grate.get_height(), 5, "and it is thin")


func test_the_road_and_the_earth_follow_what_was_dug_away() -> void:
	await _start_fresh()
	var backdrop: Backdrop = _main.backdrop
	assert_almost_eq(_road_end(), _main.pit.face_x(_grid, 0), 4.0, "up to the mountain")
	assert_eq(backdrop.pit_span(), Vector2.ZERO, "nothing is dug")
	# The front of the mountain is dug away, down to the ground.
	DugMountain.dig(_grid, 20, 0)
	await wait_process_frames(2)
	assert_gt(_main.pit.face_x(_grid, 0), Main.RULES.face_x + 700.0)
	assert_almost_eq(_road_end(), _main.pit.face_x(_grid, 0), 4.0, "the road follows the face")
	# The shaft: from here on the walkway goes over the pit, and there is no ground.
	GearKit.give(_main.upgrades, {"tents": 3, "big_mallet": 1, "ladders": 1, "level_1": 1})
	await wait_process_frames(2)
	assert_almost_eq(_road_end(), _main.pit.shaft_left(), 4.0, "the road ends at the shaft")
	assert_almost_eq(backdrop.pit_span().x, _main.pit.shaft_left(), 0.01)
	assert_almost_eq(_main.shaft.walkway(0).y, _main.pit.face_x(_grid, 0), 0.01, "up to the face")
	assert_gt(backdrop.road.get_index(), _main.mountain.get_index(), "over what is dug flat")


func test_the_new_earth_goes_down_to_the_bottom_and_the_puddle_is_gone() -> void:
	var ground: Image = PixelArt.image(PixelArt.GROUND)
	assert_eq(ground.get_height(), PixelArt.GROUND_TALL * PixelArt.GROUND_STRIPS)
	for sunset: String in ["f6757a", "b55088", "feae34", "ffffff"]:
		assert_false(_colours(ground).has(sunset), "no puddle with the sunset in it")
	var deepest: int = ceili(
		Main.RULES.pit_rows * Main.RULES.cell / (PixelArt.GROUND_TALL * PixelArt.ART)
	)
	var before: int = 0
	for below: int in deepest + 1:
		var strip: int = Backdrop.earth_strip(below)
		assert_between(strip, before, PixelArt.GROUND_STRIPS - 1, "darker, never lighter")
		assert_between(Backdrop.earth_strip(below, true), strip, PixelArt.GROUND_STRIPS - 1)
		before = strip
	assert_eq(Backdrop.earth_strip(0), 0, "the surface")
	assert_eq(before, PixelArt.GROUND_STRIPS - 1, "the darkest at the bottom")
	# Earth and stones in every strip, not plain dark.
	for strip: int in PixelArt.GROUND_STRIPS:
		var region: Rect2i = Rect2i(0, strip * PixelArt.GROUND_TALL, 480, PixelArt.GROUND_TALL)
		var colours: Dictionary = _colours(ground.get_region(region))
		var earth: int = colours.get("3e2731", 0) + colours.get("733e39", 0)
		assert_gt(earth, 480 * PixelArt.GROUND_TALL / 2, "earth in strip %d" % strip)
		assert_gt(colours.get("3a4466", 0), 50, "stones in strip %d" % strip)


func test_the_dark_behind_the_things_reaches_to_the_mountains_edge() -> void:
	await _start_fresh()
	# Behind every thing of the mountain there is dark, so that its outline is whole.
	var lined: Array[Rect2] = ShadowWall.outline(_grid, 0, 40, 0)
	assert_gt(lined.size(), 40, "a line over every column and down every step")
	for line: Rect2 in lined:
		var inside: Vector2i = _grid.cell_at(line.get_center())
		var beside: bool = false
		for way: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			beside = beside or _grid.is_solid(inside + way)
		assert_true(beside, "at the edge: %s" % line)
		assert_false(_grid.is_solid(inside), "just outside it: %s" % line)


## A new game.
func _start_fresh() -> void:
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	add_child_autofree(_main)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


## The game near its end, dug back to `COLUMN`, with a belt at every depth.
func _start_late() -> void:
	var path: String = "user://test_62_easy_to_read.dat"
	var fresh: Main = MAIN.instantiate()
	add_child(fresh)
	assert_true(SaveFile.write(path, DugMountain.late_game(fresh, COLUMN, 24)))
	fresh.free()
	_main = MAIN.instantiate()
	_main.save_path = path
	add_child_autofree(_main)
	_main.save_path = ""
	SaveFile.erase(path)
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


func _point_at(point: Vector2) -> void:
	_main._mouse = _main.to_screen(point)
	_main._mouse_known = true


func _road_end() -> float:
	var road: Sprite2D = _main.backdrop.road
	return road.position.x + road.region_rect.size.x * PixelArt.ART


## The mountain's rules with the whole mountain `by` further right.
func _moved_rules(by: float) -> MountainRules:
	var rules: MountainRules = Main.RULES.duplicate()
	rules.face_x += by
	return rules


func _things(count: int) -> Array[MeshInstance2D]:
	var things: Array[MeshInstance2D] = []
	for i: int in count:
		var node: MeshInstance2D = _main.mountain.drawing_of(i * 37 + 5)
		node.set_meta(Debris.KIND, ThingLook.kind_of(_grid, i * 37 + 5).id)
		things.append(node)
	return things


## How many pixels of each colour a picture has.
func _colours(picture: Image) -> Dictionary:
	var counts: Dictionary = {}
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var colour: Color = picture.get_pixel(x, y)
			if colour.a > 0.5:
				counts[colour.to_html(false)] = counts.get(colour.to_html(false), 0) + 1
	return counts
