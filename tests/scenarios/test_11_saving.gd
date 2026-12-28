extends GutTest
## Spec 04 (#47): the game saves itself every 30 seconds and when it is closed, and the next start
## continues exactly where it was. "Start over" in the settings corner asks first, then resets
## everything.

const PATH: String = "user://test_11_saving.dat"
const RICH: int = 2_000_000_000
## Home right next to the mountain, so that loads are carried within the test (the long road is
## test_09).
const SHORT_ROAD_HOME: float = 90.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")
## Written by the spec 04 game (#77), see the test that loads it.
const SPEC_04_SAVE: String = "res://tests/data/spec04_save.dat"
## Written by the spec 05 game (#98), see the test that loads it.
const SPEC_05_SAVE: String = "res://tests/data/spec05_save.dat"
## Written by the spec 06 game (#124), see the test that loads it.
const SPEC_06_SAVE: String = "res://tests/data/spec06_save.dat"
## Written by the spec 07 game (#148), see the test that loads it.
const SPEC_07_SAVE: String = "res://tests/data/spec07_save.dat"
## Written by the spec 07 game with everything bought (#154), see the test that loads it.
const SPEC_07_FULL_SAVE: String = "res://tests/data/spec07_full_save.dat"
## Written by the spec 08 game (#185), see the test that loads it.
const SPEC_08_SAVE: String = "res://tests/data/spec08_save.dat"
## Written by the spec 08b game.
const SPEC_08B_SAVE: String = "res://tests/data/spec08b_save.dat"


func before_each() -> void:
	SaveFile.erase(PATH)


func after_all() -> void:
	SaveFile.erase(PATH)


func test_a_test_game_never_touches_the_players_save() -> void:
	var main: Main = MAIN.instantiate()
	add_child_autofree(main)
	assert_eq(main.save_path, "")
	assert_false(main.save())


