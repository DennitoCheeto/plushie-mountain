extends GutTest
## Spec 05, step 6 (#75): the base is built from junk. Every building of spec 05 §6 stands as its
## junk version in its spot; the builders put each one up in scaffolding, a quarter, half, three
## quarters, done; standing, every building moves (smoke, fire, sparks, the crusher, the Ferris
## wheel, the string lights, "Z z"); the finds stand on pedestals at the trophy museum. No glow
## light is left at the base: the light is drawn into the pictures.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying.
const SHORT_ROAD_HOME: float = 90.0
## Every building of the tree, the junk picture it stands as, and how many levels it can have.
const KINDS: Dictionary[StringName, Array] = {
	&"tents": [&"den_small", 3],
	&"bunk_huts": [&"bunks", 5],
	&"workshop": [&"garage", 1],
	&"sorting_table": [&"sorting", 1],
	&"factory": [&"factory", 1],
	&"furnace": [&"boiler", 1],
	&"gremlin_fair": [&"fair", 1],
	&"flats": [&"fridge_tower", 5],
}
## The fridge tower's levels above the first are fridges stacked on it (spec 06 §10, test_35).
const UPPER: Dictionary[StringName, StringName] = {&"flats": &"fridge_floor"}

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(75)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_tree = _main.upgrades.tree
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


## Everything bought and standing.
func _build_everything() -> void:
	var levels: Dictionary = {}
	for id: StringName in KINDS:
		levels[id] = KINDS[id][1]
	_tree.load_save(levels)
	_main._show_base()


func test_every_building_stands_as_its_junk_version_in_its_spot_and_none_overlap() -> void:
	_build_everything()
	var by_kind: Dictionary[StringName, Array] = {}
	for site: BuildSite in _main.camp.sites():
		by_kind.get_or_add(site.kind, []).append(site)
	for id: StringName in KINDS:
		var kind: StringName = KINDS[id][0]
		var levels: int = by_kind.get(kind, []).size() + by_kind.get(UPPER.get(id, &""), []).size()
		assert_eq(levels, KINDS[id][1], "%s stands as %s" % [id, kind])
		var first: BuildSite = by_kind[kind][0]
		assert_true(first.is_done(), id)
		assert_almost_eq(first.position.x, float(Camp.SPOTS[id][1]), 0.1, "%s in its spot" % id)
		for site: BuildSite in by_kind[kind]:
			assert_eq(site.scale, Vector2.ONE, "never stretched")
	# The den, the fire, the press at its biggest, the woodpile and every building, side by side.
	_main.camp.press_level = PixelArt.PRESS_WIDTHS.size() - 1
	var spans: Array[Vector2] = [
		_span(Camp.TENT_X, BuildSite.box_of(&"den")),
		Vector2(Camp.FIRE_X - 24.0, Camp.FIRE_X + 24.0),
		Vector2(_main.camp.chute().x - 8.0, Camp.PRESS_X + _main.camp.press_width() / 2.0),
		Vector2(Camp.WOODPILE_X - 52.0, Camp.WOODPILE_X + 76.0),
	]
	# Along the ground: stacked levels stand on the one below (test_35).
	for site: BuildSite in _main.camp.sites():
		if site.position.y == 0.0:
			spans.append(_span(site.position.x, site.box()))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for i: int in range(1, spans.size()):
		assert_lt(spans[i - 1].y, spans[i].x, "%s and %s overlap" % [spans[i - 1], spans[i]])
	assert_gt(spans[0].x, Camp.WEST_X, "the base ends at its left end")


func _span(x: float, box: Rect2) -> Vector2:
	return Vector2(x + box.position.x, x + box.end.x)


func test_the_builders_put_a_building_up_in_quarters_then_it_moves() -> void:
	assert_true(_buy_workshop(), "the workshop is bought")
	var site: BuildSite = _main.camp.sites_being_built().back()
	assert_eq(site.kind, &"garage")
	var columns: int = PixelArt.building_columns(&"garage")
	var seconds: float = _tree.node(&"workshop").build_seconds
	var shown: Array[int] = []
	for step: int in PixelArt.BUILD_STEPS:
		await wait_process_frames(2)
		shown.append(site.picture())
		_tree.tick(seconds / PixelArt.BUILD_STEPS)
	await wait_process_frames(2)
	assert_eq(
		shown,
		[columns, columns + 1, columns + 2, columns + 3] as Array[int],
		"bare scaffolding, a quarter, half, three quarters"
	)
	assert_true(site.is_done())
	assert_lt(site.picture(), PixelArt.BUILDINGS[&"garage"][2], "it stands, sparks flying")


## The workshop needs a way out along every branch first (as in test_13_builders).
func _buy_workshop() -> bool:
	var levels: Dictionary = {}
	for id: StringName in [
		&"big_mallet",
		&"harder_hits",
		&"quick_feet",
		&"baskets",
		&"helmets",
		&"bounce_back",
		&"strong_fist",
		&"shockwave",
		&"tents",
		&"press",
	]:
		levels[id] = 1
	_tree.load_save(levels)
	return _main.buy_node(&"workshop")


func test_every_standing_building_plays_its_whole_animation() -> void:
	_build_everything()
	var seen: Dictionary[BuildSite, Dictionary] = {}
	for site: BuildSite in _main.camp.sites():
		seen[site] = {}
	var is_den: Callable = func(each: Node) -> bool:
		return each is BuildSite and each.kind == &"den"
	var den: BuildSite = _main.camp.get_children().filter(is_den)[0]
	seen[den] = {}
	var time: Array[float] = [0.0]
	while time[0] < 2.2:
		await wait_process_frames(1)
		time[0] += get_process_delta_time()
		for site: BuildSite in seen:
			seen[site][site.picture()] = true
	for site: BuildSite in seen:
		var frames: int = PixelArt.BUILDINGS[site.look][2]
		assert_eq(seen[site].size(), frames, "%s plays every picture" % site.look)
		for picture: int in seen[site]:
			assert_lt(picture, frames, "%s shows only its standing pictures" % site.look)


