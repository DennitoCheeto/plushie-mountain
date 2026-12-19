extends GutTest
## Spec 06 §7 (#92): never stuck. A smasher that finds nothing it can take moves on to a level where
## there is something. When the crew is blocked, a hint names the fix and an arrow points at the
## menu where it is bought; inside, an arrow on the card or the blinking node shows where. The hint
## goes away once fixed and comes back only if the problem comes back. The "Next"
## line under the counter always shows the next big step, its cost and time; clicking it opens the
## tree at that node.

const RICH: int = 10_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0

var _main: Main
var _tree: SkillTree
var _guide: Guide


func before_each() -> void:
	seed(92)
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
	_main.stock.diamonds = RICH
	# A short wait before a hint, so that a test does not wait long.
	_guide.rules = Guide.RULES.duplicate()
	_guide.rules.hint_seconds = 1.0
	_guide.hints.rules = _guide.rules
	_main.spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_smasher_that_stood_idle_moves_to_a_level_where_there_is_something() -> void:
	_open_level_1()
	var smasher: Smasher = _main.smasher
	assert_eq(smasher.level, 0, "it starts on the ground")
	# It found nothing to hit for a long while (since #117 big things are work too, so a wall of
	# them no longer idles anyone).
	smasher.process_mode = Node.PROCESS_MODE_DISABLED
	smasher.idle_for = 100.0
	var sent: Callable = func() -> bool: return smasher.goal == 1
	assert_true(await wait_until(sent, 5.0), "the guide never sent it to level 1")
	smasher.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 4.0
	var below: Callable = func() -> bool: return smasher.level == 1
	assert_true(await wait_until(below, 20.0), "it never went down to level 1")
	var taken: int = _main.mountain.grid.removed_count
	var works: Callable = func() -> bool: return _main.mountain.grid.removed_count > taken
	assert_true(await wait_until(works, 10.0), "it works there")


func test_a_hint_goes_away_once_fixed_and_comes_back_only_if_the_problem_does() -> void:
	_guide.rules.crowd_per_row = 0.1
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 15.0), "no hint")
	# Fixed: room enough for the crew.
	_guide.rules.crowd_per_row = 1000.0
	var gone: Callable = func() -> bool: return not _guide.hint_box.visible
	assert_true(await wait_until(gone, 5.0), "the hint stayed")
	await wait_seconds(3.0)
	assert_false(_guide.hint_box.visible, "it does not come back while the crew works")
	_guide.rules.crowd_per_row = 0.1
	assert_true(await wait_until(shown, 15.0), "it came back with the problem")


func test_crowded_faces_point_at_the_shaft_in_the_machines_menu() -> void:
	_guide.rules.crowd_per_row = 0.1
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 10.0), "no hint")
	assert_string_contains(_guide.hint_box.label.text, "Dig Depth 1 in Machines > Shaft")
	var button: Rect2 = _main.menus.bar_buttons[Menus.Page.MACHINES].get_global_rect()
	assert_between(_guide.hint_box.tip.x, button.position.x, button.end.x, "at its button")
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(1)
	var card: MachineCard = _main.menus.machines_page.cards[&"shaft"]
	assert_true(card.picked, "the shaft's card is marked")
	assert_true(card.pointed and card.arrow.visible, "an arrow at its button")
	assert_false(_main.menus.machines_page.cards[&"truck"].picked, "no other")