func test_closing_and_starting_continues_exactly_where_it_was() -> void:
	var first: Main = _start()
	first.stock.diamonds += RICH
	for item: Upgrades.Item in [
		Upgrades.Item.SMASHER,
		Upgrades.Item.SMASHER,
		Upgrades.Item.HAULER,
	]:
		assert_true(first.buy(item))
	for id: StringName in [&"big_mallet", &"helmets", &"tents", &"tents", &"press"]:
		assert_true(first.buy_node(id))
	# A big gremlin and a golem: their eras stand (as if built long ago).
	var levels: Dictionary = GearKit.bought(first.upgrades)
	# Level 1 of the pit is dug, level 2 is being dug (spec 06, #89).
	levels.merge({"workshop": 1, "factory": 1, "big_mallet": 1, "level_1": 1})
	GearKit.give(first.upgrades, levels)
	first._show_base()
	assert_true(first.buy(Upgrades.Item.BIG))
	assert_true(first.buy(Upgrades.Item.GOLEM))
	# Two trucks, a level for them, a digger and a catapult.
	for item: Upgrades.Item in [
		Upgrades.Item.TRUCK,
		Upgrades.Item.TRUCK,
		Upgrades.Item.TRUCK_LEVEL,
		Upgrades.Item.DIGGER,
		Upgrades.Item.CATAPULT,
		Upgrades.Item.CATAPULT_LEVEL,
	]:
		assert_true(first.buy(item))
	# Dig a while, until things lie around and a hauler is carrying some.
	var busy: Callable = func() -> bool:
		return first.debris.lying_on(0) >= 2 and _carrying(first) > 0 and first.stock.arrived > 0
	assert_true(await wait_until(busy, 30.0), "the crew never got busy")
	# A truck has something in its bed (besides what it may have loaded by itself). The oldest thing
	# of all may lie in the pit, where a truck cannot reach.
	var oldest: MeshInstance2D = first.debris.oldest_on(0)
	var bed: int = first.trucks[1].carried()
	first.trucks[1].fill(first.debris.take(oldest.position.x, 1.0, 1))
	assert_eq(first.trucks[1].carried(), bed + 1, "one more lies in the bed")
	# A smasher works on level 1, a hauler is on its way down there, and a second ladder goes up.
	first.smashers[2].put_on(1)
	first.haulers[1].goal = 1
	GearKit.add(first.upgrades, &"level_2")
	GearKit.add(first.upgrades, &"ladders")
	first.pit.enter(1)
	first.pit.enter(2)
	first.pit.enter(3)
	first.pit.tick(3.0)
	first.pit.leave(1)
	first.pit.leave(2)
	assert_eq(first.pit.ladders.size(), 2)
	# A lift runs between the ground and level 1, half way down with a load, more waits at level
	# 1's stop, and the bear works on level 1 (spec 06 §5, #90).
	GearKit.add(first.upgrades, &"lift")
	first.lifts.tick(0.0)
	var lift: Lift = first.lifts.all[0]
	lift.build = Pit.Build.UP
	lift.share = 1.0
	lift.stops = 2
	lift.at = 0.5
	lift.target = 1
	var on_lift: Array = []
	# From the top of columns far out, where there is always something to take.
	for column: int in range(950, 955):
		var cell: Vector2i = Vector2i(column, first.mountain.grid.height(column) - 1)
		on_lift.append(first.mountain.copy_of(cell))
		assert_true(first.mountain.remove(cell, true))
	lift.load = on_lift.slice(0, 2)
	first.lifts.drop(1, on_lift.slice(2))
	first.bigs[0].put_on(1)
	# A belt runs home with things on it and more waiting at its start (spec 06 §5, #91).
	GearKit.add(first.upgrades, &"crank_belt")
	GearKit.add(first.upgrades, &"belt")
	first.belts.tick(0.0)
	var belt: Belt = first.belts.all[0]
	belt.build = Pit.Build.UP
	# Home is right of the shaft in this test: the belt is simply laid 400 long.
	belt.left = belt.right - 400.0
	var for_belt: Array = []
	# From the top of columns far out, where there is always something to take.
	for column: int in range(900, 906):
		var top_cell: Vector2i = Vector2i(column, first.mountain.grid.height(column) - 1)
		for_belt.append(first.mountain.copy_of(top_cell))
		assert_true(first.mountain.remove(top_cell, true))
	# Wider belts: things ride in both lanes (spec 07 §6, #118).
	GearKit.add(first.upgrades, &"wide_belts")
	# Flat out, so that both lanes take things at once (a fitted belt would stay narrow for six, #213).
	first.belts.pit.rules = first.belts.pit.rules.duplicate()
	first.belts.pit.rules.belt_fits = false
	first.belts.drop_home(for_belt)
	for i: int in 3:
		first.belts.tick(0.5)
	assert_has(Array(belt.lanes_used()), 1, "something rides in the second lane")
	# The junk pipe has two things on their way up, from level 1 (spec 07 §6, #118).
	GearKit.add(first.upgrades, &"level_belts")
	GearKit.add(first.upgrades, &"junk_pipe")
	for column: int in range(910, 912):
		var top_cell: Vector2i = Vector2i(column, first.mountain.grid.height(column) - 1)
		first.belts.suck_in(first.mountain.copy_of(top_cell), 1, 300.0 if column == 910 else 40.0)
		assert_true(first.mountain.remove(top_cell, true))
	# A tent half put up must come back half put up.
	assert_true(first.buy_node(&"tents"))
	first.upgrades.tree.tick(4.0)
	var going: Array[float] = first.upgrades.tree.progress(&"tents")
	assert_false(going.is_empty())
	# A statue stands, a find waits in the mountain and another one flies loose.
	assert_gt(first.upgrades.statues.add(&"duck"), 0)
	first.shrine.raise(&"duck", 1)
	var grid: MountainGrid = first.mountain.grid
	var column: int = grid.face(0) + 6
	while grid.is_heavy(grid.id_at(Vector2i(column, grid.height(column) - 1))):
		column += 1
	var top: Vector2i = Vector2i(column, grid.height(column) - 1)
	assert_true(first.finds.place(top))
	var waiting_id: int = first.finds.waiting().id
	# The front thing of the lowest row that can be a find (the catapult may have brought a heavy
	# thing down to the foot).
	var face: Vector2i = Vector2i(grid.face(0), 0)
	for row: int in 6:
		face = Vector2i(grid.face(row), row)
		if not grid.is_heavy(grid.id_at(face)) and grid.is_reachable(face):
			break
	assert_true(first.finds.place(face))
	var loose_id: int = grid.id_at(face)
	var flyer: MeshInstance2D = first.mountain.copy_of(face)
	assert_true(first.mountain.remove(face))
	first._on_loose(ThingLook.kind_of(grid, loose_id), flyer)
	first.finds.left = 77.0
	# Everything else new in spec 07 (#124): a cracked big thing, a smasher and the bear carrying
	# at a full face, the shake slider and what the Foreman explained.
	var cracked: int = -1
	for each: int in range(960, 1200):
		var cell: Vector2i = Vector2i(each, grid.height(each) - 1)
		if grid.is_heavy(grid.id_at(cell)):
			cracked = grid.id_at(cell)
			break
	assert_gt(cracked, -1, "a big thing on top somewhere")
	assert_false(grid.crack(cracked, 1))
	for carrier: Carrier in [first.smashers[0], first.bigs[0]]:
		var cell: Vector2i = Vector2i(930, grid.height(930) - 1)
		var held: MeshInstance2D = first.mountain.copy_of(cell)
		assert_true(first.mountain.remove(cell, true))
		carrier.carry_again(held)
	# The fist is half rested (spec 08 §4).
	first.hands.stamina.share = 0.55
	first.mascot.talk.say(ForemanTalk.FIRST_FIND)
	first.zoom_to(0.5)
	first.look_at_point(Vector2(1400, 600))
	var before: Dictionary = first.save_data()
	var mountain_left: int = first.mountain.grid.count()
	var diamonds: int = first.stock.diamonds
	var percent: String = first.percent_label.text
	var loose: int = first.debris.count()
	var carrying: int = _carrying(first)
	var view: Vector2 = first.camera.position
	var spots: Array[float] = []
	for each: Gremlin in _crew(first):
		spots.append(each.position.x)
	# Closing the window saves.
	first.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	remove_child(first)

	var second: Main = _start()
	assert_eq_deep(second.save_data(), before)
	assert_eq(second.mountain.grid.count(), mountain_left)
	assert_eq(second.stock.diamonds, diamonds)
	assert_eq(second.percent_label.text, percent)
	assert_eq(second.smashers.size(), 3)
	assert_eq(second.haulers.size(), 2)
	assert_eq(second.bigs.size(), 1, "the big gremlin is back")
	assert_eq(second.golems.size(), 1, "and the golem")
	assert_eq(second.trucks.size(), 2, "the trucks are back")
	assert_eq(second.diggers.size(), 1, "and the digger")
	assert_eq(second.catapults.size(), 1, "and the catapult")
	assert_eq(second.daredevils.size(), 1, "with its gremlin")
	var level: Upgrades.Item = Upgrades.Item.CATAPULT_LEVEL
	assert_eq(second.upgrades.level(level), first.upgrades.level(level), "and its level")
	assert_eq(second.trucks[1].carried(), bed + 1, "with what was in the bed")
	assert_eq(second.trucks[0].bed(), first.trucks[0].bed(), "and their level")
	assert_almost_eq(second.bigs[0].spread, first.bigs[0].spread, 0.01)
	assert_almost_eq(second.golems[0].spread, first.golems[0].spread, 0.01)
	assert_false(second.golems[0] in second.bonks.gremlins, "still never bonked")
	assert_eq(second.upgrades.tool_level(), 1)
	assert_eq(second.upgrades.helmet_level(), 1)
	assert_eq(second.upgrades.tree.level(&"tents"), 3)
	assert_eq_deep(second.upgrades.tree.progress(&"tents"), going)
	assert_eq(second.camp.tent_count(), 3, "the tents stand again, the last one in scaffolding")
	assert_false(second.camp.sites_being_built().is_empty())
	assert_eq(second.builders.size(), first.builders.size())
	assert_eq(second.camp.press_width(), first.camp.press_width(), "the press is as big as it was")
	assert_eq(second.debris.lying_count(), loose, "what was loose lies where it was")
	assert_eq(_carrying(second), carrying, "the haulers still carry their loads")
	for i: int in spots.size():
		var gremlin: Gremlin = _crew(second)[i]
		assert_eq(gremlin.position.x, spots[i])
	assert_eq(second.pit.levels(), 2, "level 1 is still open")
	assert_eq(second.mountain.grid.shaft_bottom, second.pit.level_row(1), "the shaft is still dug")
	assert_almost_eq(
		second.pit.digging(), first.pit.digging(), 0.0001, "level 2 is still being dug"
	)
	assert_eq(second.pit.ladders.size(), 2, "the second ladder is still going up")
	assert_eq(second.lifts.all.size(), 1, "the lift is back")
	assert_almost_eq(second.lifts.all[0].at, 0.5, 0.0001, "where it was")
	assert_eq(second.lifts.all[0].load.size(), 2, "with its load")
	assert_eq(second.lifts.waiting_at(1), 3, "and what waited at its stop")
	assert_eq(second.bigs[0].level, 1, "the bear is still below")
	assert_eq(second.belts.all.size(), 1, "the belt is back")
	assert_true(second.belts.home_running(), "and runs")
	var on_belt: int = first.belts.all[0].count()
	assert_eq(second.belts.all[0].count(), on_belt, "with what was on it")
	assert_eq(second.belts.all[0].spots(), first.belts.all[0].spots(), "where it was")
	assert_eq(second.belts.all[0].lanes_used(), first.belts.all[0].lanes_used(), "in its lane")
	assert_eq(second.belts.home_pile.size(), 6 - on_belt, "and what waited at its start")
	assert_eq(second.belts.piped.size(), 2, "what shot up the pipe")
	assert_eq(second.belts.piped_at, first.belts.piped_at, "as far up as it was")
	for i: int in first.smashers.size():
		assert_eq(second.smashers[i].level, first.smashers[i].level)
		assert_eq(second.smashers[i].goal, first.smashers[i].goal)
		assert_eq(second.smashers[i].floor_y, second.smashers[i].floor_of(second.smashers[i].level))
	for i: int in first.haulers.size():
		assert_eq(second.haulers[i].level, first.haulers[i].level)
		assert_eq(second.haulers[i].goal, first.haulers[i].goal)
	assert_eq(second.upgrades.statues.level(&"duck"), 1, "the statue still helps")
	assert_eq(second.shrine.level_of(&"duck"), 1, "and stands")
	assert_eq(second.finds.left, 77.0)
	assert_eq(second.finds.spawned, 2)
	var out_there: Array[int] = []
	for out: Finds.Out in second.finds.out_there():
		out_there.append(out.id)
	assert_eq_deep(out_there, [waiting_id, loose_id])
	assert_eq(second.finds.waiting().id, waiting_id, "one still waits in the mountain")
	assert_true(second.mountain.grid.finds.has(loose_id), "the loose one is still a find")
	assert_almost_eq(second.camera.zoom.x, 0.5, 0.0001)
	assert_eq(second.camera.position, view)
	assert_eq(second.mountain.grid.cracks.get(cracked, 0), 1, "the big thing is still cracked")
	assert_eq(second.smashers[0].carried(), first.smashers[0].carried(), "the smasher carries")
	assert_eq(second.bigs[0].carried(), first.bigs[0].carried(), "and the bear")
	assert_eq(second.hands.stamina.share, 0.55, "the fist is as rested as it was")
	assert_true(second.mascot.talk.said.has(ForemanTalk.FIRST_FIND), "the Foreman remembers")
	# And it plays on: the loads arrive and are worth diamonds.
	var arrived: int = second.stock.arrived
	var paid: Callable = func() -> bool: return second.stock.arrived > arrived
	assert_true(await wait_until(paid, 30.0), "the saved loads never arrived")
	assert_gt(second.stock.diamonds, diamonds)


