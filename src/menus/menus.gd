class_name Menus
extends Control
## The three menus, Crew (C), Skill tree (T) and Vehicles (V), opened with buttons along the bottom
## of the screen or their keys. One is open at a time; the game keeps running behind it.

## The player wants to buy this in the Crew or Vehicles menu.
signal item_chosen(item: Upgrades.Item)
## The player clicked this skill tree node.
signal node_chosen(id: StringName)

enum Page { NONE, CREW, TREE, VEHICLES }

const KEYS: Dictionary[Key, Page] = {KEY_C: Page.CREW, KEY_T: Page.TREE, KEY_V: Page.VEHICLES}
const TITLES: Dictionary[Page, String] = {
	Page.CREW: "Crew", Page.TREE: "Skill tree", Page.VEHICLES: "Vehicles"
}
const KEY_NAMES: Dictionary[Page, String] = {Page.CREW: "C", Page.TREE: "T", Page.VEHICLES: "V"}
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
const ROOM_NODES: Array[String] = [
	"More tents", "More tents or Bunk huts", "Bunk huts or Gremlin flats"
]
const WINDOW: Rect2 = Rect2(160, 165, 1600, 810)
const BAR_LIFT: float = 24.0
const TREE_HELP: String = (
	"Drag to look around. Click a lit node to buy its next level. "
	+ "Buying a node opens its neighbours."
)

var gear: Upgrades
var income: Income
var stock: Stock
var page: Page = Page.NONE

var bar: HBoxContainer = HBoxContainer.new()
var bar_buttons: Dictionary[Page, Button] = {}
var window: PanelContainer = PanelContainer.new()
var title_label: Label
var close_button: Button
var pages: Dictionary[Page, Control] = {}
var crew_label: Label
var crew_cards: Dictionary[StringName, Card] = {}
var vehicle_cards: Dictionary[StringName, Card] = {}
var tree_map: TreeMap
var tree_info: Label


func _init(new_gear: Upgrades, new_income: Income, new_stock: Stock) -> void:
	gear = new_gear
	income = new_income
	stock = new_stock
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bar()
	_build_window()
	pages[Page.CREW] = _build_crew()
	pages[Page.TREE] = _build_tree()
	pages[Page.VEHICLES] = _build_vehicles()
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
	for each: Page in bar_buttons:
		MenuStyle.tint(bar_buttons[each], _bar_colour(each))
	refresh()


func close() -> void:
	open(Page.NONE)


func is_open() -> bool:
	return page != Page.NONE


## Shows what everything costs and what can be bought with the diamonds there are.
func refresh() -> void:
	for each: Page in bar_buttons:
		var buyable: int = _buyable(each)
		var text: String = "%s  (%s)" % [TITLES[each], KEY_NAMES[each]]
		if buyable > 0:
			text += "   %d to buy" % buyable
		bar_buttons[each].text = text
		MenuStyle.tint(bar_buttons[each], _bar_colour(each))
	match page:
		Page.CREW:
			_refresh_crew()
		Page.TREE:
			tree_map.refresh(stock.diamonds)
			_show_tree_info(tree_map.hovered)
		Page.VEHICLES:
			_refresh_vehicles()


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


func _bar_colour(which: Page) -> Color:
	if which == page:
		return Color(0.2, 0.42, 0.4, 0.98)
	if _buyable(which) > 0:
		return Color(0.1, 0.3, 0.28, 0.95)
	return MenuStyle.PLATE


## "Affordable in 40 s".
func _wait(price: int) -> String:
	return "Affordable " + income.wait_text(price - stock.diamonds)


