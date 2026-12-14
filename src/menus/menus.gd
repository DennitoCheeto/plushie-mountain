class_name Menus
extends Control
## The menus, Crew (C), Skill tree (T) and Vehicles (V), opened with buttons in the top right
## corner or their keys, and the statue list (M, or a click on the museum or the statue counter).
## One is open at a time; the game keeps running behind it. A red badge on a button says how many
## things can be bought in its menu right now (spec 05 §9).

## The player wants to buy this in the Crew or Vehicles menu.
signal item_chosen(item: Upgrades.Item)
## The player clicked this skill tree node.
signal node_chosen(id: StringName)
## The player sends one raccoon of this kind away (spec 07 §10).
signal sent_away(item: Upgrades.Item)
## The player pins one more (`by` 1) or one less (-1) of `kind` to `level`.
signal pin_changed(kind: StringName, level: int, by: int)

enum Page { NONE, CREW, TREE, VEHICLES, STATUES }

const KEYS: Dictionary[Key, Page] = {
	KEY_C: Page.CREW, KEY_T: Page.TREE, KEY_V: Page.VEHICLES, KEY_M: Page.STATUES
}
const TITLES: Dictionary[Page, String] = {
	Page.CREW: "Crew",
	Page.TREE: "Skill tree",
	Page.VEHICLES: "Vehicles",
	Page.STATUES: "Statues at the museum",
}
const KEY_NAMES: Dictionary[Page, String] = {
	Page.CREW: "C", Page.TREE: "T", Page.VEHICLES: "V", Page.STATUES: "M"
}
## The buttons' names and icons.
const BAR_NAMES: Dictionary[Page, String] = {
	Page.CREW: "Crew", Page.TREE: "Tree", Page.VEHICLES: "Vehicles"
}
const ICONS: Dictionary[Page, StringName] = {
	Page.CREW: &"crew", Page.TREE: &"tree", Page.VEHICLES: &"vehicles"
}
## The crew cards and what each one hires.
const CREW_ITEMS: Dictionary[StringName, Upgrades.Item] = {
	&"smasher": Upgrades.Item.SMASHER,
	&"hauler": Upgrades.Item.HAULER,
	&"big_gremlin": Upgrades.Item.BIG,
	&"golem": Upgrades.Item.GOLEM,
}
## Where more room comes from in each era.
## The vehicle cards: what buying one more buys, and what its level button buys.
const VEHICLE_ITEMS: Dictionary[StringName, Upgrades.Item] = {
	&"cart": Upgrades.Item.CART,
	&"truck": Upgrades.Item.TRUCK,
	&"catapult": Upgrades.Item.CATAPULT,
	&"digger": Upgrades.Item.DIGGER,
}
const VEHICLE_LEVELS: Dictionary[StringName, Upgrades.Item] = {
	&"truck": Upgrades.Item.TRUCK_LEVEL,
	&"catapult": Upgrades.Item.CATAPULT_LEVEL,
	&"digger": Upgrades.Item.DIGGER_LEVEL,
}
## The tabs of the Crew menu.
const CREW_TABS: Dictionary[StringName, String] = {
	&"hire": "Hire", &"levels": "Levels", &"work": "Work"
}
const ROOM_NODES: Array[String] = [
	"More dens", "More dens or Trash-can bunks", "Trash-can bunks or the Fridge tower"
]
const WINDOW: Rect2 = Rect2(160, 165, 1600, 810)
## The bar's distance from the top right corner, and how far a badge sticks out of its button.
const BAR_MARGIN: Vector2 = Vector2(30, 20)
const BADGE_OUT: Vector2 = Vector2(12, 14)
const TREE_HELP: String = (
	"Drag to look around, turn the mouse wheel to zoom. Point at a node to read it, click a lit "
	+ "node to buy its next level. "
	+ "Buying a node opens its neighbours."
)

var gear: Upgrades
var income: Income
var stock: Stock
var page: Page = Page.NONE

