extends GutTest
## Spec 05, step 3 (#72): the raccoon crew. Every smasher tool has its own swing; every animation of
## spec 05 §7 plays when the raccoon does that thing (bonk, cheer, drop-off, cart, a builder's
## little lives, the daredevil's flight); far away each raccoon is a dot in its kind's colour.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about the crew at work.
const SHORT_ROAD_HOME: float = 90.0
## The tree's tool nodes for each tool level (0: the little mallet).
const TOOLS: Array[Dictionary] = [
	{},
	{"big_mallet": 1},
	{"big_mallet": 1, "pickaxe": 1},
	{"big_mallet": 1, "pickaxe": 1, "drill": 1},
]

var _main: Main


func before_each() -> void:
	seed(72)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	await wait_physics_frames(2)


func test_the_smasher_swings_each_tool_in_its_own_pictures() -> void:
	var smasher: Smasher = _main.smasher
	for level: int in TOOLS.size():
		_main.upgrades.tree.load_save(TOOLS[level])
		var kind: int = PixelArt.Kind.SMASHER + level
		var seen: Dictionary[int, bool] = {}
		var swung: Callable = func() -> bool:
			var shown: Vector3i = _shown(smasher)
			if shown.x == kind and shown.y == PixelArt.Anim.WORK:
				seen[shown.z] = true
			return seen.size() == PixelArt.FRAMES[PixelArt.Anim.WORK]
		assert_true(
			await wait_until(swung, 10.0),
			"tool %d: wind up, hit with sparks (two), rest; saw %s" % [level, seen.keys()]
		)


func test_a_bonked_raccoon_flies_lands_sees_stars_and_gets_up() -> void:
	var hauler: Hauler = _main.hauler
	var order: Array[int] = []
	var square: Array[bool] = [true]
	var watch: Callable = func() -> void:
		var shown: Vector3i = _shown(hauler)
		if shown.y == PixelArt.Anim.BONK and (order.is_empty() or order.back() != shown.z):
			order.append(shown.z)
		var turn: float = hauler._rig.rotation
		square[0] = (
			square[0]
			and is_equal_approx(snappedf(turn, PI / 2.0), turn)
			and hauler._rig.scale == Vector2.ONE
		)
	get_tree().process_frame.connect(watch)
	hauler.bonk(1.0, 0.5)
	var up: Callable = func() -> bool: return not hauler.is_bonked() and hauler._up_left <= 0.0
	assert_true(await wait_until(up, 8.0), "it got up again")
	get_tree().process_frame.disconnect(watch)
	assert_eq(order.front(), PixelArt.BONK_FLYING, "it flies off")
	assert_has(order, PixelArt.BONK_LANDED, "lands squashed")
	assert_has(order, PixelArt.BONK_STARS, "sees stars")
	assert_has(order, PixelArt.BONK_STARS + 1, "that circle")
	assert_gt(order.find(PixelArt.BONK_STARS), order.find(PixelArt.BONK_LANDED))
	assert_eq(order.back(), PixelArt.BONK_GETTING_UP, "and gets up")
	assert_true(square[0], "it tumbles by quarter turns and is never stretched")


func test_the_crew_cheers_with_paws_up() -> void:
	var seen: Dictionary[int, bool] = {}
	_main.smasher.cheer(2.0)
	var cheered: Callable = func() -> bool:
		var shown: Vector3i = _shown(_main.smasher)
		if shown.y == PixelArt.Anim.CHEER:
			seen[shown.z] = true
		return seen.size() == 2
	assert_true(await wait_until(cheered, 2.0), "paws up, then higher while jumping")


func test_the_hauler_pushes_its_wheelbarrow_in_front_and_tips_its_load_in() -> void:
	var hauler: Hauler = _main.hauler
	var seen: Dictionary[int, bool] = {}
	var in_front: Array[int] = [0, 0]
	var watch: Callable = func() -> void:
		var shown: Vector3i = _shown(hauler)
		seen[shown.y * 10 + shown.z] = true
		if shown.y == PixelArt.Anim.PUSH and hauler._cart.visible:
			var middle: float = hauler._cart.offset.x + PixelArt.CART_CELL.x / 2.0
			var ahead: float = middle * (-1.0 if hauler._sprite.flip_h else 1.0)
			in_front[int(ahead > 0.0)] += 1
	get_tree().process_frame.connect(watch)
	var dropped: Callable = func() -> bool:
		return seen.has(PixelArt.Anim.DROP * 10) and seen.has(PixelArt.Anim.DROP * 10 + 1)
	assert_true(await wait_until(dropped, 60.0), "it tipped its load in")
	assert_gt(in_front[1], 10, "it pushed the wheelbarrow in front of it")
	assert_eq(in_front[0], 0, "never behind it")
	assert_eq(hauler.cart_shown(), 0, "a wheelbarrow")
	# Carts bought before spec 04 (an old save) are still pushed.
	seen.clear()
	_main.upgrades.load_save({"CART": 1})
	var pushed: Callable = func() -> bool:
		var steps: int = 0
		for step: int in PixelArt.FRAMES[PixelArt.Anim.PUSH]:
			steps += int(seen.has(PixelArt.Anim.PUSH * 10 + step))
		return steps == PixelArt.FRAMES[PixelArt.Anim.PUSH]
	assert_true(await wait_until(pushed, 30.0), "it pushed its cart, every step")
	get_tree().process_frame.disconnect(watch)