func test_the_crusher_squashes_only_when_a_load_arrives() -> void:
	# No hauler brings a load meanwhile: only the test presses.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.camp.press_level = 1
	var idle: Dictionary[int, bool] = await _press_pictures(0.5)
	assert_eq(idle.keys(), [PixelArt.PRESS_FRAMES], "the car crusher waits, ram up")
	_main.camp.press(3)
	var pressing: Dictionary[int, bool] = await _press_pictures(Camp.PRESS_SECONDS)
	for frame: int in range(1, PixelArt.PRESS_FRAMES):
		assert_true(pressing.has(PixelArt.PRESS_FRAMES + frame), "squash step %d" % frame)
	# The test and the camp count time a frame apart: wait for the camp's own end of the pressing.
	var done: Callable = func() -> bool: return not _main.camp.is_pressing()
	assert_true(await wait_until(done, 0.5), "it never stopped")
	var after: Dictionary[int, bool] = await _press_pictures(0.3)
	assert_eq(after.keys(), [PixelArt.PRESS_FRAMES], "and stops again")
	_main.camp.press_level = 0
	_main.camp.press(1)
	var crank: Dictionary[int, bool] = await _press_pictures(Camp.PRESS_SECONDS)
	assert_gte(crank.size(), 3, "the small press's crank turns")


func _press_pictures(seconds: float) -> Dictionary[int, bool]:
	var seen: Dictionary[int, bool] = {}
	var time: float = 0.0
	while time < seconds:
		await wait_process_frames(1)
		time += get_process_delta_time()
		if _main.camp.is_pressing() or time > 0.05:
			seen[_main.camp.press_picture()] = true
	return seen


func test_the_fire_flickers_and_the_string_lights_blink_between_their_poles() -> void:
	_main.camp.road = 6000.0
	_main.camp.lanterns = 1
	var poles: Array[Sprite2D] = _main.camp.light_poles()
	assert_eq(poles.size(), _main.camp.lantern_count())
	assert_gt(poles.size(), 1)
	var fire: Dictionary[int, bool] = {}
	var blinks: Dictionary[int, bool] = {}
	var time: float = 0.0
	while time < 1.5:
		await wait_process_frames(1)
		time += get_process_delta_time()
		fire[_main.camp.fire_picture()] = true
		blinks[poles[0].frame] = true
	assert_eq(fire.size(), PixelArt.FIRE_FRAMES, "the fire flickers")
	assert_eq(blinks.size(), PixelArt.LIGHT_FRAMES, "the bulbs blink")
	assert_eq(poles[0].frame / PixelArt.LIGHT_FRAMES, 0, "a long string to the next pole")
	assert_eq(poles[-1].frame / PixelArt.LIGHT_FRAMES, 2, "the last pole stands alone")
	assert_almost_eq(
		poles[1].position.x - poles[0].position.x, PixelArt.LIGHT_SPANS[0] * PixelArt.ART, 0.1
	)
	_main.camp.lanterns = 2
	await wait_process_frames(2)
	poles = _main.camp.light_poles()
	assert_eq(poles[0].frame / PixelArt.LIGHT_FRAMES, 1, "closer together: shorter strings")
	assert_almost_eq(
		poles[1].position.x - poles[0].position.x, PixelArt.LIGHT_SPANS[1] * PixelArt.ART, 0.1
	)


func test_the_museum_opens_with_the_first_find_and_shows_it_on_a_pedestal() -> void:
	var shrine: Shrine = _main.shrine
	assert_false(shrine.has_museum(), "no museum before the first find")
	_main.upgrades.statues.add(&"duck")
	shrine.raise(&"duck", 1)
	assert_true(shrine.has_museum())
	var spot: Vector2 = shrine.world_spot(&"duck")
	assert_gt(spot.x, shrine.position.x + 80.0, "its pedestal stands in front of the museum")
	assert_lt(spot.y, shrine.position.y - PixelArt.PEDESTAL_TOPS[0] * PixelArt.ART, "on top")
	var twinkles: Dictionary[int, bool] = {}
	var time: float = 0.0
	while time < 1.2:
		await wait_process_frames(1)
		time += get_process_delta_time()
		twinkles[shrine.museum_picture()] = true
	assert_eq(twinkles.size(), PixelArt.MUSEUM_FRAMES, "the diamond on its roof twinkles")
	_main.upgrades.statues.add(&"duck")
	shrine.raise(&"duck", 2)
	assert_eq(shrine.level_of(&"duck"), 2, "a pair on a bigger pedestal")


func test_no_glow_is_left_at_the_base_every_picture_is_pixel_art() -> void:
	_build_everything()
	_main.camp.road = 6000.0
	_main.camp.lanterns = 1
	var sheets: Array[String] = []
	sheets.append_array(PixelArt.SHEETS)
	for kind: StringName in PixelArt.BUILDINGS:
		sheets.append(PixelArt.BUILDINGS[kind][0])
	var count: int = 0
	for node: Node in _main.camp.find_children("*", "Sprite2D", true, false):
		var sprite: Sprite2D = node as Sprite2D
		assert_has(sheets, sprite.texture.resource_path, "a pixel-art sheet, not a glow")
		assert_eq(sprite.scale, Vector2.ONE * PixelArt.ART, "whole art pixels")
		count += 1
	assert_gt(count, 20)
	assert_eq(_main.shrine.get_child_count(), 0, "the museum has no glow lights")
