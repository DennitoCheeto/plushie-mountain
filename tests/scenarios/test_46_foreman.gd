extends GutTest
## Spec 07 §9, step 10 (#122): the Foreman, an old raccoon with a hard hat and a clipboard, walks in
## at the bottom with a speech bubble and explains the start (punch, hire, haul home for diamonds)
## and every big step once: eras, new kinds, ladders, the lift, belts, the junk pipe, new levels,
## the first find, the first full pile. A click shows his next line, "Close" sends him off; he
## never covers a button and hides while a menu is open. A settings switch turns him off; what he
## said and the switch survive closing the game, and a game from before him is not explained again.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const PATH: String = "user://test_46_foreman.dat"
const SPEC_05_SAVE: String = "res://tests/data/spec05_save.dat"
const RICH: int = 10_000_000

var _main: Main
var _mascot: Mascot


func before_each() -> void:
	SaveFile.erase(PATH)
	_main = _start()
	_mascot = _main.mascot
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_at_the_start_he_walks_in_at_the_bottom_and_explains_punch_hire_and_haul() -> void:
	assert_eq(_mascot.moment, ForemanTalk.START, "a new game: he comes at once")
	assert_eq(_mascot.state, Mascot.State.COMING)
	assert_lt(_mascot.feet.x, Mascot.STAND.x, "walking in from the left")
	assert_true(await _talking(), "he arrives and talks")
	assert_eq(_mascot.feet, Mascot.STAND)
	assert_true(_mascot.picture.visible)
	assert_true(_mascot.bubble.visible)
	var start: PackedStringArray = ForemanTalk.lines(ForemanTalk.START)
	assert_eq(_mascot.line_label.text, start[0])
	assert_eq(_mascot.more_label.text, "1 / 3  ·  click for more")
	var bottom: Rect2 = Rect2(0.0, Main.SCREEN.y / 2.0, Main.SCREEN.x, Main.SCREEN.y / 2.0)
	for rect: Rect2 in _mascot.covered():
		assert_true(bottom.encloses(rect), "at the bottom of the screen: %s" % rect)
		assert_false(rect.intersects(_help().get_global_rect()), "never over the keys")
	_click_bubble()
	assert_eq(_mascot.line_label.text, start[1], "a click: the next line")
	_click_bubble()
	assert_eq(_mascot.line_label.text, start[2])
	assert_eq(_mascot.more_label.text, "3 / 3  ·  click to close")
	_click_bubble()
	assert_eq(_mascot.state, Mascot.State.WAVING, "after the last line he waves")
	assert_false(_mascot.bubble.visible)
	assert_true(_mascot.talk.has_said(ForemanTalk.START))
	Engine.time_scale = 4.0
	var gone: Callable = func() -> bool: return _mascot.state == Mascot.State.AWAY
	assert_true(await wait_until(gone, 6.0), "and walks off")
	assert_false(_mascot.picture.visible)


func test_close_sends_him_off_and_a_line_left_alone_goes_on_by_itself() -> void:
	assert_true(await _talking())
	_mascot.line_seconds = 0.3
	var next: Callable = func() -> bool: return _mascot.line == 1
	assert_true(await wait_until(next, 2.0), "the next line comes by itself")
	_mascot.close_button.pressed.emit()
	assert_eq(_mascot.state, Mascot.State.WAVING)
	assert_true(_mascot.talk.has_said(ForemanTalk.START), "closed counts as said")


func test_he_never_covers_a_button_and_hides_while_a_menu_is_open() -> void:
	assert_true(await _talking())
	_assert_no_button_covered()
	_main.settings.settings_button.pressed.emit()
	await wait_physics_frames(2)
	_assert_no_button_covered()
	_main.settings.settings_button.pressed.emit()
	_main.menus.open(Menus.Page.CREW)
	await wait_physics_frames(2)
	assert_false(_mascot.picture.visible, "a menu is open: he waits out of sight")
	assert_false(_mascot.bubble.visible)
	var line_for: float = _mascot._for
	await wait_seconds(0.3)
	assert_eq(_mascot._for, line_for, "his line does not run out meanwhile")
	_main.menus.close()
	await wait_physics_frames(2)
	assert_true(_mascot.picture.visible, "back when the menu closes")
	assert_true(_mascot.bubble.visible)
	assert_eq(_mascot.line, 0, "where he was")


func test_he_comes_back_once_for_each_big_step() -> void:
	await _send_off()
	var tree: SkillTree = _main.upgrades.tree
	GearKit.give(_main.upgrades, {"workshop": 1})
	_main._show_base()
	assert_true(await _talking_about(ForemanTalk.era_moment(2)), "a new era")
	assert_string_contains(_mascot.line_label.text, "garage")
	await _send_off()
	_main.stock.diamonds += RICH
	assert_true(_main.buy(Upgrades.Item.BIG))
	assert_true(await _talking_about(&"kind_bear"), "a new kind")
	assert_string_contains(_mascot.line_label.text, "bear")
	await _send_off()
	_main.guide.look(0.0)
	await wait_physics_frames(2)
	assert_eq(_mascot.state, Mascot.State.AWAY, "nothing is explained twice")