func test_builders_run_with_a_plank_and_hammer_with_sparks() -> void:
	var builder: Builder = _main.builders[0]
	var seen: Dictionary[int, bool] = {}
	var watch: Callable = func() -> void:
		var shown: Vector3i = _shown(builder)
		seen[shown.y * 10 + shown.z] = true
	get_tree().process_frame.connect(watch)
	_main.stock.diamonds = RICH
	assert_true(_main.buy_node(&"tents"))
	var built: Callable = func() -> bool:
		return (
			seen.has(PixelArt.Anim.CARRY * 10)
			and seen.has(PixelArt.Anim.WORK * 10 + PixelArt.WORK_WIND_UP)
			and seen.has(PixelArt.Anim.WORK * 10 + PixelArt.WORK_HIT)
			and seen.has(PixelArt.Anim.WORK * 10 + PixelArt.WORK_HIT + 1)
			and seen.has(PixelArt.Anim.WORK * 10 + PixelArt.WORK_REST)
		)
	assert_true(
		await wait_until(built, 10.0), "ran over with a plank and hammered: %s" % [seen.keys()]
	)
	get_tree().process_frame.disconnect(watch)


func test_idle_builders_sit_wave_bow_and_dance_in_pictures() -> void:
	var builder: Builder = _main.builders[0]
	var lives: Dictionary[Builder.Life, Array] = {
		Builder.Life.SIT: [PixelArt.Anim.SIT],
		Builder.Life.WAVE: [PixelArt.Anim.WAVE],
		Builder.Life.WORSHIP: [PixelArt.Anim.BOW, PixelArt.Anim.DANCE],
	}
	for life: Builder.Life in lives:
		builder._begin(life)
		builder._goal_x = builder.position.x
		builder._life_left = 30.0
		var seen: Dictionary[int, bool] = {}
		var lived: Callable = func() -> bool:
			var shown: Vector3i = _shown(builder)
			seen[shown.y * 10 + shown.z] = true
			for anim: int in lives[life]:
				if not (seen.has(anim * 10) and seen.has(anim * 10 + 1)):
					return false
			return true
		assert_true(await wait_until(lived, 6.0), "life %d: saw %s" % [life, seen.keys()])


func test_the_daredevil_sits_flies_with_arms_out_sees_stars_and_runs_back() -> void:
	_main.stock.diamonds = RICH
	_main.upgrades.tree.load_save({"workshop": 1, "factory": 1})
	_main._show_base()
	assert_true(_main.buy(Upgrades.Item.CATAPULT))
	var catapult: Catapult = _main.catapults[0]
	catapult.position.x = catapult.stand_x()
	var daredevil: Daredevil = _main.daredevils[0]
	var seen: Dictionary[int, bool] = {}
	var wanted: Array[int] = [
		PixelArt.Anim.SIT * 10,
		PixelArt.Anim.FLY * 10,
		PixelArt.Anim.FLY * 10 + 1,
		PixelArt.Anim.BONK * 10 + PixelArt.BONK_FLYING,
		PixelArt.Anim.BONK * 10 + PixelArt.BONK_STARS,
		PixelArt.Anim.WALK * 10,
	]
	var flown: Callable = func() -> bool:
		var shown: Vector3i = _shown(daredevil)
		seen[shown.y * 10 + shown.z] = true
		return wanted.all(func(each: int) -> bool: return seen.has(each))
	assert_true(await wait_until(flown, 25.0), "saw %s" % [seen.keys()])


func test_far_away_every_raccoon_is_one_dot_in_its_kinds_colour() -> void:
	var zoom: float = _main.pixels.zoom_of(1) * 0.5
	_main.zoom_to(zoom)
	await wait_process_frames(2)
	var raccoons: Array[Gremlin] = _main.everyone()
	raccoons.append_array(_main.builders)
	var colours: Dictionary[Color, bool] = {}
	for each: Gremlin in raccoons:
		assert_true(each.shows_as_dot())
		var kind: int = each._pixel_kind()
		assert_eq(each.dot_colour(), Color(PixelArt.KIND_COLOURS[kind]), "kind %d" % kind)
		assert_null(each._dot.material, "a plain square, no glow")
		assert_almost_eq(
			each._dot.scale.x * zoom, Gremlin.DOT_PIXELS, 0.01, "a few screen pixels wide"
		)
		colours[each.dot_colour()] = true
	assert_eq(colours.size(), 3, "hauler, smasher and builder each have their own colour")


## What `gremlin` shows right now: x its `PixelArt.Kind`, y its `PixelArt.Anim`, z the frame.
func _shown(gremlin: Gremlin) -> Vector3i:
	var per_kind: int = PixelArt.RACCOON_COLUMNS * PixelArt.Anim.size()
	var frame: int = gremlin.frame()
	var rest: int = frame % per_kind
	return Vector3i(
		frame / per_kind, rest / PixelArt.RACCOON_COLUMNS, rest % PixelArt.RACCOON_COLUMNS
	)
