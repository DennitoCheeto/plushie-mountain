extends GutTest
## Spec 04 (#51): the big gremlin and the junk golem can be unlocked, hired, and do their own job;
## the factory is built by the builders and opens the era 3 tier in every branch.

const RICH: int = 10_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0
## Everything on the way to the factory: one way out along every branch, both eras.
const ERA_TWO_PATH: Dictionary = {
	"big_mallet": 1,
	"harder_hits": 1,
	"pickaxe": 1,
	"chunk_hits": 1,
	"quick_feet": 1,
	"baskets": 1,
	"lanterns": 1,
	"pile_pickers": 1,
	"helmets": 1,
	"cheap_hires": 1,
	"posters": 1,
	"heavy_hitters": 1,
	"strong_fist": 1,
	"shockwave": 1,
	"small_quake": 1,
	"giant_fist": 1,
	"aftershock": 1,
	"tents": 1,
	"press": 1,
	"workshop": 1,
	"bunk_huts": 1,
	"quick_builders": 1,
}

var _main: Main
var _tree: SkillTree


func before_each() -> void:
	seed(51)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_tree = _main.upgrades.tree
	# Only the new kinds dig here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func test_the_big_gremlin_waits_for_the_workshop() -> void:
	assert_false(_main.buy(Upgrades.Item.BIG), "not in era 1")
	assert_eq(_main.bigs.size(), 0)
	_main.menus.open(Menus.Page.CREW)
	assert_false(_main.menus.crew_cards[&"big_gremlin"].picture.lit)
	_tree.load_save({"workshop": 1})
	_main.menus.refresh()
	var card: Card = _main.menus.crew_cards[&"big_gremlin"]
	assert_true(card.picture.lit, "the workshop opens it")
	assert_true(card.buy_button.visible)
	var price: int = roundi(Main.SHOP.big_gremlin_price * Main.SHOP.hire_era_factor(2))
	assert_string_contains(card.buy_button.text, Short.number(price), "hires cost more in era 2")
	assert_false(_main.menus.crew_cards[&"golem"].picture.lit, "golems wait for the factory")


func test_a_big_gremlin_tears_a_whole_chunk_out_of_the_mountain() -> void:
	_tree.load_save({"workshop": 1})
	var crew: int = _main.upgrades.gremlins()
	_main.menus.open(Menus.Page.CREW)
	_main.menus.crew_cards[&"big_gremlin"].chosen.emit()
	assert_eq(_main.bigs.size(), 1, "hired from its card")
	assert_eq(_main.upgrades.gremlins(), crew + 1, "it takes room like any gremlin")
	var big: BigGremlin = _main.bigs[0]
	assert_eq(big.tint, BigGremlin.PURPLE)
	assert_almost_eq(big.size, Main.CREW.big_scale, 0.001, "it is big")
	assert_true(big in _main.bonks.gremlins, "it can be bonked")
	# It walks out slowly; send it to the mountain so the test does not wait for that.
	big.position.x = big.stand_x()
	var knocked: Array[MeshInstance2D] = []
	big.knocked.connect(
		func(_kind: ThingKind, flyer: MeshInstance2D) -> void: knocked.append(flyer)
	)
	var hits: Array[int] = []
	big.hit.connect(func(_at: Vector2) -> void: hits.append(knocked.size()))
	var heard: Array[StringName] = []
	_main.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	var hit: Callable = func() -> bool: return not hits.is_empty()
	assert_true(await wait_until(hit, 10.0), "it never hit")
	assert_gte(hits[0], Main.CREW.big_things_per_hit - 2, "one hit knocks loose a whole chunk")
	var rows: Dictionary[float, bool] = {}
	for flyer: MeshInstance2D in knocked:
		rows[roundf(flyer.position.y / Main.RULES.cell)] = true
	assert_gte(rows.size(), 3, "from several rows at once")
	assert_false(_main.mountain.is_still(), "what lay on the chunk comes sliding down")
	assert_has(heard, Sounds.THUD, "a deep thud")


func test_a_big_gremlin_swings_slower_than_a_smasher() -> void:
	_tree.load_save({"workshop": 1})
	assert_true(_main.buy(Upgrades.Item.BIG))
	var big: BigGremlin = _main.bigs[0]
	assert_almost_eq(big._pace(), _main.smasher._pace() * Main.CREW.big_swing_factor, 0.001)
	assert_lt(big._walk_factor(), 1.0)


