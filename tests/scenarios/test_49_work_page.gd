extends GutTest
## Spec 08 §4 (#144): the Work page, a tab in the Crew menu. It shows who really did what, in two
## lists, knocked loose and carried: how many there are, the total, the last minute and per head,
## with the best per head marked. "Knocked loose" adds up to what really came loose, and the totals
## are saved.

const PATH: String = "user://test_49_work_page.dat"
const RICH: int = 2_000_000_000
## Home right next to the mountain, as in the other tests about buying (the long road is test_09).
const SHORT_ROAD_HOME: float = -300.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")
## Written by the spec 06 game, long before the Work page (see test_11_saving).
const OLD_SAVE: String = "res://tests/data/spec06_save.dat"
const LOOSE: WorkLog.List = WorkLog.List.LOOSE
const CARRIED: WorkLog.List = WorkLog.List.CARRIED

var _main: Main
var _work: WorkLog


func before_each() -> void:
	seed(144)
	SaveFile.erase(PATH)
	_main = _start()
	_work = _main.work
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_knocked_loose_is_what_really_came_loose_whoever_did_it() -> void:
	_stand({"workshop": 1, "factory": 1, "big_mallet": 1})
	for item: Upgrades.Item in [
		Upgrades.Item.BIG, Upgrades.Item.GOLEM, Upgrades.Item.CATAPULT, Upgrades.Item.HAULER
	]:
		assert_true(_main.buy(item))
	_main.bigs[0].position.x = 0.0
	_main.golems[0].position.x = 0.0
	_main.catapults[0].position.x = _main.catapults[0].stand_x()
	var grid: MountainGrid = _main.mountain.grid
	# Your fist is busy, and you click a find out of the mountain.
	_main.hands.press(grid.centre(Vector2i(grid.face(3), 3)))
	var at: Vector2i = Vector2i(grid.face(0) + 30, grid.height(grid.face(0) + 30) - 1)
	while not _main.finds.place(at):
		at = Vector2i(at.x + 1, grid.height(at.x + 1) - 1)
	var before: int = _work.total(LOOSE, &"fist")
	assert_true(_main.finds.send_home(_main.finds.waiting()))
	assert_eq(_work.total(LOOSE, &"fist"), before + 1, "a clicked find is your work")
	Engine.time_scale = 3.0
	var wrong: Array[int] = [0]
	var watch: Callable = func() -> void:
		wrong[0] += int(_work.all_total(LOOSE) != grid.removed_count)
	get_tree().process_frame.connect(watch)
	var all_worked: Callable = func() -> bool:
		return WorkLog.LOOSE_KINDS.keys().all(
			func(kind: StringName) -> bool:
				return WorkLog.is_side_job(LOOSE, kind) or _work.total(LOOSE, kind) > 1
		)
	assert_true(await wait_until(all_worked, 60.0), "everyone knocked something loose")
	get_tree().process_frame.disconnect(watch)
	assert_eq(wrong[0], 0, "the page adds up to what came loose at every moment")
	assert_eq(_work.all_total(LOOSE), grid.removed_count)
	assert_gt(grid.removed_count, 30)


