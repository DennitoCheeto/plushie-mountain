class_name Menus
extends Control
## The menus, Crew (C), Skill tree (T) and Machines (M), opened with buttons in the top right
## corner or their keys, and the statue list (S, or a click on the museum or the statue counter).
## One is open at a time; the game keeps running behind it. A red badge on a button says how many
## things can be bought in its menu right now (spec 05 §9).

## The player wants to buy this in the Crew or Machines menu.
signal item_chosen(item: Upgrades.Item)
## The player buys the next level of this machine.
signal machine_chosen(id: StringName)
## The player clicked this skill tree node.
signal node_chosen(id: StringName)
## The player sends one raccoon of this kind away (spec 07 §10).
signal sent_away(item: Upgrades.Item)

enum Page { NONE, CREW, TREE, MACHINES, STATUES }

const KEYS: Dictionary[Key, Page] = {
	KEY_C: Page.CREW, KEY_T: Page.TREE, KEY_M: Page.MACHINES, KEY_S: Page.STATUES
}
const TITLES: Dictionary[Page, String] = {
	Page.CREW: "Crew",
	Page.TREE: "Skill tree",
	Page.MACHINES: "Machines",
	Page.STATUES: "Statues at the museum",
}
const KEY_NAMES: Dictionary[Page, String] = {
	Page.CREW: "C", Page.TREE: "T", Page.MACHINES: "M", Page.STATUES: "S"
}
## The buttons' names and icons.
const BAR_NAMES: Dictionary[Page, String] = {
	Page.CREW: "Crew", Page.TREE: "Skill tree", Page.MACHINES: "Machines"
}
const ICONS: Dictionary[Page, StringName] = {
	Page.CREW: &"crew", Page.TREE: &"tree", Page.MACHINES: &"vehicles"
}
## The crew cards and what each one hires.
const CREW_ITEMS: Dictionary[StringName, Upgrades.Item] = {
	&"smasher": Upgrades.Item.SMASHER,
	&"hauler": Upgrades.Item.HAULER,
	&"big_gremlin": Upgrades.Item.BIG,
	&"golem": Upgrades.Item.GOLEM,
}
## The tabs of the Crew menu.
const CREW_TABS: Dictionary[StringName, String] = {&"hire": "Hire", &"work": "Work"}
## Where more room comes from in each era.
const ROOM_NODES: Array[String] = [
	"More dens", "More dens or Trash-can bunks", "Trash-can bunks or the Fridge tower"
]
const WINDOW: Rect2 = Rect2(160, 165, 1600, 810)
## The bar's distance from the top right corner, and how far a badge sticks out of its button.
const BAR_MARGIN: Vector2 = Vector2(30, 20)
## The X that closes a menu is this big, and the menu buttons end this far from the right edge, so
## that on a whole screen menu the X stands right of them.
const CLOSE_SIZE: float = 44.0
const BAR_RIGHT: float = 76.0
const BAR_GAP: int = 12
const BADGE_OUT: Vector2 = Vector2(12, 14)
## The skill tree, Machines and the statues take the whole screen, so that nothing is cut off; their
## first row is as high as the buttons beside it and starts with the diamonds, where they always are.
const FULL_WINDOW: Rect2 = Rect2(0, 0, 1920, 1080)
const FULL_PAGES: Array[Page] = [Page.TREE, Page.MACHINES, Page.STATUES]
const WINDOW_ROOM: Vector2 = Vector2(30, 24)
const FULL_ROOM: Vector2 = Vector2(16, 14)
const FULL_TOP: float = 62.0
const NEW_TAG: String = "%d NEW"

var gear: Upgrades
var income: Income
var stock: Stock
var page: Page = Page.NONE