func test_the_game_saves_itself_every_30_seconds() -> void:
	var main: Main = _start()
	var timers: Array[Node] = main.find_children("", "Timer", false, false)
	assert_eq(timers.size(), 1)
	var autosave: Timer = timers[0]
	assert_eq(autosave.wait_time, 30.0)
	assert_false(autosave.is_stopped(), "the autosave clock runs")
	assert_false(FileAccess.file_exists(PATH))
	main.stock.diamonds = 4321
	autosave.timeout.emit()
	assert_eq(SaveFile.read(PATH)["stock"]["diamonds"], 4321)


func test_start_over_asks_first_then_resets_everything() -> void:
	var first: Main = _start()
	var fresh_mountain: int = first.mountain.grid.count()
	first.stock.diamonds += RICH
	assert_true(first.buy(Upgrades.Item.SMASHER))
	assert_true(first.buy_node(&"strong_fist"))
	var dug: Callable = func() -> bool: return first.debris.count() > 0
	assert_true(await wait_until(dug, 20.0), "nothing was dug")
	assert_true(first.save())
	var menu: GameMenu = first.app.menu
	first.app.go_to_title()
	first.app.title.new_game_button.pressed.emit()
	assert_true(menu.question_label.is_visible_in_tree(), "it asks first")
	assert_string_contains(menu.question_label.text, "lost for good")
	assert_true(FileAccess.file_exists(PATH), "asking changes nothing yet")
	menu.no_button.pressed.emit()
	assert_false(menu.question_label.is_visible_in_tree())
	assert_true(FileAccess.file_exists(PATH), "no keeps everything")
	first.app.title.new_game_button.pressed.emit()
	menu.yes_button.pressed.emit()
	assert_false(FileAccess.file_exists(PATH), "the save is gone")
	assert_false(first.save(), "the old game is never saved again")
	remove_child(first)

	var second: Main = _start()
	assert_eq(second.stock.diamonds, 0)
	assert_eq(second.stock.arrived, 0)
	assert_eq(second.mountain.grid.count(), fresh_mountain)
	assert_eq(second.mountain.grid.removed_count, 0)
	assert_eq(second.debris.count(), 0)
	assert_eq(second.smashers.size(), 1)
	assert_eq(second.haulers.size(), 1)
	for item: Upgrades.Item in Upgrades.Item.values():
		assert_eq(second.upgrades.level(item), 0)
	assert_eq_deep(GearKit.bought(second.upgrades), {})