func test_the_work_tab_shows_a_row_for_everyone_and_marks_the_best_per_head() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var tab: Button = _main.menus.crew_tab_buttons[&"work"]
	var table: WorkTable = _main.menus.work_table
	assert_false(table.visible, "the menu opens on the cards")
	await _press(tab)
	assert_true(table.is_visible_in_tree(), "the Work page shows")
	assert_false(_main.menus.crew_cards_row.visible)
	assert_eq(_rows(LOOSE), [&"smasher", &"fist"], "only who is there yet")
	assert_eq(_rows(CARRIED), [&"hauler"])
	# Golems, trucks and the like come with their eras. What each did is made up here.
	for worker: Gremlin in _main.everyone():
		worker.process_mode = Node.PROCESS_MODE_DISABLED
	_stand({"workshop": 1, "factory": 1, "big_mallet": 1, "tents": 3})
	for i: int in 3:
		assert_true(_main.buy(Upgrades.Item.SMASHER))
	assert_true(_main.buy(Upgrades.Item.GOLEM))
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	for worker: Gremlin in _main.everyone():
		worker.process_mode = Node.PROCESS_MODE_DISABLED
	_work.load_save({"loose": {"smasher": 100_000, "golem": 20_000}})
	_work.add(LOOSE, &"smasher", 120)
	_work.add(LOOSE, &"golem", 133)
	_work.add(LOOSE, &"fist", 14)
	_main.menus.refresh()
	assert_eq(_rows(LOOSE), [&"smasher", &"golem", &"fist"])
	assert_eq(_rows(CARRIED), [&"hauler", &"truck"], "no empty row for a smasher")
	assert_eq(_texts(LOOSE, &"smasher"), ["Smashers", "4", "100,120", "120", "30", ""])
	var best: Array[String] = ["Junk golems", "1", "20,133", "133", "133", WorkTable.BEST]
	assert_eq(_texts(LOOSE, &"golem"), best, "the best per head")
	assert_eq(_texts(LOOSE, &"fist"), ["Your fist", "-", "14", "14", "-", ""])
	assert_eq(_texts(LOOSE, WorkTable.ALL).slice(2, 4), ["120,267", "267"], "all together")
	assert_eq(_texts(CARRIED, &"hauler"), ["Haulers", "1", "0", "0", "0.0", ""])
	_work.add(CARRIED, &"smasher", 5)
	_main.menus.refresh()
	assert_has(_rows(CARRIED), &"smasher", "once it carried something")
	_work.add(LOOSE, &"hauler", 2)
	_main.menus.refresh()
	assert_has(_rows(LOOSE), &"hauler", "once it dug something loose")
	# The page stays inside the window, with a row for everyone there can be.
	for list: WorkLog.List in WorkTable.TITLES:
		for kind: StringName in WorkLog.kinds_in(list):
			_work.add(list, kind, 2_000_000)
			assert_true(PixelFont.can_write(WorkLog.kinds_in(list)[kind]))
	assert_true(PixelFont.can_write(WorkTable.HELP + WorkTable.BEST))
	_main.menus.refresh()
	await wait_process_frames(2)
	assert_eq(_rows(CARRIED).size(), WorkLog.CARRIED_KINDS.size())
	assert_eq(_main.menus.window.size, Menus.WINDOW.size, "it fits the window")


func test_who_carried_what_is_counted_where_they_set_it_down() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_stand(
		{
			"workshop": 1,
			"factory": 1,
			"big_mallet": 1,
			"level_1": 1,
			"ladders": 1,
			"lift": 1,
			"crank_belt": 1,
			"belt": 1
		}
	)
	var pile: int = 12
	var foot: Vector2 = _main.mountain.grid.centre(Vector2i(_main.mountain.grid.face(0), 0))
	_main.mountain.loosen(foot, 400.0, pile, _main._on_loose, false)
	# A truck takes some home; a digger with no truck tips its bucket onto the belt or the press.
	assert_true(_main.buy(Upgrades.Item.TRUCK))
	var truck: Truck = _main.trucks[0]
	truck.position.x = truck.front_x() - 200.0
	Engine.time_scale = 4.0
	var hauled: Callable = func() -> bool: return _work.total(CARRIED, &"truck") > 0
	assert_true(await wait_until(hauled, 40.0), "the truck brought nothing home")
	assert_eq(_work.total(CARRIED, &"truck"), _main.stock.arrived, "all that came home was its")
	truck.process_mode = Node.PROCESS_MODE_DISABLED
	truck.state = Truck.State.HOME
	_main.mountain.loosen(foot, 400.0, pile, _main._on_loose, false)
	assert_true(_main.buy(Upgrades.Item.DIGGER))
	_main.diggers[0].position.x = foot.x - 500.0
	var scooped: Callable = func() -> bool: return _work.total(CARRIED, &"digger") > 0
	assert_true(await wait_until(scooped, 40.0), "the digger tipped nothing out")
	_main.diggers[0].process_mode = Node.PROCESS_MODE_DISABLED
	# Three things at Level 1's stop: the lift brings them up, the belt brings them home.
	var runs: Callable = func() -> bool:
		return _main.belts.home_running() and _main.lifts.reaches(1)
	assert_true(await wait_until(runs, 40.0), "the lift and the belt never ran")
	var on_belt: int = _work.total(CARRIED, &"belt") + _on_belts()
	_main.lifts.drop(1, [_thing(), _thing(), _thing()])
	var home: Callable = func() -> bool: return _work.total(CARRIED, &"belt") == on_belt + 3
	assert_true(await wait_until(home, 40.0), "they never rode home")
	assert_eq(_work.total(CARRIED, &"lift"), 3)
	assert_eq(_work.total(CARRIED, &"hauler"), 0, "the hauler stood still")


