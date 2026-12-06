extends GutTest
## Spec 06 §7 (#92): never stuck. A smasher that finds nothing it can take moves on to a level where
## there is something. When the crew is blocked, a hint names the fix and an arrow points at the
## menu where it is bought; the card or node blinks when that menu opens. The hint goes away once
## fixed and comes back only if the problem comes back. The "Next" line under the counter always
## shows the next big step, its cost and time; clicking it opens the tree at that node.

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
	_main._spread_left = 1e9
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_a_smasher_with_nothing_it_can_take_moves_to_a_level_where_there_is_something() -> void:
	_open_level_1()
	_heavy_on_the_ground()
	var smasher: Smasher = _main.smasher
	assert_eq(smasher.level, 0, "it starts on the ground")
	Engine.time_scale = 4.0
	var below: Callable = func() -> bool: return smasher.level == 1 and smasher.goal == 1
	assert_true(await wait_until(below, 20.0), "it never went down to level 1")
	var taken: int = _main.mountain.grid.removed_count
	var works: Callable = func() -> bool: return _main.mountain.grid.removed_count > taken
	assert_true(await wait_until(works, 10.0), "it works there")


func test_heavy_things_show_a_hint_that_points_at_the_bear_and_the_card_blinks() -> void:
	_era_2()
	_heavy_on_the_ground()
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 15.0), "no hint")
	assert_string_contains(_guide.hint_box.label.text, "Bear")
	assert_true(_guide.hint_box.pointing, "an arrow points")
	var crew: Rect2 = _main.menus.bar_buttons[Menus.Page.CREW].get_global_rect()
	assert_between(_guide.hint_box.tip.x, crew.position.x, crew.end.x, "at the Crew button")
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(1)
	assert_true(_main.menus.crew_cards[&"big_gremlin"].blinking, "the Bear card blinks")
	assert_false(_main.menus.crew_cards[&"hauler"].blinking)
	var lit: Array[bool] = [false]
	var watch: Callable = func() -> void:
		var card: Card = _main.menus.crew_cards[&"big_gremlin"]
		lit[0] = lit[0] or card.modulate != Color.WHITE
	get_tree().process_frame.connect(watch)
	await wait_seconds(1.0)
	get_tree().process_frame.disconnect(watch)
	assert_true(lit[0], "it lights up")
	assert_false(_guide.hint_box.pointing, "no arrow while its menu is open")


func test_before_the_garage_the_heavy_hint_points_at_the_tree() -> void:
	_heavy_on_the_ground()
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 15.0), "no hint")
	assert_string_contains(_guide.hint_box.label.text, "The garage")
	assert_eq(_main.menus.pointed_page, Menus.Page.TREE)
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(1)
	assert_eq(_main.menus.tree_map.blinking, _main.menus.pointed, "the node on the way blinks")


func test_a_hint_goes_away_once_fixed_and_comes_back_only_if_the_problem_does() -> void:
	_era_2()
	var heavy_rules: MountainRules = _heavy_on_the_ground()
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 15.0), "no hint")
	# Fixed: the heavy things are gone (as if a bear broke them).
	_main.mountain.grid.rules = Main.RULES
	var gone: Callable = func() -> bool: return not _guide.hint_box.visible
	assert_true(await wait_until(gone, 5.0), "the hint stayed")
	await wait_seconds(3.0)
	assert_false(_guide.hint_box.visible, "it does not come back while the crew works")
	_main.mountain.grid.rules = heavy_rules
	assert_true(await wait_until(shown, 15.0), "it came back with the problem")


func test_crowded_faces_point_at_the_next_level_in_the_tree() -> void:
	_guide.rules.crowd_per_row = 0.1
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 10.0), "no hint")
	assert_string_contains(_guide.hint_box.label.text, "Level 1")
	var tree: Rect2 = _main.menus.bar_buttons[Menus.Page.TREE].get_global_rect()
	assert_between(_guide.hint_box.tip.x, tree.position.x, tree.end.x, "at the Tree button")
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(1)
	assert_eq(_main.menus.tree_map.blinking, &"level_1", "Level 1 blinks")
	var middle: Vector2 = _main.menus.tree_map.size / 2.0
	assert_eq(_main.menus.tree_map.spot_of(&"level_1"), middle, "the tree opens at it")