## Spec 05 §12 (#77): a save written by the spec 04 game (before the pixel art; made with its code
## at ca56e08) loads in the pixel game where it was, plays on, and saves and loads again. Spec 06
## §11 (#98): its small mountain becomes the big one with the pit, dug as it was.
func test_a_save_from_spec_04_loads_and_plays_on() -> void:
	var old: Dictionary = SaveFile.read(SPEC_04_SAVE)
	var first: Main = await _old_save_loads(old)
	assert_eq(first.stock.diamonds, old["stock"]["diamonds"])
	assert_eq(first.smashers.size(), 3)
	assert_eq(first.haulers.size(), 3)
	assert_eq(_carrying(first), 6, "the haulers still carry their loads")
	assert_eq(first.bigs.size(), 1, "the bear")
	assert_eq(first.golems.size(), 1, "the golem")
	assert_eq(first.trucks.size(), 1)
	assert_gt(first.trucks[0].carried(), 0, "with its load")
	assert_eq(first.diggers.size(), 1)
	assert_eq(first.catapults.size(), 1)
	assert_eq(first.daredevils.size(), 1)
	assert_eq(first.upgrades.tree.level(&"factory"), 1)
	assert_eq(first.upgrades.statues.level(&"duck"), 1, "the statue still helps")
	assert_eq(first.shrine.level_of(&"duck"), 1, "and stands")
	assert_eq(first.debris.lying_count(), (old["loose"]["ids"] as Array).size())
	assert_almost_eq(first.camera.zoom.x, 0.5, 0.0001, "the view rests on a pixel stop")
	await _plays_on_and_loads_again(first)


