extends GutTest
## Spec 05, step 4 (#73): the big worker is a bear in purple overalls (heavy walk that shakes the
## ground, a two-handed overhead smash) and the junk golem has its pixel version (stomp with a dust
## ring, chimney smoke, blinking eyes). Bears and golems walk in the back lane, behind the raccoons,
## who are behind the vehicles.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
## Home right next to the mountain, as in the other tests about the crew at work.
const SHORT_ROAD_HOME: float = 90.0

var _main: Main


func before_each() -> void:
	seed(73)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	# The stomp as this test was written: balance makes it rarer and narrower (#215).
	_main.crew.stomp_seconds = 2.4
	_main.crew.stomp_columns = 10.0
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	await wait_physics_frames(2)


func test_the_bear_walks_heavily_and_smashes_with_both_paws_in_its_pictures() -> void:
	var bear: BigGremlin = _main._add_big(0.0)
	bear.position.x = bear.stand_x() - 160.0
	assert_eq(bear._sprite.texture, PixelArt.texture(PixelArt.BEAR), "a bear, not a raccoon")
	var walk: Dictionary[int, bool] = {}
	var work: Array[int] = []
	var square: Array[bool] = [true]
	var watch: Callable = func() -> void:
		var shown: Vector2i = _shown(bear)
		if shown.x == PixelArt.Anim.WALK:
			walk[shown.y] = true
		if shown.x == PixelArt.Anim.WORK and (work.is_empty() or work.back() != shown.y):
			work.append(shown.y)
		square[0] = square[0] and bear._rig.scale == Vector2.ONE and bear.scale == Vector2.ONE
	get_tree().process_frame.connect(watch)
	var shakes: Array[float] = []
	bear.stepped.connect(func(_at: Vector2) -> void: shakes.append(_main.shake.amount))
	var hits: Array[int] = [0]
	bear.hit.connect(func(_at: Vector2) -> void: hits[0] += 1)
	var rested: Callable = func() -> bool: return hits[0] > 0 and work.has(PixelArt.WORK_REST)
	assert_true(await wait_until(rested, 20.0), "it smashed and rested; saw %s" % [work])
	get_tree().process_frame.disconnect(watch)
	assert_eq(walk.size(), PixelArt.BIG_FRAMES[PixelArt.Anim.WALK], "every step of the heavy walk")
	assert_gt(shakes.size(), 2, "its feet came down")
	assert_true(shakes.all(func(shake: float) -> bool: return shake > 0.0), "the ground shook")
	var wound_up: int = work.find(PixelArt.WORK_WIND_UP)
	var slammed: int = work.find(PixelArt.WORK_HIT)
	assert_gte(wound_up, 0, "paws clasped over its head")
	assert_gt(slammed, wound_up, "then slammed down")
	assert_has(work, PixelArt.WORK_HIT + 1, "the slam's dust and sparks")
	assert_gt(work.find(PixelArt.WORK_REST), slammed, "then rests")
	assert_true(square[0], "a bear is never stretched")


func test_the_golem_stomps_with_a_leg_up_a_slam_and_a_dust_ring() -> void:
	var golem: Golem = _main._add_golem(0.0)
	# From the right, so that it walks left: it still looks at the player.
	golem.position.x = golem.stand_x() + 120.0
	assert_eq(golem._sprite.texture, PixelArt.texture(PixelArt.GOLEM))
	var walk: Dictionary[int, bool] = {}
	var mirrored: Array[bool] = [false]
	var before_stomp: Array[int] = [-1]
	var after: Array[int] = []
	var stomps: Array[int] = [0]
	var watch: Callable = func() -> void:
		var shown: Vector2i = _shown(golem)
		mirrored[0] = mirrored[0] or golem._sprite.flip_h
		if shown.x == PixelArt.Anim.WALK:
			walk[shown.y] = true
		if shown.x != PixelArt.Anim.WORK:
			return
		if stomps[0] == 0:
			before_stomp[0] = shown.y
		elif after.is_empty() or after.back() != shown.y:
			after.append(shown.y)
	get_tree().process_frame.connect(watch)
	golem.stomped.connect(func(_at: Vector2, _radius: float) -> void: stomps[0] += 1)
	var stood: Callable = func() -> bool: return after.has(PixelArt.WORK_WIND_UP)
	assert_true(await wait_until(stood, 15.0), "it stomped and lifted its leg again; %s" % [after])
	get_tree().process_frame.disconnect(watch)
	assert_eq(walk.size(), PixelArt.BIG_FRAMES[PixelArt.Anim.WALK], "every step of its walk")
	assert_false(mirrored[0], "never mirrored")
	assert_eq(before_stomp[0], PixelArt.WORK_WIND_UP, "one leg up before the stomp")
	assert_eq(
		after.slice(0, 4),
		[PixelArt.WORK_HIT, PixelArt.WORK_HIT + 1, PixelArt.WORK_REST, PixelArt.WORK_WIND_UP],
		"slam with a small dust ring, the ring spreads, it stands, the leg goes up again"
	)