var bar: HBoxContainer = HBoxContainer.new()
var bar_buttons: Dictionary[Page, Button] = {}
var bar_badges: Dictionary[Page, Label] = {}
var window: PanelContainer = PanelContainer.new()
var title_label: Label
var close_button: Button
var pages: Dictionary[Page, Control] = {}
var crew_label: Label
var crew_cards: Dictionary[StringName, Card] = {}
## The Levels tab of the Crew menu (spec 07 §10): the pins, what they show, how many of a kind
## work on each level (kind -> counts, set by `CrewControl`), and whether a bear can get to a
## level (a lift stops there).
var pin_table: PinTable
var crew_cards_row: HBoxContainer
var crew_tab_buttons: Dictionary[StringName, Button] = {}
## The tab of the Crew menu shown (`CREW_TABS`).
var crew_tab: StringName = &"hire"
var pins: CrewPins = CrewPins.new()
## The Work tab of the Crew menu (spec 08 §4): what it shows, and how many there are of each kind
## (both set by `CrewControl`).
var work_table: WorkTable
var work: WorkLog = WorkLog.new()
var how_many: Callable = func() -> Dictionary[StringName, int]: return {}
var crew_on_levels: Callable = func(_kind: StringName) -> PackedInt32Array: return []
var reaches: Callable = func(level: int) -> bool: return level == 0
var vehicle_cards: Dictionary[StringName, Card] = {}
var tree_map: TreeMap
var tree_info: Label
var statue_list: StatueList
## What a hint points at (`point_at`).
var pointed_page: Page = Page.NONE
var pointed: StringName = &""


func _init(new_gear: Upgrades, new_income: Income, new_stock: Stock) -> void:
	gear = new_gear
	income = new_income
	stock = new_stock
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyle.dress(self)
	_build_bar()
	_build_window()
	pages[Page.CREW] = _build_crew()
	pages[Page.TREE] = _build_tree()
	pages[Page.VEHICLES] = _build_vehicles()
	statue_list = StatueList.new(gear.statues)
	pages[Page.STATUES] = _add_page(statue_list)
	for each: Page in pages:
		pages[each].visible = false
	window.visible = false


## Opens this menu, or closes it when it is already open.
func toggle(which: Page) -> void:
	open(Page.NONE if page == which else which)


func open(which: Page) -> void:
	page = which
	window.visible = page != Page.NONE
	for each: Page in pages:
		pages[each].visible = each == page
	if page != Page.NONE:
		title_label.text = TITLES[page]
	# The tree opens at the node a hint points at; what the "Next" line pointed at stops blinking.
	tree_map.blinking = pointed if pointed_page == Page.TREE else &""
	if page == Page.TREE and pointed_page == Page.TREE:
		tree_map.look_at_node(pointed)
	# A hint pointing at a crew card opens the Crew menu on its cards.
	if page == Page.CREW and pointed_page == Page.CREW:
		crew_tab = &"hire"
	refresh()


func close() -> void:
	open(Page.NONE)


func is_open() -> bool:
	return page != Page.NONE


## Shows what everything costs and what can be bought with the diamonds there are.
func refresh() -> void:
	for each: Page in bar_buttons:
		var buyable: int = _buyable(each)
		bar_badges[each].text = str(buyable)
		bar_badges[each].visible = buyable > 0
		var look: StringName = &"on" if each == page else &"button"
		if MenuStyle.look_of(bar_buttons[each]) != look:
			MenuStyle.tint(bar_buttons[each], look)
	match page:
		Page.CREW:
			_refresh_crew()
		Page.TREE:
			tree_map.refresh(stock.diamonds)
		Page.VEHICLES:
			_refresh_vehicles()
		Page.STATUES:
			statue_list.refresh()


## How many things in this menu can be bought right now.
func _buyable(which: Page) -> int:
	var count: int = 0
	match which:
		Page.CREW:
			for item: Upgrades.Item in CREW_ITEMS.values():
				count += int(gear.can_buy(item, stock.diamonds))
		Page.VEHICLES:
			for item: Upgrades.Item in VEHICLE_ITEMS.values() + VEHICLE_LEVELS.values():
				count += int(gear.can_buy(item, stock.diamonds))
		Page.TREE:
			for id: StringName in gear.tree.next_ids():
				count += int(gear.tree.can_buy(id, stock.diamonds))
	return count


## "Affordable in 40 s".
func _wait(price: int) -> String:
	return "Affordable " + income.wait_text(price - stock.diamonds)


func _build_bar() -> void:
	bar.add_theme_constant_override("separation", 24)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.offset_left = -BAR_MARGIN.x
	bar.offset_right = -BAR_MARGIN.x
	bar.offset_top = BAR_MARGIN.y
	bar.offset_bottom = BAR_MARGIN.y
	for each: Page in [Page.CREW, Page.TREE, Page.VEHICLES]:
		var button: Button = MenuStyle.button("%s (%s)" % [BAR_NAMES[each], KEY_NAMES[each]])
		button.icon = MenuStyle.icon(ICONS[each])
		button.pressed.connect(toggle.bind(each))
		bar.add_child(button)
		bar_buttons[each] = button
		var badge: Label = MenuStyle.label("0")
		badge.add_theme_stylebox_override("normal", MenuStyle.frame(&"badge", Vector2(10, 2)))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.offset_left = BADGE_OUT.x
		badge.offset_right = BADGE_OUT.x
		badge.offset_top = -BADGE_OUT.y
		badge.offset_bottom = -BADGE_OUT.y
		badge.visible = false
		button.add_child(badge)
		bar_badges[each] = badge