## Spec 06 §11 (#98): a save written by the spec 05 game (the pixel game before the pit; made with
## its code at 40766ee, played on from the spec 04 save with more crew and tree, 9,713 things dug)
## loads into the big world: the crew, tree, base, vehicles, statues and diamonds stay, the mountain
## becomes the big one with its pit, and what was removed still counts.
func test_a_save_from_spec_05_loads_into_the_big_world_and_plays_on() -> void:
	var old: Dictionary = SaveFile.read(SPEC_05_SAVE)
	var first: Main = await _old_save_loads(old)
	assert_eq(first.mountain.grid.removed_count, 9713)
	assert_eq(first.smashers.size(), 7)
	assert_eq(first.haulers.size(), 7)
	assert_eq(first.upgrades.tree.level(&"lanterns"), 1, "the tree stays")
	assert_eq(first.upgrades.tree.level(&"sorting_table"), 1)
	assert_eq(first.upgrades.statues.level(&"duck"), 1)
	assert_eq(first.trucks.size(), 1)
	assert_eq(first.pit.shaft_bottom(), 0, "the pit is untouched: no shaft yet")
	await _plays_on_and_loads_again(first)


## Spec 07 §11 (#124): a save written by the spec 06 game (made with its code at e1c1974, played
## on from the spec 05 save for four minutes with the pit open to level 4, 21 smashers, 10
## haulers, 3 bears, 2 lifts and 2 belts; 41,930 things lying around, as nothing stopped the piles
## growing then) loads and plays on. The extra loose things are pressed and count, the piles
## bigger than the new limit are kept and worked down, and what spec 07 added starts as it would
## for an old game.
func test_a_save_from_spec_06_loads_and_plays_on() -> void:
	var old: Dictionary = SaveFile.read(SPEC_06_SAVE)
	assert_false(old.is_empty(), "the spec 06 save can be read")
	assert_false(OldSave.is_old(old), "it already has the big world")
	for key: String in ["settings", "foreman", "pins", "smasher_loads", "big_loads"]:
		assert_false(old.has(key), "spec 06 had no " + key)
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start(false)
	assert_eq(first.mountain.grid.removed_count, old["mountain"]["removed"])
	assert_eq(first.smashers.size(), 21)
	assert_eq(first.haulers.size(), 10)
	assert_eq(first.bigs.size(), 3)
	assert_eq(first.pit.levels(), 5, "the ground and four levels")
	assert_eq(first.lifts.all.size(), 2)
	assert_eq(first.belts.all.size(), 2)
	var tree: Dictionary = old["upgrades"]["tree"]
	for id: String in tree:
		var bought: int = GearKit.bought(first.upgrades).get(id, 0)
		assert_eq(bought, int(tree[id]), "the tree stays, part of it as machines: " + id)
	assert_true(first.upgrades.machines.owns(&"crank"), "the belt brings the new crank belt")
	# The extra loose things went to the press and count; the newest stay, and so do finds.
	var ids: PackedInt32Array = old["loose"]["ids"]
	var kept: int = Debris.press_goal(Main.RULES.most_loose)
	var pressed: int = 0
	for i: int in ids.size() - kept:
		if not first.mountain.grid.finds.has(ids[i]):
			pressed += 1
	assert_eq(first.debris.lying_count(), ids.size() - pressed)
	var arrived: int = int(old["stock"]["arrived"]) + pressed
	assert_eq(first.stock.arrived, arrived, "what was pressed counts")
	assert_gt(first.stock.diamonds, int(old["stock"]["diamonds"]), "and paid")
	assert_almost_eq(first.shake.strength, 1.0, 0.0001, "no settings yet: full shake")
	assert_false(first.save_data().has("pins"), "no pins (spec 08b)")
	# The fullest pile is over the new limit: it is kept and worked down.
	var limit: int = Smasher.pile_limit_of(first.crew, first.upgrades)
	var fullest: int = 0
	for level: int in first.pit.levels():
		if first.debris.loose_on(level) > first.debris.loose_on(fullest):
			fullest = level
	var pile: int = first.debris.loose_on(fullest)
	assert_gt(pile, limit, "a pile bigger than the limit is kept")
	var smaller: Callable = func() -> bool: return first.debris.loose_on(fullest) < pile - 20
	assert_true(await wait_until(smaller, 20.0), "the big pile is worked down")
	assert_true(first.mascot.talk.has_said(ForemanTalk.START), "the start is not explained again")
	assert_eq(first.mascot.state, Mascot.State.AWAY)
	await _plays_on_and_loads_again(first)


