class_name Upgrades
extends RefCounted
## Everything the player has bought: hires and vehicles (the Crew and Machines menus), the machines of
## the pit and the skill tree. Gremlins and your hands read what it all does from here.

## Something was bought, in a menu or in the tree.
signal changed
## This hire, vehicle or level of one was bought.
signal item_bought(item: Item)

## The hires and vehicles the Crew and Machines menus sell.
enum Item {
	SMASHER,
	HAULER,
	CART,
	BIG,
	GOLEM,
	TRUCK,
	TRUCK_LEVEL,
	DIGGER,
	DIGGER_LEVEL,
	CATAPULT,
	CATAPULT_LEVEL,
}

## The items that are gremlins: each one hired takes room at the base.
const HIRES: Array[Item] = [Item.SMASHER, Item.HAULER, Item.BIG, Item.GOLEM]
## The levels of a kind of vehicle, and the vehicle they need: bought for all of them at once.
const VEHICLE_LEVELS: Dictionary[Item, Item] = {
	Item.TRUCK_LEVEL: Item.TRUCK,
	Item.DIGGER_LEVEL: Item.DIGGER,
	Item.CATAPULT_LEVEL: Item.CATAPULT,
}
## The kind of vehicle each level is for, as `ShopRules` names it.
const LEVEL_KINDS: Dictionary[Item, StringName] = {
	Item.TRUCK_LEVEL: &"truck", Item.DIGGER_LEVEL: &"digger", Item.CATAPULT_LEVEL: &"catapult"
}
## Nodes that took over the shop items of spec 03, for saves made before the tree.
const OLD_ITEMS: Dictionary[String, StringName] = {
	"TOOL": &"big_mallet", "HELMET": &"helmets", "FIST": &"strong_fist"
}

## The machines of the pit and the vehicles, and their levels.
const MACHINES: MachineRules = preload("res://data/machines.tres")

var rules: ShopRules
var tree: SkillTree
## The shaft, the lift, the belts and the junk pipe with their levels.
var machines: Machines
## The finds that came home: their statues help the whole crew, on top of the tree.
var statues: Statues
## A hauler loads what it pushes full in this many times the time a wheelbarrow takes.
var load_time: float:
	get:
		return rules.cart_load_time(level(Item.CART))

var _levels: Array[int] = []


func _init(new_rules: ShopRules, tree_rules: TreeRules, find_rules: FindRules = null) -> void:
	rules = new_rules
	tree = SkillTree.new(tree_rules)
	machines = Machines.new(MACHINES, tree)
	statues = Statues.new(find_rules)
	statues.added.connect(func(_kind: StringName) -> void: changed.emit())
	for news: Signal in [tree.bought, tree.finished, machines.leveled, machines.finished]:
		news.connect(func(_id: StringName) -> void: changed.emit())
	_levels.resize(Item.size())
	_levels.fill(0)


## How often it was bought (for hiring: how many were hired, a group counting each of them).
func level(item: Item) -> int:
	return _levels[item]


## Gremlins in the crew, the first ones included.
func gremlins() -> int:
	var hired: int = 0
	for item: Item in HIRES:
		hired += level(item)
	return rules.start_gremlins + hired


## How many gremlins fit at the base now: tents and huts still being built do not count, unless
## `coming` (how many will fit once they stand).
func room(coming: bool = false) -> int:
	var bonus: float = tree.bonus(&"room") + (tree.bonus_coming(&"room") if coming else 0.0)
	return mini(rules.start_room + roundi(bonus), rules.max_gremlins)


## The era that opens it.
func era_of(item: Item) -> int:
	# A level opens with its vehicle.
	var kind: Item = VEHICLE_LEVELS.get(item, item)
	var eras: Dictionary[Item, int] = {
		Item.CART: rules.cart_era,
		Item.BIG: rules.big_gremlin_era,
		Item.GOLEM: rules.golem_era,
		Item.TRUCK: rules.truck_era,
		Item.DIGGER: rules.digger_era,
		Item.CATAPULT: rules.catapult_era,
	}
	return eras.get(kind, 1)


## Its era is there, and what it needs is bought: levels need one of their vehicle.
func is_open(item: Item) -> bool:
	if tree.era() < era_of(item):
		return false
	if item in VEHICLE_LEVELS:
		return level(VEHICLE_LEVELS[item]) > 0
	return true


## How often an item that is not a gremlin can be bought at most.
func _most(item: Item) -> int:
	match item:
		Item.TRUCK:
			return rules.truck_most
		Item.TRUCK_LEVEL, Item.DIGGER_LEVEL, Item.CATAPULT_LEVEL:
			return rules.level_prices(LEVEL_KINDS[item]).size()
		Item.CATAPULT:
			return rules.catapult_most
		Item.DIGGER:
			return rules.digger_most
		Item.CART:
			return rules.cart_prices.size()
	return rules.max_gremlins


## True when it cannot be bought any more: every level is bought, or the crew is full.
func is_maxed(item: Item) -> bool:
	if is_hire(item):
		return gremlins() >= room()
	return level(item) >= _most(item)


