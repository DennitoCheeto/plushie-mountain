extends GutTest
## Spec 08 §5 (#148): the Machines menu. A card each for the shaft, the lift, the belts, the pipe and
## the vehicles says what it does now and next and what that costs; clicking a machine in the yard
## opens its card; the places in the pit are called Depth 1, Depth 2 and so on.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 100_000_000
const SHORT_ROAD_HOME: float = -1500.0

var _main: Main
var _page: MachinesPage


func before_each() -> void:
	_gut_layer(false)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	_page = _main.menus.machines_page
	await wait_physics_frames(2)


func after_each() -> void:
	_gut_layer(true)


func test_there_is_a_card_for_every_machine_and_vehicle_and_all_fit_the_window() -> void:
	_main.stock.diamonds = RICH
	_everything()
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(3)
	var wanted: Array[StringName] = [
		&"shaft",
		&"lift",
		&"belt",
		&"depth_belts",
		&"pipe",
		&"cart",
		&"truck",
		&"catapult",
		&"digger"
	]
	assert_eq(_page.cards.keys(), wanted)
	var inside: Rect2 = _page.get_global_rect().grow(0.5)
	for id: StringName in wanted:
		var card: MachineCard = _page.cards[id]
		assert_true(
			inside.encloses(card.get_global_rect()), "%s: %s" % [id, card.get_global_rect()]
		)
		for other: StringName in wanted:
			if other != id:
				var theirs: Rect2 = _page.cards[other].get_global_rect()
				assert_false(card.get_global_rect().intersects(theirs), "%s, %s" % [id, other])
		for part: Control in [card.picture, card.name_label, card.buy_button]:
			assert_true(card.get_global_rect().encloses(part.get_global_rect()), id)


func test_a_card_shows_what_it_does_now_next_and_the_price_and_its_button_buys_it() -> void:
	_main.stock.diamonds = 49
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(2)
	var shaft: MachineCard = _page.cards[&"shaft"]
	assert_eq(shaft.count_label.text, "Level 0")
	assert_string_contains(shaft.next_label.text, "Depth 1")
	assert_string_contains(shaft.buy_button.text, "50")
	assert_true(shaft.buy_button.disabled, "one diamond short")
	assert_string_contains(shaft.wait_label.text, "Affordable")
	var lift: MachineCard = _page.cards[&"lift"]
	assert_false(lift.picture.lit, "dark until there is a shaft")
	assert_eq(lift.wait_label.text, "Needs Shaft, level 1")
	assert_eq(_page.cards[&"cart"].wait_label.text, "Opens in era 2: Garage")
	_main.stock.diamonds = 50
	_main.menus.refresh()
	assert_eq(_main.menus.bar_badges[Menus.Page.MACHINES].text, "1", "one can be bought")
	assert_false(shaft.buy_button.disabled)
	shaft.buy_button.pressed.emit()
	assert_eq(_main.upgrades.machines.level(&"shaft"), 1)
	assert_eq(_main.stock.diamonds, 0)
	assert_string_contains(shaft.count_label.text, "Level 1 · the builders need")
	_main.upgrades.machines.tick(1000.0)
	_main.menus.refresh()
	assert_eq(shaft.count_label.text, "Level 1")
	assert_eq(shaft.line_label.text, "Now: open down to Depth 1")
	assert_string_contains(shaft.next_label.text, "Depth 2")
	assert_string_contains(_main.note_label.text, "Depth 1 is open!")
	assert_true(lift.picture.lit, "the shaft opened it")


func test_a_level_of_a_later_era_says_so_and_the_last_level_is_the_end() -> void:
	_main.stock.diamonds = RICH
	GearKit.give(_main.upgrades, {"level_1": 1, "level_2": 1})
	_main.menus.open(Menus.Page.MACHINES)
	var shaft: MachineCard = _page.cards[&"shaft"]
	assert_true(shaft.buy_button.disabled)
	assert_eq(shaft.wait_label.text, "Opens in era 2: Garage")
	assert_true(shaft.picture.lit)
	_everything()
	_main.menus.refresh()
	assert_true(shaft.buy_button.disabled)
	assert_eq(shaft.buy_button.text, "Every level bought")
	assert_false(shaft.next_label.visible)


func test_every_level_of_every_machine_changes_what_the_player_sees() -> void:
	_main.stock.diamonds = RICH
	GearKit.give(_main.upgrades, {"workshop": 1, "factory": 1})
	var machines: Machines = _main.upgrades.machines
	while not machines.next_ids().is_empty():
		var id: StringName = machines.next_ids()[0]
		var before: Dictionary = _seen()
		assert_true(_main.yard.level_up(id), id)
		machines.tick(1000.0)
		assert_ne(_seen(), before, "%s level %d changed nothing" % [id, machines.level(id)])