## Spec 08 §5 (#148): a save written by the spec 07 game (made with its code at 8e8bca2, played on
## from the spec 06 save with every kind of belt, lift and pipe bought in the tree and Level 6 half
## dug) loads: what was bought in the tree is machine levels now, nothing is lost or given away.
func test_a_save_from_spec_07_has_its_belts_and_lifts_as_machines() -> void:
	var old: Dictionary = SaveFile.read(SPEC_07_SAVE)
	assert_false(old.is_empty(), "the spec 07 save can be read")
	assert_false((old["upgrades"] as Dictionary).has("machines"))
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start(false)
	var now: Dictionary = first.save_data()
	_cracks_as_today(old)
	for key: String in ["mountain", "stock", "finds", "foreman"]:
		assert_eq_deep(now[key], old[key])
	_tree_became_machines(old["upgrades"], now["upgrades"])
	var machines: Machines = first.upgrades.machines
	assert_eq(machines.level(&"shaft"), 6)
	assert_eq(machines.unbuilt(&"shaft"), 1, "the sixth depth is still being dug")
	assert_almost_eq(machines.progress(&"shaft"), _dug_share(old), 0.001, "from where it was")
	assert_eq(machines.bonus(&"belts"), 3.0)
	assert_eq(machines.bonus(&"lifts"), 2.0)
	assert_eq(machines.level(&"depth_belts"), 2)
	assert_eq(machines.level(&"pipe"), 1)
	assert_eq(first.pit.levels(), 6, "the ground and five depths")
	assert_eq(first.belts.all.size(), (old["belts"]["belts"] as Array).size())
	assert_eq(first.lifts.all.size(), (old["lifts"]["lifts"] as Array).size())
	first.upgrades.machines.tick(1000.0)
	assert_eq(first.pit.levels(), 7, "and the builders finish it")
	await _plays_on_and_loads_again(first)


## Spec 08 §8 (#154): a save written by the spec 07 game with **everything** bought (made with its
## code at 8e8bca2, played on from the save above: all 56 nodes of the tree at their last level, the
## vehicles at theirs, more crew, then three minutes of play; a one-off script, not kept) loads with
## nothing lost: every node is still bought, in the tree or as a machine level, the new nodes of
## spec 08 wait to be bought, the fist is rested and the Work page starts counting from now.
func test_a_save_from_spec_07_with_everything_bought_loads_and_plays_on() -> void:
	var old: Dictionary = SaveFile.read(SPEC_07_FULL_SAVE)
	assert_false(old.is_empty(), "the spec 07 save can be read")
	for key: String in ["stamina", "work", "golem_levels", "golem_loads"]:
		assert_false(old.has(key), "spec 07 had no " + key)
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start(false)
	var now: Dictionary = first.save_data()
	_cracks_as_today(old)
	for key: String in ["mountain", "finds", "foreman", "view"]:
		assert_eq_deep(now[key], old[key])
	# A little more lay around than the game keeps: the ones lying longest went to the press.
	var lying: int = (old["loose"]["ids"] as Array).size()
	var pressed: int = lying - Debris.press_goal(Main.RULES.most_loose)
	assert_between(pressed, 1, 500)
	assert_eq(first.debris.lying_count(), lying - pressed)
	var arrived: int = int(old["stock"]["arrived"]) + pressed
	assert_eq(first.stock.arrived, arrived, "what was pressed counts")
	assert_gt(first.stock.diamonds, int(old["stock"]["diamonds"]), "and paid")
	for key: String in ["smashers", "haulers", "bigs", "golems", "trucks", "diggers", "catapults"]:
		assert_eq((now[key] as Array).size(), (old[key] as Array).size(), "the same " + key)
	# The old Quake fist is two nodes since spec 08b: both are there.
	assert_eq(now["upgrades"]["tree"]["small_quake"], 1)
	(now["upgrades"]["tree"] as Dictionary).erase("small_quake")
	_tree_became_machines(old["upgrades"], now["upgrades"])
	var tree: Dictionary = old["upgrades"]["tree"]
	# The spec 07 tree had 56 nodes; the camp, which every game starts with, is not saved.
	assert_eq(tree.size(), 55, "the whole spec 07 tree")
	var bought: Dictionary = GearKit.bought(first.upgrades)
	for id: String in tree:
		assert_eq(bought.get(id, 0), int(tree[id]), "still bought: " + id)
	for id: StringName in [&"deep_breath", &"second_wind", &"power_naps", &"polisher"]:
		assert_eq(first.upgrades.tree.level(id), 0, "new in spec 08, still to buy: " + id)
	var machines: Machines = first.upgrades.machines
	assert_eq(machines.level(&"shaft"), 6)
	assert_eq(machines.unbuilt(&"shaft"), 0, "every bought depth is dug")
	assert_eq(first.pit.levels(), 7, "the ground and six depths")
	assert_eq(first.belts.all.size(), (old["belts"]["belts"] as Array).size())
	assert_eq(first.lifts.all.size(), (old["lifts"]["lifts"] as Array).size())
	assert_true(first.hands.stamina.is_full(), "the fist starts rested")
	assert_eq(first.work.all_total(WorkLog.List.LOOSE), 0, "the Work page counts from now")
	assert_eq(first.work.all_total(WorkLog.List.CARRIED), 0)
	await _plays_on_and_loads_again(first)