var bar: HBoxContainer = HBoxContainer.new()
var bar_buttons: Dictionary[Page, Button] = {}
var bar_badges: Dictionary[Page, Label] = {}
## "2 NEW" on the Skill tree button: the nodes that opened and were not looked at yet.
var new_tag: Label
var window: PanelContainer = PanelContainer.new()
var title_label: Label
var close_button: Button
var pages: Dictionary[Page, Control] = {}
var crew_label: Label
var crew_cards: Dictionary[StringName, Card] = {}
var crew_cards_row: HBoxContainer
var crew_tab_buttons: Dictionary[StringName, Button] = {}
## The tab of the Crew menu shown (`CREW_TABS`).
var crew_tab: StringName = &"hire"
## The Work tab of the Crew menu (spec 08 §4): what it shows, and how many there are of each kind
## (both set by `CrewControl`).
var work_table: WorkTable
var work: WorkLog = WorkLog.new()
var how_many: Callable = func() -> Dictionary[StringName, int]: return {}
## Which job is short, in a few calm words for the Hire tab (spec 08c §6); empty: neither.
var short_job: Callable = func() -> String: return ""
var machines_page: MachinesPage
var tree_map: TreeMap
## The diamonds in the top left of a whole screen menu.
var money_row: HBoxContainer = HBoxContainer.new()
var money_label: Label
## In the skill tree's first row: "Whole tree", a button per area that jumps there, and "?", which has
## the Foreman explain the tree again.
var tree_bar: HBoxContainer = HBoxContainer.new()
var whole_tree_button: Button
var area_buttons: Dictionary[StringName, Button] = {}
var help_button: Button
## The Foreman in the tree: he explains it the first time it is opened (`Guide` gives him what he has
## said already).
var tree_foreman: Mascot = Mascot.new()
var statue_list: StatueList
## What a hint points at (`point_at`).
var pointed_page: Page = Page.NONE
var pointed: StringName = &""
## Where the menus are among what else is on the screen; an open menu lies in front of all of it.
var _place: int = -1
var _top_row: HBoxContainer
## Keeps the window's first row free where the menu buttons are.
var _beside_bar: Control = Control.new()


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
	machines_page = MachinesPage.new(gear, income, stock)
	machines_page.leveled.connect(machine_chosen.emit)
	machines_page.item_chosen.connect(item_chosen.emit)
	pages[Page.MACHINES] = _add_page(machines_page)
	statue_list = StatueList.new(gear.statues)
	pages[Page.STATUES] = _add_page(statue_list)
	for each: Page in pages:
		pages[each].visible = false
	window.visible = false
	# The buttons stay in reach over the skill tree.
	move_child(bar, -1)
	tree_foreman.tree = gear.tree
	tree_foreman.blocked = func() -> bool: return page != Page.TREE
	add_child(tree_foreman)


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
	_fit_window()
	# The tree opens at the node a hint points at; what the "Next" line pointed at stops blinking.
	tree_map.blinking = pointed if pointed_page == Page.TREE else &""
	if page == Page.TREE and pointed_page == Page.TREE:
		tree_map.look_at_node(pointed)
	machines_page.pick(pointed if pointed_page == Page.MACHINES else &"")
	# A hint pointing at a crew card opens the Crew menu on its cards.
	if page == Page.CREW and pointed_page == Page.CREW:
		crew_tab = &"hire"
	refresh()
	if page == Page.TREE:
		_explain_tree()


## The Foreman explains the tree the first time it is opened, unless he is switched off.
func _explain_tree() -> void:
	var talk: ForemanTalk = tree_foreman.talk
	if talk.has_said(ForemanTalk.TREE):
		return
	if talk.on:
		tree_foreman.explain(ForemanTalk.TREE)
	else:
		talk.say(ForemanTalk.TREE)


## An open menu lies in front of everything else (the "Next" line, hints, the Foreman). The whole
## screen ones keep their first row free for the menu buttons; Crew is a window under the counter.
func _fit_window() -> void:
	var full: bool = page in FULL_PAGES
	var rect: Rect2 = FULL_WINDOW if full else WINDOW
	var room: Vector2 = FULL_ROOM if full else WINDOW_ROOM
	window.add_theme_stylebox_override("panel", MenuStyle.frame(&"window", room))
	tree_bar.visible = page == Page.TREE
	money_row.visible = full
	_beside_bar.visible = full
	# The buttons, less what lies right of them in this row anyway.
	_beside_bar.custom_minimum_size.x = (
		bar.get_combined_minimum_size().x + BAR_RIGHT - room.x - CLOSE_SIZE - 16.0
	)
	_top_row.custom_minimum_size.y = FULL_TOP if full else 0.0
	window.custom_minimum_size = rect.size
	window.position = rect.position
	window.size = rect.size
	if get_parent() == null:
		return
	if page != Page.NONE:
		if _place < 0:
			_place = get_index()
		move_to_front()
	elif _place >= 0:
		get_parent().move_child(self, _place)
		_place = -1