func test_things_piling_up_point_at_the_haulers() -> void:
	_guide.rules.pile_least = 0
	_guide.rules.pile_per_hauler = 0.0
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_lay(Vector2(_main.crew.home_x + 900.0, Main.RULES.ground_y + 10.0))
	Engine.time_scale = 4.0
	var shown: Callable = func() -> bool: return _guide.hint_box.visible
	assert_true(await wait_until(shown, 10.0), "no hint")
	assert_string_contains(_guide.hint_box.label.text, "haulers")
	assert_eq(_main.menus.pointed, &"hauler")


func test_a_full_belt_points_at_faster_belts() -> void:
	_era_2()
	var levels: Dictionary = _tree.to_save()
	levels.merge({"ladders": 1, "lift": 1, "belt": 1}, true)
	_tree.load_save(levels)
	_guide.rules.belt_pile = 0
	var fix: Guide.Fix = _guide.fix_of(Hints.Problem.BELT_FULL)
	assert_string_contains(fix.text, "Faster belts")
	assert_eq(fix.page, Menus.Page.TREE)
	assert_eq(fix.key, &"fast_belt")


func test_the_next_line_shows_the_next_big_step_and_opens_the_tree_there() -> void:
	# Nothing comes home during the test: the wait says so once the diamonds are gone.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_seconds(0.6)
	var line: NextLine = _guide.next_line
	assert_true(line.visible, "always there")
	assert_string_contains(line.text(), "Next: Big mallets")
	assert_string_contains(line.text(), "on the way to Level 1")
	assert_string_contains(line.text(), "now", "it can be paid now")
	var counter: Rect2 = _main.percent_label.get_parent().get_global_rect()
	assert_gt(line.position.y, counter.position.y, "under the counter")
	assert_true(_main.buy_node(&"big_mallet"))
	await wait_seconds(0.6)
	assert_string_contains(line.text(), "Next: Level 1")
	assert_string_contains(line.text(), Short.number(_tree.price(&"level_1")))
	assert_string_contains(line.text(), "opens level 1 of the pit")
	_main.stock.diamonds = 0
	await wait_seconds(0.6)
	assert_string_contains(line.text(), "once haulers bring things home", "how long until")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	line._gui_input(click)
	await wait_process_frames(1)
	assert_eq(_main.menus.page, Menus.Page.TREE, "the tree opens")
	assert_eq(_main.menus.tree_map.blinking, &"level_1")
	var middle: Vector2 = _main.menus.tree_map.size / 2.0
	assert_eq(_main.menus.tree_map.spot_of(&"level_1"), middle, "at that node")


func test_every_hint_and_the_line_use_letters_the_font_has() -> void:
	for text: String in [
		Guide.HEAVY_TEXT,
		Guide.HEAVY_LOCKED_TEXT,
		Guide.CROWDED_TEXT,
		Guide.HAULING_TEXT,
		Guide.BELT_TEXT
	]:
		assert_true(PixelFont.can_write(text), text)


## Level 1 is open, with its shaft.
func _open_level_1() -> void:
	var levels: Dictionary = _tree.to_save()
	levels.merge({"tents": 3, "big_mallet": 1, "level_1": 1}, true)
	_tree.load_save(levels)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## The garage stands: bears can be hired.
func _era_2() -> void:
	var levels: Dictionary = _tree.to_save()
	levels.merge({"tents": 3, "press": 1, "workshop": 1}, true)
	_tree.load_save(levels)


## Everything on the ground is heavy, nothing in the pit. Gives the rules that say so.
func _heavy_on_the_ground() -> MountainRules:
	var rules: MountainRules = Main.RULES.duplicate()
	rules.heavy_first_column = -rules.apron
	rules.heavy_per_mille = 1000
	# From the first row down nothing is heavy: 1000 + this * rows / pit_rows <= 0.
	rules.pit_heavy_per_mille = -1000 * rules.pit_rows
	_main.mountain.grid.rules = rules
	return rules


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