## What the next level costs, or -1 when there is none.
func price(item: Item) -> int:
	if is_maxed(item):
		return -1
	return _group_price(item) if is_hire(item) else _vehicle_price(item)


## How many the next purchase of `item` brings: a group of raccoons once the crew is big (`ShopRules`),
## else one. When fewer than two groups fit, they are shared between two purchases, so no small rest is
## left over and the last ones do not cost a fortune at once.
func buys(item: Item) -> int:
	if not is_hire(item) or gremlins() < rules.group_from_crew:
		return 1
	var free: int = room() - gremlins()
	var size: int = maxi(1, rules.group_size)
	if free >= 2 * size or free <= 1:
		return size if free >= 2 * size else 1
	return free if free <= size else ceili(free / 2.0)


func can_buy(item: Item, diamonds: int) -> bool:
	return is_open(item) and not is_maxed(item) and diamonds >= price(item)


## Pays for the next level out of `stock`. False (and nothing changes) when that is not possible.
func buy(item: Item, stock: Stock) -> bool:
	var count: int = buys(item)
	if not can_buy(item, stock.diamonds) or not stock.spend(price(item)):
		return false
	_levels[item] += count
	changed.emit()
	item_bought.emit(item)
	return true


## Sends one of the hires `item` away (spec 07 §10): its room is free and a share of what the last
## one cost now goes into `stock`. Gives those diamonds, -1 (and nothing changes) when there is
## none to send away (the first smasher and hauler stay). Without `stock` it only says how many.
func send_away(item: Item, stock: Stock = null) -> int:
	if not is_hire(item) or level(item) <= 0:
		return -1
	var back: int = floori(_hire_price(item, level(item) - 1) * rules.send_away_share)
	if stock == null:
		return back
	_levels[item] -= 1
	stock.give_back(back)
	changed.emit()
	return back


## Buys the next level of a skill tree node.
func buy_node(id: StringName, stock: Stock) -> bool:
	return tree.buy(id, stock)


static func is_hire(item: Item) -> bool:
	return item in HIRES


## The chance to be bonked is multiplied by this.
func bonk_factor() -> float:
	return factor(&"helmet")


## Seeing stars lasts this many times as long.
func daze_factor() -> float:
	return factor(&"daze")


## How big the helmets are (0: none).
func helmet_level() -> int:
	return tree.levels_of(&"helmet")


## Which tool smashers hold (0: the little mallet).
func tool_level() -> int:
	return tree.levels_of(&"tool")


## A smasher's swing takes this many times as long: never shorter than the top speed allows
## (`ShopRules.swing_top`, spec 07 §7).
func tool_time_factor() -> float:
	return maxf(factor(&"tool"), rules.swing_top)


## Every hit knocks loose this many times as much: what the tools would speed the swing up past its
## top speed (1 below it).
func _hit_factor() -> float:
	return maxf(1.0, rules.swing_top / factor(&"tool"))


## Things a smasher's hit knocks loose on average: 1.5 is now one, now two (`Smasher.roll`).
func things_per_hit(bare: float) -> float:
	return bare * factor(&"hit_things") * _hit_factor()


## The chance that a hit is a mega hit.
func mega_chance() -> float:
	return _bonus(&"mega")


## What a hauler carries: `bare` in its paws and what its wheelbarrow or cart holds. Walking and climbing
## upgrades past the top speeds make every load bigger (`_load_factor`). A smasher or bear who helps out
## (spec 08b §4) carries `help` of that load, and what its back rack holds.
func carry(bare: int, help: float = 0.0) -> int:
	var holds: float = bare + rules.cart_holds(level(Item.CART))
	if help > 0.0:
		holds = holds * help + _bonus(&"rack")
	return maxi(1, roundi(holds * factor(&"carry") * _load_factor()))


## Every load is this many times as big: what walking and climbing upgrades would add past their
## top speeds (1 below them).
func _load_factor() -> float:
	var walk: float = maxf(1.0, factor(&"walk") * factor(&"road") / rules.walk_top)
	return walk * maxf(1.0, machines.factor(&"climb") / rules.climb_top)


## Haulers walk this many times as fast, up to the top speed (`ShopRules.walk_top`).
func walk_factor() -> float:
	return minf(factor(&"walk"), rules.walk_top)


## The press makes this many times as many diamonds of each thing: what the tree built, and a little more
## for every machine level (`Machines.pays_factor`).
func press_factor() -> float:
	return factor(&"press") * machines.pays_factor()


## Pulling a thing loose by hand takes this many times as long.
func pull_factor() -> float:
	return factor(&"pull")


## How far around the pointer a punch reaches, in pixels: bare hands already reach a little.
func fist_radius() -> float:
	return (rules.hand_radius + tree.bonus(&"fist")) * tree.factor(&"shockwave")


## The most things one full punch takes, on average.
func fist_most() -> float:
	var wider: int = tree.levels_of(&"fist") + tree.levels_of(&"shockwave")
	return rules.fist_most[mini(wider, rules.fist_most.size() - 1)]