func close() -> void:
	open(Page.NONE)


func is_open() -> bool:
	return page != Page.NONE


## Shows what everything costs and what can be bought with the diamonds there are.
func refresh() -> void:
	money_label.text = Short.number(stock.diamonds)
	for each: Page in bar_buttons:
		var buyable: int = _buyable(each)
		bar_badges[each].text = str(buyable)
		bar_badges[each].visible = buyable > 0
		var look: StringName = &"on" if each == page else &"button"
		if MenuStyle.look_of(bar_buttons[each]) != look:
			MenuStyle.tint(bar_buttons[each], look)
	var fresh: int = gear.tree.fresh.size()
	new_tag.text = NEW_TAG % fresh
	new_tag.visible = fresh > 0
	match page:
		Page.CREW:
			_refresh_crew()
		Page.TREE:
			tree_map.refresh(stock.diamonds)
			_show_area_buttons()
		Page.MACHINES:
			machines_page.refresh()
		Page.STATUES:
			statue_list.refresh()


## How many things in this menu can be bought right now.
func _buyable(which: Page) -> int:
	var count: int = 0
	match which:
		Page.CREW:
			for item: Upgrades.Item in CREW_ITEMS.values():
				count += int(gear.can_buy(item, stock.diamonds))
		Page.MACHINES:
			count = machines_page.buyable()
		Page.TREE:
			for id: StringName in gear.tree.next_ids():
				count += int(gear.tree.can_buy(id, stock.diamonds))
	return count


## "Affordable in 40 s".
func _wait(price: int) -> String:
	return "Affordable " + income.wait_text(price - stock.diamonds)


func _build_bar() -> void:
	bar.add_theme_constant_override("separation", BAR_GAP)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.offset_left = -BAR_RIGHT
	bar.offset_right = -BAR_RIGHT
	bar.offset_top = BAR_MARGIN.y
	bar.offset_bottom = BAR_MARGIN.y
	for each: Page in [Page.CREW, Page.TREE, Page.MACHINES]:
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
	new_tag = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GOLD)
	new_tag.add_theme_stylebox_override("normal", MenuStyle.frame(&"button", Vector2(10, 2)))
	new_tag.offset_top = -BADGE_OUT.y
	new_tag.visible = false
	bar_buttons[Page.TREE].add_child(new_tag)


func _build_window() -> void:
	window.position = WINDOW.position
	window.size = WINDOW.size
	window.custom_minimum_size = WINDOW.size
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	window.add_theme_stylebox_override("panel", MenuStyle.frame(&"window", WINDOW_ROOM))
	add_child(window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	window.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	column.add_child(top)
	_top_row = top
	money_row.add_theme_constant_override("separation", 12)
	money_row.add_child(MenuStyle.icon_rect(&"diamond"))
	money_label = MenuStyle.label("", MenuStyle.HUGE_SIZE, MenuStyle.DIAMOND)
	money_row.add_child(money_label)
	var money_gap: Control = Control.new()
	money_gap.custom_minimum_size.x = 40.0
	money_row.add_child(money_gap)
	top.add_child(money_row)
	title_label = MenuStyle.label("", MenuStyle.HUGE_SIZE)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	tree_bar.add_theme_constant_override("separation", 8)
	top.add_child(tree_bar)
	top.add_child(_beside_bar)
	close_button = MenuStyle.button("X", &"danger")
	close_button.custom_minimum_size = Vector2.ONE * CLOSE_SIZE
	close_button.tooltip_text = "Close (Esc)"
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
	# The tabs: hiring (the cards) and the Work page. (The Depths tab with its pins went in spec 08b.)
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
		[
			&"smasher",
			"Smasher",
			"Best at smashing: its mallet knocks things loose. Helps carry when the piles are big."
		],
		[
			&"hauler",
			"Hauler",
			"Best at carrying: brings the most home. Digs with bare paws when nothing lies around."
		],
		[
			&"big_gremlin",
			"Bear",
			"Best at big chunks: one hit brings down a lot and cracks heavy things. Helps carry too."
		],
		[
			&"golem",
			"Junk golem",
			"Best at whole walls: one stomp brings one down. Packs big piles into bundles to carry."
		],
	]
	for kind: Array in kinds:
		var card: Card = Card.new(kind[0], kind[1], kind[2])
		row.add_child(card)
		crew_cards[kind[0]] = card
	for kind: StringName in CREW_ITEMS:
		crew_cards[kind].chosen.connect(item_chosen.emit.bind(CREW_ITEMS[kind]))
		crew_cards[kind].sent_away.connect(sent_away.emit.bind(CREW_ITEMS[kind]))
	work_table = WorkTable.new()
	work_table.visible = false
	root.add_child(work_table)
	return _add_page(root)