## Spec 08b §9 (#185): a save written by the spec 08 game (made with its code at c3e41a2, played on
## from the spec 07 full save with spec 08 nodes and machine levels bought, two golems, raccoons
## pinned to depth 2 and the fist tired; a one-off script, not kept) loads with everything kept.
## The pins are dropped quietly (the Depths tab is gone) and nothing has grown by itself yet.
func test_a_save_from_spec_08_loads_with_everything_kept() -> void:
	var old: Dictionary = SaveFile.read(SPEC_08_SAVE)
	assert_false(old.is_empty(), "the spec 08 save can be read")
	assert_false((old["pins"] as Dictionary).is_empty(), "it has pins")
	assert_false(old.has("growth"), "spec 08 machines did not grow")
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start(false)
	var now: Dictionary = first.save_data()
	assert_false(now.has("pins"), "the pins are dropped")
	var same: Array[String] = ["mountain", "stock", "upgrades", "finds", "stamina", "work"]
	same.append_array(["foreman", "view"])
	# Spec 08b changed two things on the way: big things take 24 hits, and the Quake fist has a
	# first part of its own, given to whoever had bought the whole.
	_cracks_as_today(old)
	assert_eq(now["upgrades"]["tree"]["small_quake"], 1)
	(now["upgrades"]["tree"] as Dictionary).erase("small_quake")
	for key: String in same:
		assert_eq_deep(now[key], old[key])
	for key: String in ["smashers", "haulers", "bigs", "golems", "trucks", "diggers", "catapults"]:
		assert_eq((now[key] as Array).size(), (old[key] as Array).size(), "the same " + key)
	for key: String in ["loads", "smasher_loads", "big_loads", "golem_loads"]:
		assert_eq_deep(now[key], old[key])
	var ids: PackedInt32Array = old["loose"]["ids"]
	assert_eq(first.debris.lying_count(), ids.size(), "everything loose still lies there")
	for key: String in ["lifts", "belts"]:
		var machines: Array = old[key][key]
		assert_eq((now[key][key] as Array).size(), machines.size(), "the same " + key)
	assert_eq(first.upgrades.tree.level(&"deep_breath"), 1)
	assert_almost_eq(first.hands.stamina.share, 0.4, 0.0001, "the fist is as tired")
	await _plays_on_and_loads_again(first)


## How much of the depth in an old save's "building" list is dug.
func _dug_share(old: Dictionary) -> float:
	var job: Array = old["upgrades"]["building"][0]
	assert_eq(job[0], "level_6")
	var machines: Machines = Upgrades.new(Main.SHOP, Main.TREE).machines
	return 1.0 - float(job[1]) / machines.step_named(&"depth_6").build_seconds


## Before spec 08b a big thing took 12 hits: the cracks of `old`'s mountain counted as today (#181).
func _cracks_as_today(old: Dictionary) -> void:
	var mountain: Dictionary = old["mountain"]
	var hits: PackedInt32Array = mountain["crack_hits"]
	for i: int in hits.size():
		hits[i] = hits[i] * Main.RULES.heavy_hits / 12
	mountain["crack_hits"] = hits
	mountain["heavy_hits"] = Main.RULES.heavy_hits


## The saved upgrades are the same, but the nodes that moved to the Machines menu (#148) are
## levels of machines: as many as there were in the tree.
func _tree_became_machines(old: Dictionary, now: Dictionary) -> void:
	var upgrades: Dictionary = now.duplicate(true)
	var bought: Array = upgrades["machines"]["bought"]
	upgrades.erase("machines")
	upgrades.erase("building")
	var wanted: Dictionary = old.duplicate(true)
	wanted.erase("building")
	# A save from before the NEW marks (#151) has nothing new.
	assert_true((upgrades["tree_new"] as PackedStringArray).is_empty())
	upgrades.erase("tree_new")
	var moved: int = 0
	for node: StringName in Machines.OLD_NODES:
		moved += int(wanted["tree"].get(String(node), 0))
		wanted["tree"].erase(String(node))
	assert_eq_deep(upgrades, wanted)
	assert_eq(bought.size(), moved, "no level of the pit is lost")