func test_the_factory_is_built_by_the_builders_and_opens_era_three_everywhere() -> void:
	_tree.load_save(ERA_TWO_PATH)
	_main._show_base()
	assert_eq(_tree.era(), 2)
	var era_three: Array[StringName] = []
	for id: StringName in _tree.ids():
		if _tree.node(id).era == 3:
			era_three.append(id)
			assert_eq(_tree.seen(id), SkillTree.Seen.SILHOUETTE, id)
	assert_gte(era_three.size(), 5)
	assert_true(_main.buy_node(&"factory"))
	assert_eq(_tree.era(), 2, "the builders put it up first")
	var factory: BuildSite = _main.camp.sites_being_built().back()
	assert_eq(factory.kind, &"factory")
	assert_almost_eq(factory.position.x, Camp.FACTORY_X, 0.1)
	assert_lt(factory.position.x, Camp.TENT_X, "at the far end of the base")
	var at_factory: Callable = func() -> bool:
		var x: float = _main.camp.position.x + factory.position.x
		return _main.builders.any(
			func(each: Builder) -> bool:
				return each.is_hammering() and absf(each.position.x - x) < 250.0
		)
	assert_true(await wait_until(at_factory, 12.0), "nobody hammers at the factory")
	var shown: int = factory.shown()
	_tree.tick(_tree.seconds_left(&"factory") * 0.5)
	await wait_process_frames(1)
	assert_gt(factory.shown(), shown, "it goes up piece by piece")
	_tree.tick(_tree.seconds_left(&"factory") - 0.3)
	var done: Callable = func() -> bool: return _tree.era() == 3
	assert_true(await wait_until(done, 3.0), "the factory never stood")
	assert_true(factory.is_done())
	assert_string_contains(_main.note_label.text, "Factory is built")
	assert_eq(_main.builders.size(), Main.SHOP.builders[2], "the factory brings more builders")
	var open_branches: Dictionary[StringName, bool] = {}
	for id: StringName in era_three:
		if _tree.is_open(id):
			open_branches[_tree.node(id).branch] = true
	assert_eq(open_branches.size(), 5, "every branch opened its era 3 tier")
	_main.menus.open(Menus.Page.CREW)
	assert_true(_main.menus.crew_cards[&"golem"].picture.lit, "golems can be hired now")


func test_a_golem_comes_out_of_the_factory_and_brings_a_wall_down() -> void:
	_tree.load_save({"workshop": 1, "factory": 1})
	_main._show_base()
	assert_true(_main.buy(Upgrades.Item.GOLEM))
	assert_eq(_main.golems.size(), 1)
	var golem: Golem = _main.golems[0]
	assert_eq(golem.tint, Golem.GREEN)
	var door: float = _main.camp.position.x + Camp.FACTORY_X
	assert_almost_eq(golem.position.x, door, 1.0, "it comes out of the factory door")
	assert_false(golem in _main.bonks.gremlins, "things never bonk a golem")
	golem.position.x = golem.stand_x()
	var knocked: Array[MeshInstance2D] = []
	golem.knocked.connect(
		func(_kind: ThingKind, flyer: MeshInstance2D) -> void: knocked.append(flyer)
	)
	var stomps: Array[Vector3] = []
	golem.stomped.connect(
		func(at: Vector2, radius: float) -> void: stomps.append(Vector3(at.x, at.y, radius))
	)
	var stomped: Callable = func() -> bool: return not stomps.is_empty()
	assert_true(await wait_until(stomped, Main.CREW.stomp_seconds + 3.0), "it never stomped")
	assert_gte(knocked.size(), 4, "a stomp brings down a piece of the wall")
	assert_lte(knocked.size(), golem.most())
	var centre: Vector2 = Vector2(stomps[0].x, stomps[0].y)
	# A thing still falling into its cell is drawn a little above it, and each lies a pixel or so off
	# its cell's middle.
	var reach: float = stomps[0].z + 2.0 * Main.RULES.cell + 2.0 * PixelArt.ART
	for flyer: MeshInstance2D in knocked:
		assert_lte(flyer.position.distance_to(centre), reach, "within the circle")


func test_a_golem_is_never_bonked() -> void:
	_tree.load_save({"workshop": 1, "factory": 1})
	assert_true(_main.buy(Upgrades.Item.GOLEM))
	var golem: Golem = _main.golems[0]
	golem.bonk(5.0, 0.0)
	assert_false(golem.is_bonked())
	assert_false(golem.can_be_bonked())


func test_rumbling_stomps_bring_down_a_thicker_wall() -> void:
	_tree.load_save(ERA_TWO_PATH.merged({"factory": 1}))
	assert_true(_main.buy(Upgrades.Item.GOLEM))
	var golem: Golem = _main.golems[0]
	var columns: int = golem.columns()
	var most: int = golem.most()
	assert_true(_main.buy_node(&"stomps"))
	assert_gte(golem.columns(), roundi(columns * 1.25))
	assert_gt(golem.most(), most)
