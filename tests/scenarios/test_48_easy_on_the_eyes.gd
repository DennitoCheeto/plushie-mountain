extends GutTest
## Spec 08 §7 (#141): easier on the eyes. A hinted hiring card never flashes: it has a still arrow,
## and only while the next one can be paid for. There is one sun at every zoom stop, and nothing in
## the sky's heaps shows twice. The road changes with each road upgrade. What waits at a belt lies
## behind it as a heap that keeps growing, with a sign of how many wait.

const RICH: int = 10_000_000
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree
var _guide: Guide


func before_each() -> void:
	seed(141)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.process_mode = Node.PROCESS_MODE_DISABLED
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_tree = _main.upgrades.tree
	_guide = _main.guide
	_guide.rules = Guide.RULES.duplicate()
	_guide.rules.hint_seconds = 0.5
	_guide.hints.rules = _guide.rules
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_hinted_card_has_a_still_arrow_only_while_it_can_be_paid_for() -> void:
	_piling_up()
	_main.stock.diamonds = RICH
	_main.menus.open(Menus.Page.CREW)
	var card: Card = _main.menus.crew_cards[&"hauler"]
	var shown: Callable = func() -> bool: return card.arrow.is_visible_in_tree()
	assert_true(await wait_until(shown, 5.0), "the hint's arrow on the hauler's card")
	assert_false(_main.menus.crew_cards[&"smasher"].arrow.visible, "not on the others")
	var at: Vector2 = card.arrow.global_position
	assert_lt(at.y, card.buy_button.global_position.y, "right above the buy button")
	for frame: int in 40:
		await wait_process_frames(1)
		assert_eq(card.modulate, Color.WHITE, "the card never flashes")
		assert_eq(card.arrow.global_position, at, "and the arrow stands still")
	_main.stock.diamonds = 0
	var gone: Callable = func() -> bool: return not card.arrow.visible
	assert_true(await wait_until(gone, 2.0), "no arrow when it can't be paid for")


func test_nobody_is_told_to_hire_what_they_cannot_pay_for() -> void:
	_piling_up()
	_main.stock.diamonds = 0
	await wait_seconds(2.0)
	assert_has(_guide.problems(), Hints.Problem.HAULING)
	assert_false(_guide.hint_box.visible, "no hint to hire haulers without the diamonds")
	assert_string_contains(_guide.flow_bar.hint_label.text, "Crew > Hauler")
	_main.stock.diamonds = RICH
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 5.0), "the hint comes with the diamonds")


func test_there_is_one_sun_at_every_zoom_stop_and_the_heaps_never_repeat() -> void:
	var backdrop: Backdrop = _main.backdrop
	assert_lt(PixelArt.texture(PixelArt.SUN).get_size().x, 100.0, "the sun is its own picture")
	for sheet: String in [PixelArt.SKY, PixelArt.STARS, PixelArt.HEAPS]:
		assert_eq(_sun_pixels(sheet), 0, "no second sun in %s" % sheet)
	for stop: float in _main.pixels.stops():
		_main.zoom_to(stop, Vector2(900, 500))
		for x: float in [-3000.0, 0.0, 20000.0]:
			_main.look_at_point(Vector2(x, Main.RULES.ground_y - 200.0))
			await wait_process_frames(2)
			var sun: Rect2 = backdrop.sun_rect()
			assert_between(sun.get_center().x, 300.0, 460.0, "the sun stays left on the screen")
			assert_lt(sun.end.y, backdrop.horizon().y, "over the horizon")
			var off: float = fposmod(sun.position.x / backdrop.sky_pixel, PixelArt.SKY_DITHER)
			assert_almost_eq(off, 0.0, 0.001, "its halo fits the bands behind it")
			assert_gte(backdrop.heaps_screens(), 1.0, "no heap or crane shows twice")


func test_the_sky_pictures_have_no_seam_where_they_repeat() -> void:
	# The outline of the heaps goes on over the edge like anywhere else.
	var heaps: Image = PixelArt.image(PixelArt.HEAPS)
	var last: int = heaps.get_width() - 1
	assert_lte(absi(_top_of(heaps, 0) - _top_of(heaps, last)), 8)
	# The bands are the same every `SKY_DITHER` pixels, also around the edge.
	var sky: Image = PixelArt.image(PixelArt.SKY)
	assert_eq(sky.get_width() % PixelArt.SKY_DITHER, 0)
	for y: int in sky.get_height():
		for x: int in sky.get_width():
			var next: int = (x + PixelArt.SKY_DITHER) % sky.get_width()
			if sky.get_pixel(x, y) != sky.get_pixel(next, y):
				fail_test("a seam at %d, %d" % [x, y])
				return
	pass_test("no seam")


