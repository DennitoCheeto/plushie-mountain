class_name PayoffFloats
extends Node
## Shows after every purchase what it brought (spec 08b §3, `Payoff`): small words rise from its card or
## its node in the tree, and from its place in the yard once the menu is closed. What the builders put
## up first says so on the card, and shows what it brought when it stands. While a machine that just
## grew or was levelled up lets the waiting heap through (`Growth.rush`), dust flies where the belts
## home start.

## The yard is looked at this often, in seconds: what a purchase brought is measured against that.
const LOOK_SECONDS: float = 2.0
const BUILDERS_TEXT: String = "The builders are on it"
## What a hire or vehicle says when the yard has no use for it yet.
const READY_TEXT: String = "Ready when there is work"
const DUST_SECONDS: float = 0.15
const DUST_SIZE: float = 60.0
## The words start this far above a card's button, a node's ring and the ground in the yard.
const ABOVE: float = 10.0
const ABOVE_GROUND: float = 280.0
## Who comes out of the den; golems and vehicles come out of the factory.
const FROM_THE_DEN: Array[Upgrades.Item] = [
	Upgrades.Item.SMASHER, Upgrades.Item.HAULER, Upgrades.Item.BIG, Upgrades.Item.CART
]

var payoff: Payoff
## Over the menus, at the cards and nodes; and in the yard, under the menus.
var on_cards: RisingWords
var in_yard: RisingWords

var _main: Main
var _left: float = 0.0
var _dust_left: float = 0.0


func _init(main: Main) -> void:
	_main = main
	var gear: Upgrades = main.upgrades
	var model: Balance = Balance.new(
		main.crew, Main.RULES, Main.CAMP, gear, main.pit.rules, Guide.RULES
	)
	# What the builders added by themselves counts as it stands in the yard.
	model.pit.growth = main.pit.growth
	payoff = Payoff.new(model)
	on_cards = RisingWords.new(_card_spot)
	in_yard = RisingWords.new(_yard_spot)
	main.hud.add_child(in_yard)
	main.hud.move_child(in_yard, main.menus.get_index())
	main._ui.add_child(on_cards)
	gear.item_bought.connect(_on_item)
	gear.tree.bought.connect(_on_node.bind(true))
	gear.tree.finished.connect(_on_node.bind(false))
	gear.machines.leveled.connect(_on_machine.bind(true))
	gear.machines.finished.connect(_on_machine.bind(false))
	# These change the yard too, but nobody bought them just now.
	main.menus.sent_away.connect(_look.unbind(1))
	gear.statues.added.connect(_look.unbind(1))
	main.pit.growth.grown.connect(_look.unbind(1))


func _process(delta: float) -> void:
	in_yard.held = _main.menus.is_open()
	_left -= delta
	if _left <= 0.0:
		_left = LOOK_SECONDS
		_look()
	_dust_left -= delta
	if _main.pit.growth.is_rushing() and _dust_left <= 0.0 and _main.belts.home_running():
		_dust_left = DUST_SECONDS
		var at: Vector2 = Vector2(_main.belts.home_x(), Main.RULES.ground_y - 40.0)
		_main.effects.impact(at, Effects.DUST, DUST_SIZE, 0.6)


func _look() -> void:
	payoff.look(_main.stock.arrived, _main.guide.flow.rate(Flow.Link.PRESS))


func _on_item(item: Upgrades.Item) -> void:
	_show(StringName(Upgrades.Item.keys()[item]), READY_TEXT)


## A tree node was bought, or the builders finished it.
func _on_node(id: StringName, bought: bool) -> void:
	var tree: SkillTree = _main.upgrades.tree
	var node: SkillNode = tree.node(id)
	if bought and node.is_building():
		on_cards.rise(id, Payoff.Gain.new(Payoff.Kind.WORDS, 0.0, BUILDERS_TEXT))
		return
	_show(id, NodeText.now(tree, id))


## A machine's level was bought, or the builders finished it.
func _on_machine(id: StringName, bought: bool) -> void:
	var machines: Machines = _main.upgrades.machines
	var newest: MachineStep = null
	for step: MachineStep in machines.machine(id).steps:
		if machines.owns(step.id):
			newest = step
	if bought and newest.build_seconds > 0.0:
		on_cards.rise(id, Payoff.Gain.new(Payoff.Kind.WORDS, 0.0, BUILDERS_TEXT))
		return
	_show(id, MachineText.value(newest))


func _show(place: StringName, does: String) -> void:
	var gain: Payoff.Gain = payoff.gain(does)
	on_cards.rise(place, gain)
	in_yard.rise(place, gain)


## Where the card or node of what was bought is on the screen; `Vector2.INF` while it does not show.
func _card_spot(place: StringName) -> Vector2:
	var menus: Menus = _main.menus
	if menus.page == Menus.Page.TREE and menus.gear.tree.node(place) != null:
		var map: TreeMap = menus.tree_map
		var ring: Vector2 = map.spot_of(place) - Vector2(0.0, map.radius_of(place) + ABOVE)
		return map.global_position + ring
	var button: Button = null
	if menus.page == Menus.Page.CREW and menus.crew_tab == &"hire":
		for kind: StringName in Menus.CREW_ITEMS:
			if Upgrades.Item.keys()[Menus.CREW_ITEMS[kind]] == String(place):
				button = menus.crew_cards[kind].buy_button
	elif menus.page == Menus.Page.MACHINES:
		button = _machine_button(place)
	if button == null:
		return Vector2.INF
	var rect: Rect2 = button.get_global_rect()
	return Vector2(rect.get_center().x, rect.position.y - ABOVE)


func _machine_button(place: StringName) -> Button:
	var cards: Dictionary[StringName, MachineCard] = _main.menus.machines_page.cards
	if cards.has(place):
		return cards[place].buy_button
	for each: Machine in _main.upgrades.machines.rules.machines:
		if each.is_vehicle() and each.item == String(place):
			return cards[each.id].buy_button
		if each.is_vehicle() and each.level_item == String(place):
			return cards[each.id].upgrade_button
	return null


func _yard_spot(place: StringName) -> Vector2:
	return _main.to_screen(yard_at(place))


## The place in the yard (world) where what was bought is or works: a hire comes out of the den, a
## golem or vehicle out of the factory, a building stands where it was built, a tool helps at the face.
func yard_at(place: StringName) -> Vector2:
	var home: float = _main.crew.home_x
	var x: float = _main.mountain.grid.rules.face_x
	var node: SkillNode = _main.upgrades.tree.node(place)
	if String(place) in Upgrades.Item.keys():
		var item: Upgrades.Item = Upgrades.Item[String(place)]
		x = home + (Camp.DOOR_X if item in FROM_THE_DEN else Camp.FACTORY_X)
	elif place == Pit.SHAFT:
		x = _main.pit.shaft_left()
	elif place == MachineYard.LIFT:
		x = _main.lifts.middle(0)
	elif place in Belts.RUSHERS:
		x = _main.belts.home_x()
	elif Camp.SPOTS.has(place):
		x = home + float(Camp.SPOTS[place][1])
	elif node != null and node.branch == &"base":
		x = home + Camp.PRESS_X
	return Vector2(x, Main.RULES.ground_y - ABOVE_GROUND)