func test_clicking_a_machine_in_the_yard_opens_its_card() -> void:
	_main.stock.diamonds = RICH
	_everything()
	_main.upgrades.machines.tick(0.0)
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	_main.lifts.tick(0.0)
	for lift: Lift in _main.lifts.all:
		lift.build = Pit.Build.UP
		lift.share = 1.0
		lift.stops = _main.pit.levels()
	_main.belts.tick(0.0)
	for belt: Belt in _main.belts.all:
		belt.build = Pit.Build.UP
		belt.left = _main.belts.press_x
	var along: Belt = Belt.new()
	along.level = 2
	along.left = _main.belts.level_left(2)
	along.right = along.left + 600.0
	along.build = Pit.Build.UP
	_main.belts.all.append(along)
	for item: Upgrades.Item in [Upgrades.Item.TRUCK, Upgrades.Item.DIGGER, Upgrades.Item.CATAPULT]:
		assert_true(_main.buy(item))
	_main.trucks[0].position.x = -700.0
	_main.diggers[0].position.x = -400.0
	_main.catapults[0].position.x = -1100.0
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var pit: Pit = _main.pit
	var path: PackedVector2Array = _main.belts.pipe_path()
	var band: float = _main.conveyors.band_y(_main.belts.all[2])
	var spots: Dictionary[StringName, Vector2] = {
		&"truck": _main.trucks[0].position + Vector2(0, -60),
		&"digger": _main.diggers[0].position + Vector2(0, -60),
		&"catapult": _main.catapults[0].position + Vector2(0, -60),
		&"belt": Vector2(-1300.0, band),
		&"depth_belts": Vector2(along.right - 200.0, _main.conveyors.band_y(along)),
		&"pipe": (path[2] + path[3]) / 2.0,
		&"lift": Vector2(_main.lifts.middle(1), pit.level_y(3) + 30.0),
		&"shaft": Vector2(pit.shaft_left() + 6.0, pit.level_y(0) - 100.0),
	}
	for id: StringName in spots:
		assert_eq(_main.yard.machine_at(spots[id]), id, "under the pointer")
		_main.menus.close()
		_click(spots[id])
		assert_eq(_main.menus.page, Menus.Page.MACHINES, "a click on the %s" % id)
		for card: StringName in _page.cards:
			assert_eq(_page.cards[card].picked, card == id, "%s: the card of %s" % [id, card])
	_main.menus.close()
	_click(Vector2(-900.0, pit.level_y(0) - 700.0))
	assert_false(_main.menus.is_open(), "the sky is no machine")


func test_a_punch_beside_a_machine_stays_a_punch() -> void:
	GearKit.give(_main.upgrades, {"level_1": 1})
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	_main.pit.tick(0.0)
	var grid: MountainGrid = _main.mountain.grid
	var at: Vector2 = grid.centre(Vector2i(grid.face(0), 0))
	# At the very edge of the shaft, the first things of the mountain within the fist's reach.
	var edge: Vector2 = Vector2(_main.pit.shaft_right() - 4.0, at.y)
	assert_eq(_main.yard.machine_at(edge), &"shaft")
	assert_ne(_main.mountain.aim(edge, _main.hands.radius()), Mountain.NONE)
	_click(edge)
	assert_false(_main.menus.is_open(), "no menu jumps up while digging")
	assert_true(_main.hands.holding, "the fist works")


func test_the_places_in_the_pit_are_called_depths() -> void:
	GearKit.give(_main.upgrades, {"workshop": 1, "level_1": 1, "level_2": 1})
	_main.menus.open(Menus.Page.CREW)
	var tab: Button = _main.menus.crew_tab_buttons[&"depths"]
	assert_true(tab.visible)
	assert_eq(tab.text, "Depths")
	_main.menus.show_crew_tab(&"depths")
	await wait_process_frames(1)
	var texts: PackedStringArray = []
	for label: Node in _main.menus.pin_table.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	assert_has(texts, "Depth 1")
	assert_has(texts, "Depth 2")
	texts.append_array(WorkLog.kinds_in(WorkLog.List.CARRIED).values())
	for moment: StringName in ForemanTalk.LINES:
		texts.append_array(ForemanTalk.lines(moment))
	for depth: int in [1, 2]:
		texts.append_array(ForemanTalk.lines(ForemanTalk.level_moment(depth)))
	for node: SkillNode in Main.TREE.nodes:
		texts.append_array([node.title, node.hint, node.opens])
	for machine: Machine in Upgrades.MACHINES.machines:
		texts.append_array([machine.title, machine.line])
		for step: MachineStep in machine.steps:
			texts.append_array([step.title, step.opens, MachineText.value(step)])
	for text: String in texts:
		assert_false("level" in text.to_lower(), "only upgrades have levels: " + text)


func _everything() -> void:
	var all: Dictionary = {"workshop": 1, "factory": 1}
	for node: StringName in Machines.OLD_NODES:
		all[String(node)] = Machines.OLD_NODES[node].size()
	GearKit.give(_main.upgrades, all)
	# And every level that never was a node of the tree.
	var bought: Array = []
	for machine: Machine in _main.upgrades.machines.rules.machines:
		for step: MachineStep in machine.steps:
			bought.append(String(step.id))
	_main.upgrades.machines.load_save({"bought": bought, "building": []})
	_main.upgrades.changed.emit()


## What the player can see of the pit's machines.
func _seen() -> Dictionary:
	return {
		"depths": _main.pit.levels(),
		"ladders": _main.pit.most_ladders(),
		"climb": _main.pit.climb_speed(),
		"lifts": _main.lifts.most(),
		"lift load": _main.lifts.load_limit(),
		"lift speed": _main.lifts.speed(),
		"belts": _main.belts.most(),
		"belt speed": _main.belts.per_second(),
		"belts along depths": _main.belts.along_levels(),
		"belt reach": _main.belts.reach(),
		"pipe": _main.belts.pipe_rate(),
	}


func _click(world: Vector2) -> void:
	_main.look_at_point(world)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = _main.to_screen(world)
	click.pressed = true
	_main._unhandled_input(click)


func _gut_layer(shown: bool) -> void:
	var layer: CanvasLayer = get_tree().root.get_node_or_null(^"GutRunner/GutLayer")
	if layer != null:
		layer.visible = shown