## Things one hit of a big gremlin knocks loose.
func big_things(bare: int) -> int:
	return roundi((bare + _bonus(&"big_hit")) * _hit_factor())


## A junk golem's stomp brings down a piece of the wall this many times as deep (`Golem.columns`).
func stomp_factor() -> float:
	return factor(&"stomp")


## The tree's factor of this effect times the statues'. For `&"road"` (spec 08b §7, A9): on the paved road
## home raccoons walk this many times as fast again, past the top speed (`_load_factor` counts it too).
## For `&"find_time"`: the next find turns up this many times as soon.
func factor(effect: StringName) -> float:
	return tree.factor(effect) * statues.factor(effect)


## The tree's bonus of this effect plus the statues'.
func _bonus(effect: StringName) -> float:
	return tree.bonus(effect) + statues.bonus(effect)


## The next hire of this kind (or the one after `at` of them): each costs more than the one
## before, cheaper hires (the tree) make them all cheaper, and the first few are cheaper still (spec 08b
## §7).
func _hire_price(item: Item, at: int = -1) -> int:
	var first: Dictionary[Item, int] = {
		Item.SMASHER: rules.smasher_price,
		Item.HAULER: rules.hauler_price,
		Item.BIG: rules.big_gremlin_price,
		Item.GOLEM: rules.golem_price,
	}
	var growth: Dictionary[Item, float] = {
		Item.SMASHER: rules.smasher_growth,
		Item.HAULER: rules.hauler_growth,
		Item.BIG: rules.big_gremlin_growth,
		Item.GOLEM: rules.golem_growth,
	}
	var index: int = level(item) if at < 0 else at
	var bare: float = first[item] * pow(growth[item], index)
	bare *= rules.hire_era_factor(tree.era())
	if item in [Item.SMASHER, Item.HAULER] and index < rules.start_hires and tree.era() == 1:
		bare *= rules.start_hire_share
	return maxi(1, roundi(bare * tree.factor(&"hire_price")))


## What the next purchase of hires costs: each of the group costs what it would on its own.
func _group_price(item: Item) -> int:
	var total: int = 0
	for i: int in buys(item):
		total += _hire_price(item, level(item) + i)
	return total


## One more truck, digger or catapult costs more each time; levels and carts cost what the data says.
func _vehicle_price(item: Item) -> int:
	match item:
		Item.TRUCK:
			return roundi(rules.truck_price * pow(rules.truck_growth, level(item)))
		Item.DIGGER:
			return roundi(rules.digger_price * pow(rules.digger_growth, level(item)))
		Item.CATAPULT:
			return roundi(rules.catapult_price * pow(rules.catapult_growth, level(item)))
		Item.TRUCK_LEVEL, Item.DIGGER_LEVEL, Item.CATAPULT_LEVEL:
			return rules.level_prices(LEVEL_KINDS[item])[level(item)]
	return rules.cart_prices[level(item)]


## The level of every item, by its name, the tree by node id and the machines by step id, so that
## adding items, nodes or steps later keeps old saves working.
func to_save() -> Dictionary:
	var saved: Dictionary = {
		"tree": tree.to_save(),
		"building": tree.jobs_to_save(),
		"tree_new": PackedStringArray(tree.fresh.keys()),
		"machines": machines.to_save(),
		"statues": statues.to_save(),
	}
	for name: String in Item.keys():
		saved[name] = level(Item[name])
	return saved


## Takes over levels saved by `to_save`; unknown names are skipped, and no level goes past the last
## one or past the most gremlins there can be. A save from before the tree gets its tools, helmets
## and fist as the nodes that replaced them; one from before the Machines menu (#148) its ladders,
## lifts, belts and depths as machine levels.
func load_save(data: Dictionary) -> void:
	_levels.fill(0)
	statues.load_save(data.get("statues", {}))
	for name: String in Item.keys():
		var item: Item = Item[name]
		var wanted: int = maxi(int(data.get(name, 0)), 0)
		if is_hire(item):
			wanted = mini(wanted, rules.max_gremlins - gremlins())
		else:
			wanted = mini(wanted, _most(item))
		_levels[item] = wanted
	var saved_tree: Dictionary = data.get("tree", {})
	if data.has("machines"):
		machines.load_save(data["machines"])
	else:
		machines.load_old(saved_tree, data.get("building", []))
	if data.has("tree"):
		tree.load_save(saved_tree)
		# Before spec 08b the Quake fist was one node of era 3: now its first part is a node of its own.
		if tree.is_bought(&"quake_fist") and not tree.is_bought(&"small_quake"):
			tree.set_level(&"small_quake", 1)
		tree.load_jobs(data.get("building", []))
		tree.load_fresh(data.get("tree_new", PackedStringArray()))
		return
	tree.load_save({})
	for old: String in OLD_ITEMS:
		tree.set_level(OLD_ITEMS[old], int(data.get(old, 0)))
