extends GutTest
## Spec 07 §2.3 (#115), spec 08c §8 (#216): the flow bar. On the Work page of the Crew menu, the chain dig >
## carry > lift > belt > press, each with the things a second it really passed lately. Nothing is marked
## as the limit, and nothing on the screen says so. Clicking a link opens the menu that
## makes it faster.

const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree
var _guide: Guide
var _bar: FlowBar


func before_each() -> void:
	seed(115)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_tree = _main.upgrades.tree
	_guide = _main.guide
	_bar = _guide.flow_bar
	_main.stock.diamonds = RICH
	_guide.rules = Guide.RULES.duplicate()
	_guide.hints.rules = _guide.rules
	_main.spread_left = 1e9
	# Quick builders, so that a test does not wait for a lift.
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	_main.pit.rules = rules
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_the_bar_is_on_the_work_page_with_every_link_measured_from_the_game() -> void:
	Engine.time_scale = 4.0
	# Each in turn: a crew of two does not always do all three within the same few seconds.
	var flowed: Dictionary[Flow.Link, bool] = {}
	var flowing: Callable = func() -> bool:
		for link: Flow.Link in [Flow.Link.DIG, Flow.Link.CARRY, Flow.Link.PRESS]:
			if _guide.flow.rate(link) > 0.0:
				flowed[link] = true
		return flowed.size() == 3
	assert_true(
		await wait_until(flowing, 60.0), "the crew digs, carries and presses: " + _bar.text()
	)
	Engine.time_scale = 1.0
	await wait_seconds(0.6)
	assert_false(_bar.is_visible_in_tree(), "not on the screen while playing")
	_main.menus.open(Menus.Page.CREW)
	_main.menus.show_crew_tab(&"work")
	await wait_process_frames(2)
	assert_true(_bar.is_visible_in_tree(), "on the Work page")
	assert_true(_main.menus.work_table.is_ancestor_of(_bar), "part of the Work page")
	assert_true(Menus.WINDOW.encloses(_bar.get_global_rect()), "inside the window")
	var text: String = _bar.text()
	for link: Flow.Link in [Flow.Link.DIG, Flow.Link.CARRY, Flow.Link.PRESS]:
		var number: String = Flow.words(_guide.flow.rate(link))
		assert_string_contains(text, "%s %s" % [Flow.NAMES[link], number])
	assert_string_contains(text, "Lift -", "no lift yet")
	assert_string_contains(text, "Belt -", "no belt yet")


func test_the_numbers_count_what_really_happens() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	# The hauler only carries: it would dig with nothing left to fetch (spec 08b §4).
	_main.hauler.mountain = null
	_main.hauler.state = Hauler.State.IDLE
	var dug: int = _main.loosened
	var carried: int = _main.debris.carried
	var pressed: int = _main.stock.arrived
	for x: float in [500.0, 520.0, 540.0, 560.0]:
		_lay(Vector2(x, Main.RULES.ground_y + 10.0))
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived - pressed >= 4
	assert_true(await wait_until(home, 30.0), "the hauler brings them home")
	assert_eq(_main.debris.carried - carried, 4, "four carried")
	assert_eq(_main.loosened, dug, "laid, not dug")


func test_no_link_is_marked_and_no_line_says_you_do_it_wrong() -> void:
	_guide.rules.pile_full_share = 0.0
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_lay(Vector2(_main.crew.home_x + 900.0, Main.RULES.ground_y + 10.0))
	await wait_seconds(0.6)
	for link: int in _bar.cells.size():
		var box: StyleBoxTexture = _bar.cells[link].get_theme_stylebox("panel") as StyleBoxTexture
		assert_eq(box.region_rect, MenuStyle.frame(&"panel").region_rect, "link %d" % link)
	for label: Label in _main.hud.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			assert_false(label.text.contains("limit"), label.text)


func test_clicking_a_link_opens_the_menu_that_makes_it_faster() -> void:
	await wait_seconds(0.6)
	_click(Flow.Link.CARRY)
	assert_eq(_main.menus.page, Menus.Page.CREW, "carry: the crew menu")
	_main.menus.close()
	_click(Flow.Link.DIG)
	assert_eq(_main.menus.page, Menus.Page.CREW, "dig: the crew menu")
	_main.menus.close()
	_open(1)
	_click(Flow.Link.LIFT)
	assert_eq(_main.menus.page, Menus.Page.MACHINES, "lift: the machines")
	assert_true(_main.menus.machines_page.cards[&"lift"].picked, "at the lift")
	_main.menus.close()
	_click(Flow.Link.PRESS)
	assert_eq(_main.menus.page, Menus.Page.TREE, "press: the tree")
	assert_eq(_main.menus.tree_map.blinking, &"press", "at the bigger press")


## A left click on `link`'s box, as the player would.
func _click(link: Flow.Link) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_bar.cells[link].gui_input.emit(click)


## Levels 1..`count` open, with the garage, the shaft and its ladder.
func _open(count: int) -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "workshop": 1, "big_mallet": 1, "ladders": 1}, true)
	for i: int in count:
		levels["level_%d" % (i + 1)] = 1
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## Level 1 open and a lift running in the shaft.
func _lift_standing() -> void:
	if _main.pit.levels() < 2:
		_open(1)
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels["lift"] = 1
	GearKit.give(_main.upgrades, levels)
	var up: Callable = func() -> bool: return _main.lifts.reaches(_main.pit.levels() - 1)
	assert_true(await wait_until(up, 5.0), "the lift never ran")


## A thing out of the mountain, lying at `at`.
func _lay(at: Vector2) -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Smasher.cell_in_row(grid, 0)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	_main.debris.lay(node)
	return node