## One voice (spec 08b §4): whatever the limit is, the "Next" line, the red line and the hint box name the
## same thing, as it is written in the menu.
func test_the_next_line_the_red_line_and_the_box_always_name_the_same() -> void:
	_era_2()
	var gear: Upgrades = _main.upgrades
	GearKit.add(gear, &"level_1")
	GearKit.add(gear, &"level_2")
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_guide.process_mode = Node.PROCESS_MODE_DISABLED
	var seen: Dictionary[StringName, bool] = {}
	for crowded: bool in [false, true]:
		_guide.rules.crowd_per_row = 0.01 if crowded else 1000.0
		for full: bool in [false, true]:
			_guide.rules.pile_full_share = 0.0 if full else 2.0
			if full and _main.debris.lying_on(0) == 0:
				_lay(Vector2(_main.crew.home_x + 900.0, Main.RULES.ground_y + 10.0))
			_guide.look(_guide.rules.hint_seconds)
			assert_eq(_guide.flow_limit, Flow.Link.CARRY if full else Flow.Link.DIG)
			var place: String = NextStep.title(gear, _guide.next_id)
			assert_string_contains(_guide.next_line.text(), "Next: " + place)
			assert_string_contains(_guide.flow_bar.hint_label.text, "Next: " + place)
			assert_false(_guide.flow_bar.hint_label.text.contains("Crew >"), "nothing else")
			assert_eq(_guide.hint_box.visible, crowded, "a big pile blocks nobody")
			if crowded:
				assert_string_contains(_guide.hint_box.label.text, place)
				assert_eq(_main.menus.pointed, _guide.next_id, "and the arrow points there")
			seen[_guide.next_id] = true
	assert_eq(seen.size(), 2, "a crowded crew needs something else: %s" % [seen.keys()])


func test_the_next_line_shows_the_next_big_step_and_opens_its_menu_there() -> void:
	# Nothing comes home during the test: the wait says so once the diamonds are gone.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_seconds(0.6)
	var line: NextLine = _guide.next_line
	assert_true(line.visible, "always there")
	assert_string_contains(line.text(), "now", "it can be paid now")
	var counter: Rect2 = _main.percent_label.get_parent().get_global_rect()
	assert_gt(line.position.y, counter.position.y, "under the counter")
	assert_string_contains(line.text(), "Next: Machines > Shaft")
	assert_string_contains(line.text(), Short.number(_main.upgrades.machines.price(&"shaft")))
	assert_string_contains(line.text(), "opens Depth 1 of the pit")
	_main.stock.diamonds = 0
	await wait_seconds(0.6)
	assert_string_contains(line.text(), "once haulers bring things home", "how long until")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	line._gui_input(click)
	await wait_process_frames(1)
	assert_eq(_main.menus.page, Menus.Page.MACHINES, "the Machines menu opens")
	assert_true(_main.menus.machines_page.cards[&"shaft"].picked, "at the shaft's card")
	# Once the shaft is dug as deep as this era goes, a tree node is next: the tree opens there.
	_open_level_1()
	GearKit.add(_main.upgrades, &"level_2")
	GearKit.add(_main.upgrades, &"ladders")
	GearKit.add(_main.upgrades, &"crank_belt")
	await wait_seconds(0.6)
	assert_string_contains(line.text(), "on the way to The garage")
	line._gui_input(click)
	await wait_process_frames(1)
	assert_eq(_main.menus.page, Menus.Page.TREE)
	var middle: Vector2 = _main.menus.tree_map.size / 2.0
	assert_eq(_main.menus.tree_map.spot_of(_guide.next_id), middle, "at that node")


func test_every_hint_and_the_line_use_letters_the_font_has() -> void:
	assert_true(PixelFont.can_write(_guide.crowded_words()), _guide.crowded_words())
	for link: Flow.Link in Guide.LIMIT_TEXTS:
		assert_true(PixelFont.can_write(_guide.limit_words(link)), _guide.limit_words(link))


## Level 1 is open, with its shaft.
func _open_level_1() -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "big_mallet": 1, "level_1": 1}, true)
	GearKit.give(_main.upgrades, levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## The garage stands: bears can be hired.
func _era_2() -> void:
	var levels: Dictionary = GearKit.bought(_main.upgrades)
	levels.merge({"tents": 3, "press": 1, "workshop": 1}, true)
	GearKit.give(_main.upgrades, levels)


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