## Loads `old`, a save from before the pit, and checks what every such save keeps.
func _old_save_loads(old: Dictionary) -> Main:
	assert_false(old.is_empty(), "the old save can be read")
	assert_true(OldSave.is_old(old))
	# A copy: the game writes to its save when it closes.
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start(false)
	var grid: MountainGrid = first.mountain.grid
	var now: Dictionary = first.save_data()
	# Spec 07 §4 (#113): more loose things than the game keeps are pressed while it loads.
	var loose: PackedInt32Array = old["loose"]["ids"]
	var kept: int = mini(loose.size(), Debris.press_goal(Main.RULES.most_loose))
	var pressed: int = loose.size() - kept
	var arrived: int = old["stock"]["arrived"] + pressed
	assert_eq(first.stock.arrived, arrived, "what was pressed counts")
	assert_gte(first.stock.diamonds, int(old["stock"]["diamonds"]), "and pays")
	var with_ids: Array[String] = ["loose", "loads", "truck_loads", "digger_loads"]
	for key: String in old:
		if key not in ["version", "mountain", "stock", "upgrades"] and key not in with_ids:
			assert_eq_deep(now.get(key), old[key])
	_tree_became_machines(old["upgrades"], now["upgrades"])
	var removed: int = old["mountain"]["removed"]
	assert_eq(grid.removed_count, removed, "what was removed still counts")
	assert_eq(grid.count(), grid.total - removed, "the big mountain without what was dug")
	# Plus the few things where the old front first stood a little taller than the big one.
	var extra: int = grid.total - MountainGrid.new(Main.RULES).total
	assert_between(extra, 1, 1000, "the counter counts against the big mountain")
	var heights: PackedInt32Array = old["mountain"]["heights"]
	for column: int in range(-Main.RULES.apron, 30):
		assert_eq(grid.height(column), heights[column + Main.RULES.apron], "dug as it was")
	for column: int in [0, 200, 1000]:
		assert_eq(grid.id_at(Vector2i(column, grid.floor_row(column))), column, "the pit under it")
	var share: String = Percent.text(arrived, grid.total)
	assert_eq(first.percent_label.text, "Mountain removed: " + share)
	var kinds: PackedStringArray = old["mountain"]["find_kinds"]
	assert_eq(grid.finds.size(), kinds.size(), "the waiting find still waits")
	for kind: String in kinds:
		assert_has(grid.finds.values(), StringName(kind))
	assert_eq(first.debris.lying_count(), kept)
	var carried: int = 0
	for each: PackedInt32Array in old["loads"]:
		carried += each.size()
	assert_eq(_carrying(first), carried, "the haulers still carry their loads")
	return first


## The crew of a loaded game works on (digs, or carries a pile over its limit down first, spec 07
## §11), and what it then saves loads again just the same.
func _plays_on_and_loads_again(first: Main) -> void:
	var removed: int = first.mountain.grid.removed_count
	var taken: int = first.debris.carried
	var works: Callable = func() -> bool:
		return first.mountain.grid.removed_count > removed or first.debris.carried > taken
	assert_true(await wait_until(works, 10.0), "the crew never worked on")
	var before: Dictionary = first.save_data()
	first.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	remove_child(first)
	var second: Main = _start(false)
	assert_eq_deep(second.save_data(), before)


## A game that saves to the test's own file; with `short_road` its home is next to the mountain.
func _start(short_road: bool = true) -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	main.crew = Main.CREW.duplicate()
	if short_road:
		main.crew.home_x = SHORT_ROAD_HOME
		main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(main)
	main.bonks.rules = Main.CREW.duplicate()
	main.bonks.rules.bonk_chance = 0.0
	return main


func _carrying(main: Main) -> int:
	var total: int = 0
	for each: Hauler in main.haulers:
		total += each.carried()
	return total


## Every hired gremlin, in the order they are saved.
func _crew(main: Main) -> Array[Gremlin]:
	var all: Array[Gremlin] = []
	all.append_array(main.smashers)
	all.append_array(main.haulers)
	all.append_array(main.bigs)
	all.append_array(main.golems)
	return all


## Spec 08c §9 (#217): a save written by the spec 08b game (made with its code at a85e1b7, played on
## from the spec 08 save with 8 more haulers and smashers and four machine levels; a one-off script,
## not kept) loads with crew, tree, machines and money kept. Hires cost today's prices, and the belts
## run for the crew.
func test_a_save_from_spec_08b_loads_with_everything_kept_at_todays_prices() -> void:
	var old: Dictionary = SaveFile.read(SPEC_08B_SAVE)
	assert_false(old.is_empty(), "the spec 08b save can be read")
	assert_true(SaveFile.write(PATH, old))
	var first: Main = _start(false)
	var now: Dictionary = first.save_data()
	for key: String in ["mountain", "stock", "upgrades", "finds", "foreman", "view", "growth"]:
		assert_eq_deep(now[key], old[key])
	for key: String in ["smashers", "haulers", "bigs", "golems", "trucks", "diggers", "catapults"]:
		assert_eq((now[key] as Array).size(), (old[key] as Array).size(), "the same " + key)
	var hired: int = first.upgrades.level(Upgrades.Item.HAULER)
	assert_eq(
		first.upgrades.price(Upgrades.Item.HAULER),
		first.upgrades._hire_price(Upgrades.Item.HAULER, hired),
		"one raccoon, at today's price"
	)
	assert_gt(first.belts.all.size(), 0)
	var carried: Callable = func() -> bool: return first.stock.arrived > old["stock"]["arrived"]
	assert_true(await wait_until(carried, 60.0), "nothing came home")
	await _plays_on_and_loads_again(first)
