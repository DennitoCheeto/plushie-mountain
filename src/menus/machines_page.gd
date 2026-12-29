class_name MachinesPage
extends ScrollContainer
## The Machines menu (spec 08 §5): a card per machine and kind of vehicle of data/machines.tres, three
## in a row. With more of them than fit, the page scrolls.

## The player buys the next level of this machine.
signal leveled(id: StringName)
## The player buys this vehicle, or the next level of a kind of them.
signal item_chosen(item: Upgrades.Item)

const COLUMNS: int = 3
const GAP: int = 14
const ROW_GAP: int = 6

var gear: Upgrades
var income: Income
var stock: Stock
## What the game has to say about a machine right now, below what it does: called with its id, gives
## the words ("" for nothing).
var note_of: Callable = func(_id: StringName) -> String: return ""
## By the machine's id, in the order of the data.
var cards: Dictionary[StringName, MachineCard] = {}

var _machines: Dictionary[StringName, Machine] = {}
var _grid: GridContainer = GridContainer.new()


func _init(new_gear: Upgrades, new_income: Income, new_stock: Stock) -> void:
	gear = new_gear
	income = new_income
	stock = new_stock
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", ROW_GAP)
	add_child(_grid)
	for each: Machine in gear.machines.rules.machines:
		var card: MachineCard = MachineCard.new(each.picture, each.title, each.line)
		_grid.add_child(card)
		cards[each.id] = card
		_machines[each.id] = each
		if not each.is_vehicle():
			card.chosen.connect(leveled.emit.bind(each.id))
			continue
		card.chosen.connect(item_chosen.emit.bind(item_of(each)))
		if not each.level_item.is_empty():
			card.upgraded.connect(item_chosen.emit.bind(level_item_of(each)))


## What buying one more of this vehicle buys.
static func item_of(vehicle: Machine) -> Upgrades.Item:
	return Upgrades.Item[vehicle.item]


## What the next level for all of them buys.
static func level_item_of(vehicle: Machine) -> Upgrades.Item:
	return Upgrades.Item[vehicle.level_item]


## How many buttons here can be paid for now.
func buyable() -> int:
	var count: int = 0
	for each: Machine in _machines.values():
		if not each.is_vehicle():
			count += int(gear.machines.can_level(each.id, stock.diamonds))
			continue
		count += int(gear.can_buy(item_of(each), stock.diamonds))
		if not each.level_item.is_empty():
			count += int(gear.can_buy(level_item_of(each), stock.diamonds))
	return count


func refresh() -> void:
	for each: Machine in _machines.values():
		if each.is_vehicle():
			_show_vehicle(cards[each.id], each)
		else:
			_show_machine(cards[each.id], each)


## Marks this card and scrolls to it; &"" marks none.
func pick(id: StringName) -> void:
	for each: StringName in cards:
		cards[each].picked = each == id
	if cards.has(id):
		# The cards have their places once the page was laid out.
		ensure_control_visible.call_deferred(cards[id])


func _show_machine(card: MachineCard, each: Machine) -> void:
	var machines: Machines = gear.machines
	var level: int = machines.level(each.id)
	var now: String = each.line if level == 0 else "Now: " + MachineText.now(machines, each.id)
	var note: String = note_of.call(each.id)
	if level > 0 and not note.is_empty():
		now += "\n" + note
	var coming: String = MachineText.next(machines, each.id)
	if each.levels_pay and not machines.is_maxed(each.id):
		coming += "\n" + Upgrades.pays_line(machines.rules.level_pays)
	card.show_level(level, now, coming)
	var missing: Dictionary[StringName, int] = machines.missing(each.id)
	var next: MachineStep = machines.next_step(each.id)
	if not missing.is_empty():
		card.show_closed(needs_text(missing))
		return
	var closed: bool = next != null and next.era > gear.tree.era()
	if closed and level == 0:
		card.show_locked(next.era, gear.tree.rules.era_name(next.era))
		return
	var price: int = machines.price(each.id)
	var can_pay: bool = machines.can_level(each.id, stock.diamonds)
	var wait: String = "Affordable " + income.wait_text(price - stock.diamonds)
	if closed:
		wait = "Opens in era %d: %s" % [next.era, gear.tree.rules.era_name(next.era)]
	card.show_offer("Level %d" % level, price, can_pay, wait, each.full)
	if price >= 0:
		card.buy_button.text = "Level %d · %s diamonds" % [level + 1, Short.number(price)]
	var left: float = machines.seconds_left(each.id)
	if left > 0.0:
		card.count_label.text += " · the builders need %d s" % ceili(left)


## "Needs Belt home, level 2".
func needs_text(missing: Dictionary[StringName, int]) -> String:
	var parts: PackedStringArray = []
	for id: StringName in missing:
		parts.append("%s, level %d" % [_machines[id].title, missing[id]])
	return "Needs " + " and ".join(parts)


## A vehicle: buy one more, and the next level for all of them. The carts only have levels.
func _show_vehicle(card: MachineCard, each: Machine) -> void:
	var item: Upgrades.Item = item_of(each)
	if gear.tree.era() < gear.era_of(item):
		var era: int = gear.era_of(item)
		card.show_locked(era, gear.tree.rules.era_name(era))
		return
	var price: int = gear.price(item)
	var count: String = "Level %d" % gear.level(item)
	if not each.plural.is_empty():
		count = "You have %d %s" % [gear.level(item), each.plural]
	var wait: String = "Affordable " + income.wait_text(price - stock.diamonds)
	# Each one also makes junk pay more (spec 08c §3): said on the count, so that the card grows no taller.
	if price >= 0:
		count += ", +%s%% pay" % String.num(gear.rules.upgrade_pays * 100.0, 1).trim_suffix(".0")
	card.show_offer(count, price, gear.can_buy(item, stock.diamonds), wait, each.full)
	card.next_label.visible = false
	if each.level_item.is_empty():
		return
	var upgrade: Upgrades.Item = level_item_of(each)
	if not gear.is_open(upgrade):
		card.show_upgrade("", 0, false)
		return
	card.show_upgrade(
		gear.rules.level_name(Upgrades.LEVEL_KINDS[upgrade], gear.level(upgrade)),
		gear.price(upgrade),
		gear.can_buy(upgrade, stock.diamonds)
	)