func test_the_golem_smokes_and_blinks_whatever_it_does() -> void:
	var golem: Golem = _main._add_golem(0.0)
	var smoke: Dictionary[int, bool] = {}
	var shut: Array[bool] = [false]
	var opened: Array[bool] = [false]
	var watch: Callable = func() -> void:
		smoke[golem.smoke_frame()] = true
		shut[0] = shut[0] or golem.eyes_shut()
		opened[0] = opened[0] or (shut[0] and not golem.eyes_shut())
	get_tree().process_frame.connect(watch)
	var seen: Callable = func() -> bool:
		return smoke.size() == PixelArt.GOLEM_SMOKE_FRAMES and opened[0]
	assert_true(await wait_until(seen, 10.0), "smoke %s, blinked %s" % [smoke.keys(), opened])
	get_tree().process_frame.disconnect(watch)
	# The smoke and the eyelids sit on the picture, so they go up and down with it.
	assert_eq(golem._smoke.get_parent(), golem._rig)
	assert_eq(golem._shut_eyes.get_parent(), golem._rig)
	assert_gt(golem._shut_eyes.get_index(), golem._sprite.get_index(), "lids over the eyes")


func test_bears_and_golems_are_at_the_back_and_vehicles_in_front() -> void:
	var bear: BigGremlin = _main._add_big(400.0)
	var golem: Golem = _main._add_golem(400.0)
	var truck: Node2D = _main.fleet.add(Upgrades.Item.TRUCK, 400.0)
	# One more raccoon hired after them still goes between.
	var smasher: Smasher = _main._add_smasher(400.0)
	var raccoons: Array[Gremlin] = [_main.smasher, _main.hauler, smasher]
	raccoons.append_array(_main.builders)
	for raccoon: Gremlin in raccoons:
		for big: Gremlin in [bear, golem]:
			assert_lt(big.get_index(), raccoon.get_index(), "drawn behind the raccoons")
			assert_lt(big.floor_y, raccoon.floor_y, "a little further back")
		assert_lt(raccoon.get_index(), truck.get_index(), "raccoons behind the vehicles")
	assert_lt(truck.get_index(), _main.hands.get_index(), "and the hands over everything")


func test_the_bear_flies_lands_sees_stars_and_gets_up_and_both_cheer() -> void:
	var bear: BigGremlin = _main._add_big(400.0)
	var golem: Golem = _main._add_golem(400.0)
	var bonk: Array[int] = []
	var watch: Callable = func() -> void:
		var shown: Vector2i = _shown(bear)
		if shown.x == PixelArt.Anim.BONK and (bonk.is_empty() or bonk.back() != shown.y):
			bonk.append(shown.y)
	get_tree().process_frame.connect(watch)
	bear.bonk(1.0, 0.5)
	var up: Callable = func() -> bool: return not bear.is_bonked() and bear._up_left <= 0.0
	assert_true(await wait_until(up, 8.0), "it got up again")
	get_tree().process_frame.disconnect(watch)
	assert_eq(bonk.front(), PixelArt.BONK_FLYING, "it flies off")
	assert_has(bonk, PixelArt.BONK_LANDED, "lands squashed")
	assert_has(bonk, PixelArt.BONK_STARS, "sees stars")
	assert_eq(bonk.back(), PixelArt.BONK_GETTING_UP, "and gets up")
	var cheers: Dictionary[Vector2i, bool] = {}
	bear.cheer(2.0)
	golem.cheer(2.0)
	var cheered: Callable = func() -> bool:
		for big: Gremlin in [bear, golem]:
			var shown: Vector2i = _shown(big)
			if shown.x == PixelArt.Anim.CHEER:
				cheers[Vector2i(int(big == golem), shown.y)] = true
		return cheers.size() == 4
	assert_true(await wait_until(cheered, 3.0), "paws up, then higher; saw %s" % [cheers.keys()])


func test_far_away_the_bear_and_the_golem_are_bigger_dots_in_their_colours() -> void:
	var bear: BigGremlin = _main._add_big(400.0)
	var golem: Golem = _main._add_golem(400.0)
	var zoom: float = _main.pixels.zoom_of(1) * 0.5
	_main.zoom_to(zoom)
	await wait_process_frames(2)
	assert_true(bear.shows_as_dot())
	assert_true(golem.shows_as_dot())
	assert_eq(bear.dot_colour(), Color(PixelArt.BEAR_COLOUR), "purple overalls")
	assert_eq(golem.dot_colour(), Color(PixelArt.GOLEM_COLOUR), "junk green")
	for big: Gremlin in [bear, golem]:
		assert_almost_eq(big._dot.scale.x, _main.smasher._dot.scale.x * PixelArt.BIG_DOT, 0.01)


## What `gremlin` shows right now: x its `PixelArt.Anim`, y the frame of that animation.
func _shown(gremlin: Gremlin) -> Vector2i:
	var sheet: PixelArt.Sheet = gremlin._sheet()
	var row: int = gremlin.frame() / sheet.columns
	return Vector2i(sheet.anims[row % sheet.anims.size()], gremlin.frame() % sheet.columns)