func _build_window() -> void:
	window.position = WINDOW.position
	window.size = WINDOW.size
	window.custom_minimum_size = WINDOW.size
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	window.add_theme_stylebox_override("panel", MenuStyle.frame(&"window", Vector2(30, 24)))
	add_child(window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	window.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	title_label = MenuStyle.label("", MenuStyle.HUGE_SIZE)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	close_button = MenuStyle.button("Close (Esc)")
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	top.add_child(close_button)
	window.set_meta(&"column", column)


func _add_page(page_root: Control) -> Control:
	var column: VBoxContainer = window.get_meta(&"column")
	page_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(page_root)
	return page_root


func _build_crew() -> Control:
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	crew_label = MenuStyle.label("")
	crew_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(crew_label)
	# The tabs: hiring (the cards), the level pins once there is more than the ground, the Work page.
	for tab: StringName in CREW_TABS:
		var button: Button = MenuStyle.button(CREW_TABS[tab])
		button.pressed.connect(show_crew_tab.bind(tab))
		top.add_child(button)
		crew_tab_buttons[tab] = button
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(row)
	crew_cards_row = row
	var kinds: Array[Array] = [
		[&"smasher", "Smasher", "Smashes things loose with its mallet."],
		[&"hauler", "Hauler", "Carries what lies around home to the press."],
		[
			&"big_gremlin",
			"Bear",
			"Three times the size: one hit knocks loose a whole chunk, and it breaks heavy things."
		],
		[
			&"golem",
			"Junk golem",
			"Made of trash: one stomp brings a whole wall down. Packs full piles into bundles."
		],
	]
	for kind: Array in kinds:
		var card: Card = Card.new(kind[0], kind[1], kind[2])
		row.add_child(card)
		crew_cards[kind[0]] = card
	for kind: StringName in CREW_ITEMS:
		crew_cards[kind].chosen.connect(item_chosen.emit.bind(CREW_ITEMS[kind]))
		crew_cards[kind].sent_away.connect(sent_away.emit.bind(CREW_ITEMS[kind]))
	pin_table = PinTable.new()
	pin_table.changed.connect(pin_changed.emit)
	pin_table.visible = false
	root.add_child(pin_table)
	work_table = WorkTable.new()
	work_table.visible = false
	root.add_child(work_table)
	return _add_page(root)


func _build_tree() -> Control:
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	tree_map = TreeMap.new(gear, income)
	tree_map.chosen.connect(node_chosen.emit)
	root.add_child(tree_map)
	tree_info = MenuStyle.label(TREE_HELP)
	tree_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tree_info.custom_minimum_size = Vector2(0, 56)
	root.add_child(tree_info)
	return _add_page(root)


func _build_vehicles() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var kinds: Array[Array] = [
		[&"cart", "Carts", "Every hauler swaps its wheelbarrow for a cart and carries far more."],
		[&"truck", "Junk truck", "Drives the road with a big load. More trucks drive as a convoy."],
		[&"catapult", "Catapult", "Flings a daredevil raccoon high up the mountain: avalanches!"],
		[&"digger", "Digger", "Scoops into a truck, or drives its bucket to a belt itself."],
	]
	for kind: Array in kinds:
		var card: Card = Card.new(kind[0], kind[1], kind[2])
		row.add_child(card)
		vehicle_cards[kind[0]] = card
	for kind: StringName in VEHICLE_ITEMS:
		vehicle_cards[kind].chosen.connect(item_chosen.emit.bind(VEHICLE_ITEMS[kind]))
	for kind: StringName in VEHICLE_LEVELS:
		vehicle_cards[kind].upgraded.connect(item_chosen.emit.bind(VEHICLE_LEVELS[kind]))
	return _add_page(row)


func _refresh_crew() -> void:
	crew_label.text = "Crew %d / %d" % [gear.gremlins(), gear.room()]
	var coming: int = gear.room(true) - gear.room()
	if coming > 0:
		crew_label.text += "   ·   The builders are making room for %d more." % coming
	elif gear.gremlins() >= gear.room():
		var where: String = ROOM_NODES[clampi(gear.tree.era(), 1, ROOM_NODES.size()) - 1]
		crew_label.text += "   ·   The base is full: buy %s in the skill tree." % where
	for kind: StringName in CREW_ITEMS:
		var item: Upgrades.Item = CREW_ITEMS[kind]
		if not gear.is_open(item):
			crew_cards[kind].show_locked(gear.era_of(item))
			continue
		var price: int = gear.price(item)
		# The game starts with one smasher and one hauler.
		var first: int = 1 if kind == &"smasher" or kind == &"hauler" else 0
		crew_cards[kind].show_offer(
			"You have %d" % (first + gear.level(item)),
			price,
			gear.can_buy(item, stock.diamonds),
			_wait(price),
			"The base is full"
		)
		crew_cards[kind].show_away(gear.send_away(item))
	_refresh_tabs()


## The tab shown. The level pins: a column per open level, a row per kind hired; the Work page.
func _refresh_tabs() -> void:
	var here: Dictionary[StringName, PackedInt32Array] = {}
	var have: Dictionary[StringName, int] = {}
	var levels: int = 1
	for kind: StringName in PinTable.ROWS:
		var counts: PackedInt32Array = crew_on_levels.call(kind)
		here[kind] = counts
		levels = maxi(levels, counts.size())
		var sum: int = 0
		for count: int in counts:
			sum += count
		have[kind] = sum
	# The level pins only mean something once there is more than the ground.
	crew_tab_buttons[&"levels"].visible = levels > 1
	if levels <= 1 and crew_tab == &"levels":
		crew_tab = &"hire"
	crew_cards_row.visible = crew_tab == &"hire"
	pin_table.visible = crew_tab == &"levels"
	work_table.visible = crew_tab == &"work"
	for tab: StringName in crew_tab_buttons:
		var look: StringName = &"on" if tab == crew_tab else &"button"
		if MenuStyle.look_of(crew_tab_buttons[tab]) != look:
			MenuStyle.tint(crew_tab_buttons[tab], look)
	if pin_table.visible:
		pin_table.show_pins(levels, pins, here, have, reaches)
	if work_table.visible:
		work_table.show_work(work, how_many.call())


## Shows this tab of the Crew menu (`CREW_TABS`): hiring, the level pins or the Work page.
func show_crew_tab(tab: StringName) -> void:
	crew_tab = tab
	refresh()


func _refresh_vehicles() -> void:
	var cart: Card = vehicle_cards[&"cart"]
	if gear.is_open(Upgrades.Item.CART):
		var price: int = gear.price(Upgrades.Item.CART)
		var levels: int = gear.rules.cart_prices.size()
		cart.show_offer(
			"Level %d / %d" % [gear.level(Upgrades.Item.CART), levels],
			price,
			gear.can_buy(Upgrades.Item.CART, stock.diamonds),
			_wait(price),
			"All bought"
		)
	else:
		cart.show_locked(gear.rules.cart_era)
	_refresh_vehicle(&"truck", "trucks", "The convoy is full")
	_refresh_vehicle(&"digger", "diggers", "Every digger is bought")
	_refresh_vehicle(&"catapult", "catapults", "Every catapult is bought")


## A vehicle card: buy one more, and the next level for all of them.
func _refresh_vehicle(kind: StringName, plural: String, full_text: String) -> void:
	var card: Card = vehicle_cards[kind]
	var item: Upgrades.Item = VEHICLE_ITEMS[kind]
	if gear.tree.era() < gear.era_of(item):
		card.show_locked(gear.era_of(item))
		return
	var price: int = gear.price(item)
	var count: String = "You have %d %s" % [gear.level(item), plural]
	card.show_offer(count, price, gear.can_buy(item, stock.diamonds), _wait(price), full_text)
	var upgrade: Upgrades.Item = VEHICLE_LEVELS[kind]
	if not gear.is_open(upgrade):
		card.show_upgrade("", 0, false)
		return
	card.show_upgrade(
		gear.rules.level_name(kind, gear.level(upgrade)),
		gear.price(upgrade),
		gear.can_buy(upgrade, stock.diamonds)
	)


## A hint points at this card (`CREW_ITEMS` key) or tree node in the menu `which` (spec 06 §7): the
## card gets an arrow, the node blinks, and opening the tree looks at that node. `Page.NONE` points
## at nothing.
func point_at(which: Page, key: StringName = &"") -> void:
	if which == pointed_page and key == pointed:
		return
	pointed_page = which
	pointed = key if which != Page.NONE else &""
	_show_pointed()
	if which == Page.TREE and page == Page.TREE:
		tree_map.look_at_node(pointed)


## Opens the skill tree looking at this node, which blinks (the "Next" line was clicked).
func show_node(id: StringName) -> void:
	open(Page.TREE)
	tree_map.look_at_node(id)
	tree_map.blinking = id


## The card a hint points at has an arrow, the node blinks; the others do not.
func _show_pointed() -> void:
	for kind: StringName in crew_cards:
		crew_cards[kind].pointed = pointed_page == Page.CREW and pointed == kind
	if pointed_page == Page.TREE:
		tree_map.blinking = pointed