func _build_tree() -> Control:
	tree_map = TreeMap.new(gear, income)
	tree_map.chosen.connect(node_chosen.emit)
	# Looking at a new node counts it off on the button.
	tree_map.hovered_changed.connect(func(_id: StringName) -> void: refresh())
	whole_tree_button = MenuStyle.button("Whole tree")
	whole_tree_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	whole_tree_button.pressed.connect(tree_map.show_whole)
	tree_bar.add_child(whole_tree_button)
	for area: TreeArea in gear.tree.rules.areas:
		var button: Button = MenuStyle.button(area.title)
		button.add_theme_color_override("font_color", area.colour.lightened(0.35))
		button.pressed.connect(tree_map.look_at_area.bind(area.id))
		area_buttons[area.id] = button
	help_button = MenuStyle.button("?")
	help_button.pressed.connect(func() -> void: tree_foreman.explain(ForemanTalk.TREE))
	for button: Button in area_buttons.values() + [help_button]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tree_bar.add_child(button)
	tree_map.resized.connect(_show_area_buttons)
	return _add_page(tree_map)


## Jumping to an area only helps once the tree is bigger than the screen (spec 08b §7).
func _show_area_buttons() -> void:
	for button: Button in area_buttons.values():
		button.visible = not tree_map.fits_on_screen()


func _refresh_crew() -> void:
	crew_label.text = "Crew %d / %d" % [gear.gremlins(), gear.room()]
	var coming: int = gear.room(true) - gear.room()
	if coming > 0:
		crew_label.text += "   ·   The builders are making room for %d more." % coming
	elif gear.gremlins() >= gear.room():
		var where: String = ROOM_NODES[clampi(gear.tree.era(), 1, ROOM_NODES.size()) - 1]
		crew_label.text += "   ·   The base is full: buy Skill tree > %s." % where
	var job: String = short_job.call()
	if not job.is_empty():
		crew_label.text += "   ·   %s." % job
	for kind: StringName in CREW_ITEMS:
		var item: Upgrades.Item = CREW_ITEMS[kind]
		if not gear.is_open(item):
			var era: int = gear.era_of(item)
			crew_cards[kind].show_locked(era, gear.tree.rules.era_name(era))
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


## The tab shown: the cards or the Work page.
func _refresh_tabs() -> void:
	crew_cards_row.visible = crew_tab == &"hire"
	work_table.visible = crew_tab == &"work"
	for tab: StringName in crew_tab_buttons:
		var look: StringName = &"on" if tab == crew_tab else &"button"
		if MenuStyle.look_of(crew_tab_buttons[tab]) != look:
			MenuStyle.tint(crew_tab_buttons[tab], look)
	if work_table.visible:
		work_table.show_work(work, how_many.call())
		work_table.income_line.show_line(income.line())


## Shows this tab of the Crew menu (`CREW_TABS`): hiring or the Work page.
func show_crew_tab(tab: StringName) -> void:
	crew_tab = tab
	refresh()


## A hint points at this card (`CREW_ITEMS` key, or a machine) or tree node in the menu `which`
## (spec 06 §7): the card gets an arrow, the node blinks, and
## opening the tree looks at that node. `Page.NONE` points at nothing.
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


## Opens the Machines menu at this machine's card, marked in gold (the machine was clicked in the yard,
## or the "Next" line).
func show_machine(id: StringName) -> void:
	open(Page.MACHINES)
	machines_page.pick(id)


## The card a hint points at has an arrow, the node blinks; the others do not.
func _show_pointed() -> void:
	for kind: StringName in crew_cards:
		crew_cards[kind].pointed = pointed_page == Page.CREW and pointed == kind
	for id: StringName in machines_page.cards:
		machines_page.cards[id].pointed = pointed_page == Page.MACHINES and pointed == id
	if pointed_page == Page.TREE:
		tree_map.blinking = pointed