func _build_bar() -> void:
	bar.add_theme_constant_override("separation", 14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_top = -BAR_LIFT
	bar.offset_bottom = -BAR_LIFT
	for each: Page in [Page.CREW, Page.TREE, Page.VEHICLES]:
		var button: Button = MenuStyle.button(TITLES[each], MenuStyle.PLATE)
		button.add_theme_font_size_override("font_size", 22)
		button.custom_minimum_size = Vector2(250, 56)
		button.pressed.connect(toggle.bind(each))
		bar.add_child(button)
		bar_buttons[each] = button


func _build_window() -> void:
	window.position = WINDOW.position
	window.size = WINDOW.size
	window.custom_minimum_size = WINDOW.size
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	window.add_theme_stylebox_override("panel", MenuStyle.plate(MenuStyle.PLATE, 22, 26))
	add_child(window)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	window.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	title_label = MenuStyle.label("", 36)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	close_button = MenuStyle.button("Close  (Esc)", MenuStyle.BUTTON_OFF)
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
	crew_label = MenuStyle.label("", 24)
	root.add_child(crew_label)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(row)
	var kinds: Array[Array] = [
		[&"smasher", "Smasher", "Smashes things loose with its mallet."],
		[&"hauler", "Hauler", "Carries what lies around home to the press."],
		[
			&"big_gremlin",
			"Big gremlin",
			"Three times the size: one hit knocks loose a whole chunk, and it breaks heavy things."
		],
		[
			&"golem",
			"Junk golem",
			"Made by the factory out of trash: each stomp shakes loose a circle. Never bonked."
		],
	]
	for kind: Array in kinds:
		var card: Card = Card.new(kind[0], kind[1], kind[2])
		row.add_child(card)
		crew_cards[kind[0]] = card
	for kind: StringName in CREW_ITEMS:
		crew_cards[kind].chosen.connect(item_chosen.emit.bind(CREW_ITEMS[kind]))
	return _add_page(root)


func _build_tree() -> Control:
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	tree_map = TreeMap.new(gear, income)
	tree_map.chosen.connect(node_chosen.emit)
	tree_map.hovered_changed.connect(_show_tree_info)
	root.add_child(tree_map)
	tree_info = MenuStyle.label(TREE_HELP, 20)
	tree_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tree_info.custom_minimum_size = Vector2(0, 56)
	root.add_child(tree_info)
	return _add_page(root)


func _build_vehicles() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var kinds: Array[Array] = [
		[&"cart", "Carts", "Every hauler pushes a cart and carries far more."],
		[
			&"truck",
			"Gremlin truck",
			"Drives the road with a big load. More trucks drive as a convoy."
		],
		[&"catapult", "Gremlin catapult", "Flings gremlins high up the mountain: avalanches!"],
		[&"digger", "Digger", "Scoops what lies around straight into a waiting truck."],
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


func _refresh_vehicles() -> void:
	var cart: Card = vehicle_cards[&"cart"]
	if gear.is_open(Upgrades.Item.CART):
		var price: int = gear.price(Upgrades.Item.CART)
		var levels: int = gear.rules.cart_prices.size()
		cart.show_offer(
			"Level %d / %d" % [gear.cart_level(), levels],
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


## A truck or digger card: buy one more, and the next level for all of them. A digger needs a
## truck to fill first.
func _refresh_vehicle(kind: StringName, plural: String, full_text: String) -> void:
	var card: Card = vehicle_cards[kind]
	var item: Upgrades.Item = VEHICLE_ITEMS[kind]
	if gear.tree.era() < gear.era_of(item):
		card.show_locked(gear.era_of(item))
		return
	var price: int = gear.price(item)
	var count: String = "You have %d %s" % [gear.level(item), plural]
	if not gear.is_open(item):
		count = "First buy a truck to fill"
		price = -1
	card.show_offer(count, price, gear.can_buy(item, stock.diamonds), _wait(price), full_text)
	if not gear.is_open(item):
		card.buy_button.text = "Needs a truck"
	var upgrade: Upgrades.Item = VEHICLE_LEVELS[kind]
	if not gear.is_open(upgrade):
		card.show_upgrade("", 0, false)
		return
	card.show_upgrade(
		gear.rules.level_name(kind, gear.level(upgrade)),
		gear.price(upgrade),
		gear.can_buy(upgrade, stock.diamonds)
	)


## What the node under the mouse does and what its next level costs.
func _show_tree_info(id: StringName) -> void:
	var tree: SkillTree = gear.tree
	var each: SkillNode = tree.node(id)
	if each == null:
		tree_info.text = TREE_HELP
		return
	var text: String = "%s:  %s" % [each.title, each.hint]
	if each.levels() > 0:
		text += "   (level %d of %d)" % [tree.level(id), each.levels()]
	if tree.unbuilt(id) > 0:
		text += "   ·   The builders are on it: %d s left" % ceili(tree.seconds_left(id))
	var price: int = tree.price(id)
	if price >= 0:
		text += "\nNext level: %s diamonds" % Short.number(price)
		if each.era > tree.era():
			text += "  ·  opens in era %d: %s" % [each.era, SkillTree.ERA_NAMES[each.era]]
		elif not tree.is_open(id):
			var needs: PackedStringArray = []
			for need: StringName in each.needs:
				needs.append(tree.node(need).title)
			text += "  ·  first buy " + " or ".join(needs)
		elif not tree.can_buy(id, stock.diamonds):
			text += "  ·  " + _wait(price)
	tree_info.text = text