func test_the_guide_knows_every_big_step_he_explains() -> void:
	var tree: SkillTree = _main.upgrades.tree
	assert_eq(_main.guide.happened(false), [ForemanTalk.START] as Array[StringName])
	(
		GearKit
		. give(
			_main.upgrades,
			{
				"workshop": 1,
				"factory": 1,
				"level_1": 1,
				"level_2": 1,
				"ladders": 1,
				"lift": 1,
				"crank_belt": 1,
				"belt": 1,
				"level_belts": 1,
				"junk_pipe": 1,
			}
		)
	)
	_main._show_base()
	_main.stock.diamonds += RICH
	for item: Upgrades.Item in ForemanTalk.KINDS:
		assert_true(_main.buy(item), str(item))
	var grid: MountainGrid = _main.mountain.grid
	var top: Vector2i = Vector2i(grid.face(0) + 5, grid.height(grid.face(0) + 5) - 1)
	assert_true(_main.finds.place(top))
	var seen: Array[StringName] = _main.guide.happened(true)
	var wanted: Array[StringName] = [
		ForemanTalk.START,
		&"era_2",
		&"era_3",
		&"level_1",
		&"level_2",
		ForemanTalk.FIRST_FIND,
		ForemanTalk.FULL_PILE
	]
	wanted.append_array(ForemanTalk.KINDS.values())
	wanted.append_array(ForemanTalk.MACHINES.values())
	for each: StringName in wanted:
		assert_has(seen, each)
	assert_eq(seen.size(), wanted.size(), "nothing else")


func test_the_first_full_pile_brings_him() -> void:
	await _send_off()
	_main.mascot.look(_main.guide.happened(true))
	assert_eq(_mascot.moment, ForemanTalk.FULL_PILE)


func test_the_settings_switch_turns_him_off_and_it_survives_closing() -> void:
	assert_true(await _talking())
	assert_eq(_main.settings.foreman_button.text, "Foreman: on")
	_main.settings.foreman_button.pressed.emit()
	assert_eq(_main.settings.foreman_button.text, "Foreman: off")
	assert_eq(_mascot.state, Mascot.State.AWAY, "he leaves at once")
	assert_false(_mascot.picture.visible)
	assert_false(_mascot.bubble.visible)
	GearKit.give(_main.upgrades, {"workshop": 1})
	_main.guide.look(0.0)
	await wait_physics_frames(2)
	assert_eq(_mascot.state, Mascot.State.AWAY, "off: no more explaining")
	assert_true(_main.save())
	var second: Main = _start()
	assert_false(second.mascot.talk.on)
	assert_eq(second.settings.foreman_button.text, "Foreman: off")
	assert_eq(second.mascot.state, Mascot.State.AWAY)
	second.settings.foreman_button.pressed.emit()
	assert_true(second.mascot.talk.on)
	second.guide.look(0.0)
	assert_eq(second.mascot.state, Mascot.State.AWAY, "the era passed while he was off")


func test_what_he_said_survives_closing_the_game() -> void:
	assert_true(await _talking())
	_mascot.close()
	var before: Dictionary = _main.save_data()
	assert_true(_main.save())
	var second: Main = _start()
	assert_eq_deep(second.save_data()["foreman"], before["foreman"])
	assert_true(second.mascot.talk.has_said(ForemanTalk.START))
	assert_eq(second.mascot.state, Mascot.State.AWAY, "the start is not explained again")


func test_a_game_from_before_him_is_not_explained_from_the_start() -> void:
	var old: Dictionary = SaveFile.read(SPEC_05_SAVE)
	assert_false(old.is_empty())
	assert_false(old.has("foreman"))
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start()
	await wait_physics_frames(2)
	assert_eq(first.mascot.state, Mascot.State.AWAY, "he knows this player")
	assert_true(first.mascot.talk.has_said(ForemanTalk.START))
	assert_true(first.mascot.talk.has_said(ForemanTalk.era_moment(2)), "the era it stood in")
	GearKit.give(first.upgrades, GearKit.bought(first.upgrades).merged({"level_1": 1}))
	first._show_base()
	var main_before: Main = _main
	_main = first
	_mascot = first.mascot
	var came: bool = await _talking_about(ForemanTalk.level_moment(1))
	assert_true(came, "but what is new, he explains: %s %s" % [_mascot.moment, _mascot.state])
	_main = main_before


## A game that saves to the test's own file (and loads it, if there is one).
func _start() -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	main.bonks.rules = Main.CREW.duplicate()
	main.bonks.rules.bonk_chance = 0.0
	return main


func _talking() -> bool:
	var talking: Callable = func() -> bool: return _mascot.state == Mascot.State.TALKING
	return await wait_until(talking, 5.0)


func _talking_about(moment: StringName) -> bool:
	var talking: Callable = func() -> bool:
		return _mascot.state == Mascot.State.TALKING and _mascot.moment == moment
	return await wait_until(talking, 8.0)


## Lets him arrive, closes him and waits until he is gone.
func _send_off() -> void:
	assert_true(await _talking())
	_mascot.close()
	Engine.time_scale = 4.0
	var gone: Callable = func() -> bool: return _mascot.state == Mascot.State.AWAY
	assert_true(await wait_until(gone, 6.0))
	Engine.time_scale = 1.0


func _click_bubble() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_mascot._on_bubble_input(click)


## The keys line at the bottom left.
func _help() -> Label:
	for each: Node in _main.hud.find_children("*", "Label", true, false):
		if (each as Label).text == Main.HELP:
			return each
	return null


func _assert_no_button_covered() -> void:
	var covered: Array[Rect2] = _mascot.covered()
	assert_eq(covered.size(), 2, "he and his bubble")
	for each: Node in _main.hud.find_children("*", "Button", true, false):
		var button: Button = each
		if not button.is_visible_in_tree() or _mascot.is_ancestor_of(button):
			continue
		for rect: Rect2 in covered:
			assert_false(rect.intersects(button.get_global_rect()), "covers %s" % button.text)