func test_the_road_changes_with_each_road_upgrade() -> void:
	assert_eq(_main.backdrop.road_level(), 0, "dirt at the start")
	var looks: Dictionary[String, bool] = {}
	var road: Image = PixelArt.image(PixelArt.ROAD)
	assert_eq(road.get_height(), PixelArt.ROAD_TALL * PixelArt.ROAD_LEVELS)
	for level: int in PixelArt.ROAD_LEVELS:
		var strip: Rect2i = Rect2i(
			0, level * PixelArt.ROAD_TALL, road.get_width(), PixelArt.ROAD_TALL
		)
		looks[Marshalls.raw_to_base64(road.get_region(strip).get_data())] = true
	assert_eq(looks.size(), PixelArt.ROAD_LEVELS, "every level looks different")
	assert_eq(_tree.node(&"paved_road").prices.size(), PixelArt.ROAD_LEVELS - 1)
	_main.stock.diamonds = RICH
	GearKit.give(_main.upgrades, {"tents": 3, "workshop": 1, "factory": 1, "pile_pickers": 1})
	for level: int in range(1, PixelArt.ROAD_LEVELS):
		assert_true(_main.buy_node(&"paved_road"), "level %d" % level)
		var there: Callable = func() -> bool: return _main.backdrop.road_level() == level
		assert_true(await wait_until(there, 5.0), "the road shows level %d" % level)


func test_what_waits_at_a_belt_is_a_heap_behind_it_that_keeps_growing() -> void:
	var belt: Belt = await _home_belt()
	var conveyors: Conveyors = _main.conveyors
	_main.look_at_point(Vector2(belt.right, Main.RULES.ground_y - 100.0))
	var before: int = 0
	for count: int in [30, 200, 2000]:
		_wait_at_belt(count)
		await wait_process_frames(2)
		var heap: int = conveyors._heap_batches.values().reduce(
			func(sum: int, batch: ThingBatch) -> int: return sum + batch.count(), 0
		)
		assert_gt(heap, before, "a bigger heap with %d waiting" % count)
		before = heap
		for batch: ThingBatch in conveyors._heap_batches.values():
			assert_true(batch.show_behind_parent, "behind the belt")
		var waiting: int = _main.belts.home_pile.size()
		assert_eq(conveyors.waiting_sign(belt), "%s waiting" % Short.number(waiting))
		var board: Rect2 = conveyors.waiting_rect(belt)
		assert_lt(board.end.x, conveyors.sign_rect(belt).position.x, "beside the belt's sign")
		assert_lt(board.end.y, conveyors.band_y(belt), "over the belt")


func test_the_heap_lies_still_while_the_belt_takes_from_it() -> void:
	await _home_belt()
	_main.look_at_point(Vector2(_main.belts.home_x(), Main.RULES.ground_y - 100.0))
	_wait_at_belt(600)
	await wait_process_frames(2)
	var shapes: Array = _main.conveyors._heap_shapes[-1].duplicate()
	var waiting: int = _main.belts.home_pile.size()
	var taken: Callable = func() -> bool: return _main.belts.home_pile.size() < waiting - 3
	assert_true(await wait_until(taken, 5.0), "the belt takes things")
	var now: Array = _main.conveyors._heap_shapes[-1]
	assert_gt(now.size(), shapes.size() - 4)
	assert_eq(now, shapes.slice(0, now.size()), "what stays keeps its place")


## A face's pile counts as full from the first thing on.
func _piling_up() -> void:
	_guide.rules.pile_full_share = 0.0
	var node: MeshInstance2D = _thing()
	node.position = Vector2(_main.crew.home_x + 900.0, Main.RULES.ground_y + 10.0)
	_main.debris.lay(node)


## A belt runs from the shaft to the press.
func _home_belt() -> Belt:
	GearKit.give(_main.upgrades, {"tents": 3, "workshop": 1, "ladders": 1, "lift": 1, "belt": 1})
	var rules: PitRules = _main.pit.rules.duplicate()
	rules.belt_lay_speed = 100000.0
	_main.pit.rules = rules
	var runs: Callable = func() -> bool: return _main.belts.home_running()
	assert_true(await wait_until(runs, 5.0), "the belt never ran")
	return _main.belts.all[0]


## `count` more things wait at the home belt.
func _wait_at_belt(count: int) -> void:
	var things: Array = []
	for i: int in count:
		things.append(_thing(i * 37 + 5))
	_main.belts.drop_home(things)


func _thing(id: int = 5) -> MeshInstance2D:
	var node: MeshInstance2D = _main.mountain.drawing_of(id)
	node.set_meta(Debris.KIND, ThingLook.kind_of(_main.mountain.grid, id).id)
	return node


## How many pixels of a picture have the sun's yellow.
func _sun_pixels(sheet: String) -> int:
	var picture: Image = PixelArt.image(sheet)
	var yellow: Color = Color("#fee761")
	var count: int = 0
	for y: int in picture.get_height():
		for x: int in range(0, picture.get_width(), 4):
			count += int(picture.get_pixel(x, y) == yellow)
	return count


func _top_of(picture: Image, x: int) -> int:
	for y: int in picture.get_height():
		if picture.get_pixel(x, y).a > 0.5:
			return y
	return picture.get_height()