func test_a_hauler_gets_credit_for_what_it_brings_home_not_for_what_it_drops() -> void:
	# It only carries here: nothing new comes loose.
	_main.hauler.mountain = null
	_main.hauler.state = Hauler.State.IDLE
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var foot: Vector2 = _main.mountain.grid.centre(Vector2i(_main.mountain.grid.face(0), 0))
	_main.mountain.loosen(foot, 400.0, 6, _main._on_loose, false)
	var loaded: Callable = func() -> bool: return _main.hauler.carried() > 0
	assert_true(await wait_until(loaded, 15.0), "it never picked anything up")
	_main.hauler.bonk(0.5, 1.0)
	assert_eq(_work.total(CARRIED, &"hauler"), 0, "a dropped load is no work done")
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived == 6
	assert_true(await wait_until(home, 60.0), "it never brought them all home")
	assert_eq(_work.total(CARRIED, &"hauler"), 6, "each thing once")


func test_the_totals_are_saved() -> void:
	Engine.time_scale = 4.0
	var busy: Callable = func() -> bool:
		return _work.total(LOOSE, &"smasher") > 3 and _work.total(CARRIED, &"hauler") > 0
	assert_true(await wait_until(busy, 40.0), "the crew never got busy")
	var before: Dictionary = _work.to_save()
	assert_true(_main.save())
	remove_child(_main)
	var second: Main = _start()
	assert_eq_deep(second.work.to_save(), before)
	assert_eq(second.work.last_minute(LOOSE, &"smasher"), 0, "the last minute starts again")


func test_a_save_from_before_the_work_page_starts_counting_from_now() -> void:
	remove_child(_main)
	var old: Dictionary = SaveFile.read(OLD_SAVE)
	assert_false(old.is_empty())
	assert_true(SaveFile.write(PATH, old))
	var second: Main = _start()
	var removed: int = second.mountain.grid.removed_count
	assert_gt(removed, 0)
	assert_eq(second.work.all_total(LOOSE), 0)
	Engine.time_scale = 3.0
	var digs: Callable = func() -> bool: return second.mountain.grid.removed_count > removed + 5
	second.hands.press(second.mountain.grid.centre(Vector2i(second.mountain.grid.face(3), 3)))
	assert_true(await wait_until(digs, 20.0), "nothing came loose")
	assert_eq(second.work.all_total(LOOSE), second.mountain.grid.removed_count - removed)


func _start() -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	main.crew = Main.CREW.duplicate()
	# The stomp as this test was written: balance makes it rarer and narrower (#215).
	main.crew.stomp_seconds = 2.4
	main.crew.stomp_columns = 10.0
	main.crew.home_x = SHORT_ROAD_HOME
	main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(main)
	main.bonks.rules = Main.CREW.duplicate()
	main.bonks.rules.bonk_chance = 0.0
	main.stock.diamonds = maxi(main.stock.diamonds, RICH)
	# Quick builders, so that a test does not wait for a lift or a belt.
	var rules: PitRules = Main.PIT.duplicate()
	rules.lift_build_seconds = 1.0
	rules.stop_build_seconds = 1.0
	rules.belt_lay_speed = 600.0
	main.pit.rules = rules
	main.spread_left = 1e9
	return main


## These tree nodes stand, as if bought long ago.
func _stand(levels: Dictionary) -> void:
	GearKit.give(_main.upgrades, levels)
	_main._show_base()
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()


## The kinds whose row shows in a list, from the top.
func _rows(list: WorkLog.List) -> Array[StringName]:
	var shown: Array[StringName] = []
	for kind: StringName in WorkLog.kinds_in(list):
		if _main.menus.work_table.row(list, kind)[0].visible:
			shown.append(kind)
	return shown


func _texts(list: WorkLog.List, kind: StringName) -> Array[String]:
	var texts: Array[String] = []
	for cell: Label in _main.menus.work_table.row(list, kind):
		texts.append(cell.text)
	return texts


func _on_belts() -> int:
	var count: int = _main.belts.home_pile.size()
	for belt: Belt in _main.belts.all:
		count += belt.count()
	return count


## A thing out of the mountain, in nobody's hands.
func _thing() -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var column: int = 900
	var cell: Vector2i = Vector2i(column, grid.height(column) - 1)
	while grid.is_heavy(grid.id_at(cell)):
		column += 1
		cell = Vector2i(column, grid.height(column) - 1)
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	node.set_meta(Debris.KIND, ThingLook.kind_of(grid, grid.id_at(cell)).id)
	assert_true(_main.mountain.remove(cell, true))
	return node


## Presses a button that shows (GUT's own output covers part of the screen in a test run).
func _press(button: Button) -> void:
	assert_true(button.is_visible_in_tree(), "%s shows" % button.text)
	button.pressed.emit()
	await wait_process_frames(2)
