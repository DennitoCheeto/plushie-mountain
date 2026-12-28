extends GutTest
## Spec 04 (#49): building an era is shown by builder gremlins putting it up, and opens the next
## tier in every branch; bunk huts raise the crew limit (shown as Crew 12 / 20); idle builders have
## little lives at the base.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(49)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_tree = _main.upgrades.tree
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_pink_builders_live_at_the_base_and_are_not_crew() -> void:
	assert_eq(_main.builders.size(), Main.SHOP.builders[0])
	for builder: Builder in _main.builders:
		assert_eq(builder.tint, Builder.PINK)
		assert_false(builder in _main.bonks.gremlins, "builders are never bonked")
		assert_false(builder.is_building())
	assert_eq(_main.upgrades.gremlins(), Main.SHOP.start_gremlins, "they take no room")


func test_builders_put_up_a_bought_tent_piece_by_piece() -> void:
	_main.stock.diamonds = RICH
	var room: int = _main.upgrades.room()
	assert_true(_main.buy_node(&"tents"))
	var sites: Array[BuildSite] = _main.camp.sites_being_built()
	assert_eq(sites.size(), 1, "scaffolding stands where the tent will be")
	var site: BuildSite = sites[0]
	assert_eq(site.shown(), 0, "nothing of it yet")
	var pieces: Array[int] = [site.shown()]
	site.piece_added.connect(func(_at: Vector2) -> void: pieces.append(site.shown()))
	await wait_process_frames(1)
	var site_x: float = _main.camp.position.x + site.position.x
	var spread: float = site.box().size.x * site.scale.x
	for builder: Builder in _main.builders:
		assert_true(builder.is_building(), "every builder comes over")
		assert_almost_eq(builder.site_x, site_x, spread, "to the new tent")
	var hammering: Callable = func() -> bool:
		return _main.builders.all(func(each: Builder) -> bool: return each.is_hammering())
	assert_true(await wait_until(hammering, 6.0), "the builders never got there")
	var hits: Array[int] = [0]
	_main.builders[0].hammered.connect(func(_at: Vector2) -> void: hits[0] += 1)
	var finished: Callable = func() -> bool: return site.is_done()
	var seconds: float = _tree.node(&"tents").build_seconds
	assert_true(await wait_until(finished, seconds + 2.0), "the tent was never finished")
	assert_eq(pieces, [0, 1, 2, 3, 4] as Array[int], "a quarter, half, three quarters, done")
	assert_gt(hits[0], 5, "a builder hammered away")
	assert_gt(_main.upgrades.room(), room, "the tent makes room once it stands")
	await wait_process_frames(2)
	for builder: Builder in _main.builders:
		assert_false(builder.is_building(), "back to their little lives")


func test_the_workshop_is_built_and_opens_the_next_tier_in_every_branch() -> void:
	_main.stock.diamonds = RICH
	# One way out along every branch, then the workshop.
	var path: Array[StringName] = [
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
		&"workshop",
	]
	for id: StringName in path:
		assert_true(_main.buy_node(id), id)
	assert_eq(_tree.era(), 1, "the builders put it up first")
	_main.menus.open(Menus.Page.MACHINES)
	assert_false(
		_main.menus.machines_page.cards[&"cart"].picture.lit, "carts wait for the workshop"
	)
	var workshop: BuildSite = _main.camp.sites_being_built().back()
	assert_eq(workshop.kind, &"garage")
	assert_lt(workshop.position.x, Camp.TENT_X, "left of the tent, at the far end of the base")
	var at_workshop: Callable = func() -> bool:
		var x: float = _main.camp.position.x + workshop.position.x
		return _main.builders.any(
			func(each: Builder) -> bool:
				return each.is_hammering() and absf(each.position.x - x) < 250.0
		)
	assert_true(await wait_until(at_workshop, 8.0), "nobody hammers at the workshop")
	var era_two: Array[StringName] = []
	for id: StringName in _tree.ids():
		if _tree.node(id).era == 2:
			era_two.append(id)
			assert_eq(_tree.seen(id), SkillTree.Seen.SILHOUETTE, id)
	# Most of the 30 seconds pass at once.
	_tree.tick(_tree.seconds_left(&"workshop") - 0.5)
	var done: Callable = func() -> bool: return _tree.era() == 2
	assert_true(await wait_until(done, 3.0), "the workshop never stood")
	assert_true(workshop.is_done())
	assert_string_contains(_main.note_label.text, "Garage is built")
	assert_true(_main.note_label.visible)
	assert_eq(_main.builders.size(), Main.SHOP.builders[1], "the workshop brings more builders")
	var open_branches: Dictionary[StringName, bool] = {}
	for id: StringName in era_two:
		if _tree.is_open(id):
			open_branches[_tree.node(id).branch] = true
	assert_eq(open_branches.size(), 5, "every branch opened its next tier")
	_main.menus.open(Menus.Page.MACHINES)
	assert_true(_main.menus.machines_page.cards[&"cart"].picture.lit, "carts can be bought now")


func test_bunk_huts_raise_the_crew_limit() -> void:
	_main.stock.diamonds = RICH
	_tree.load_save({"tents": 3, "press": 1, "workshop": 1})
	_main._show_base()
	assert_eq(_tree.era(), 2)
	_main.menus.open(Menus.Page.CREW)
	var room: int = _main.upgrades.room()
	assert_string_contains(_main.menus.crew_label.text, "Crew 2 / %d" % room)
	assert_true(_main.buy_node(&"bunk_huts"))
	_main.menus.refresh()
	var more: int = roundi(_tree.node(&"bunk_huts").values[0])
	assert_string_contains(_main.menus.crew_label.text, "making room for %d more" % more)
	var hut: BuildSite = _main.camp.sites_being_built()[0]
	assert_eq(hut.kind, &"bunks")
	_tree.tick(_tree.seconds_left(&"bunk_huts"))
	await wait_process_frames(2)
	assert_true(hut.is_done())
	assert_eq(_main.upgrades.room(), room + more)
	_main.menus.refresh()
	assert_string_contains(_main.menus.crew_label.text, "Crew 2 / %d" % (room + more))
	while _main.buy(Upgrades.Item.HAULER):
		pass
	_main.menus.refresh()
	assert_eq(_main.haulers.size() + _main.smashers.size(), room + more)
	assert_string_contains(_main.menus.crew_label.text, "Trash-can bunks")


func test_idle_builders_sit_by_the_fire_wave_and_carry_planks() -> void:
	Engine.time_scale = 4.0
	var lives: Dictionary[Builder.Life, bool] = {}
	var sat_by_fire: Array[bool] = [false]
	var planks: Array[bool] = [false]
	var fire_x: float = _main.camp.position.x + Camp.FIRE_X
	var watch: Callable = func() -> bool:
		for builder: Builder in _main.builders:
			lives[builder.life()] = true
			if builder.life() == Builder.Life.SIT and absf(builder.position.x - fire_x) < 100.0:
				sat_by_fire[0] = sat_by_fire[0] or builder.anim() == PixelArt.Anim.SIT
			planks[0] = planks[0] or builder.holds_plank()
		# Worship needs a statue (test_14), going upstairs a stack (test_35).
		return lives.size() == Builder.Life.size() - 2 and sat_by_fire[0] and planks[0]
	assert_true(await wait_until(watch, 60.0), "lives seen: %s" % [lives.keys()])
	for builder: Builder in _main.builders:
		assert_false(builder.is_building())
		var from_home: float = builder.position.x - _main.camp.position.x
		assert_between(from_home, Camp.WEST_X, Camp.WOODPILE_X + 260.0, "it stays at the base")
