class_name Upgrades
extends RefCounted
## Everything the player has bought: hires and vehicles (the Crew and Vehicles menus) and the skill
## tree. Gremlins and your hands read what it all does from here.

## Something was bought, in a menu or in the tree.
signal changed

## What the Crew and Vehicles menus sell.
enum Item { SMASHER, HAULER, CART }

## Nodes that took over the shop items of spec 03, for saves made before the tree.
const OLD_ITEMS: Dictionary[String, StringName] = {
	"TOOL": &"big_mallet", "HELMET": &"helmets", "FIST": &"strong_fist"
}

var rules: ShopRules
var tree: SkillTree
## The finds that came home: their statues help the whole crew, on top of the tree.
var statues: Statues

var _levels: Array[int] = []


func _init(new_rules: ShopRules, tree_rules: TreeRules, find_rules: FindRules = null) -> void:
	rules = new_rules
	tree = SkillTree.new(tree_rules)
	statues = Statues.new(find_rules)
	statues.added.connect(func(_kind: StringName) -> void: changed.emit())
	tree.bought.connect(func(_id: StringName) -> void: changed.emit())
	tree.finished.connect(func(_id: StringName) -> void: changed.emit())
	_levels.resize(Item.size())
	_levels.fill(0)


## How often it was bought (for hiring: how many were hired).
func level(item: Item) -> int:
	return _levels[item]


## Gremlins in the crew, the first ones included.
func gremlins() -> int:
	return rules.start_gremlins + level(Item.SMASHER) + level(Item.HAULER)


## How many gremlins fit at the base now: tents and huts still being built do not count, unless
## `coming` (how many will fit once they stand).
func room(coming: bool = false) -> int:
	var bonus: float = tree.bonus(&"room") + (tree.bonus_coming(&"room") if coming else 0.0)
	return mini(rules.start_room + roundi(bonus), rules.max_gremlins)


## The era that opens it.
func era_of(item: Item) -> int:
	return rules.cart_era if item == Item.CART else 1


func is_open(item: Item) -> bool:
	return tree.era() >= era_of(item)


## True when it cannot be bought any more: every level is bought, or the crew is full.
func is_maxed(item: Item) -> bool:
	if is_hire(item):
		return gremlins() >= room()
	return level(item) >= rules.cart_prices.size()


## What the next level costs, or -1 when there is none.
func price(item: Item) -> int:
	if is_maxed(item):
		return -1
	match item:
		Item.SMASHER:
			return _hire_price(rules.smasher_price, level(item))
		Item.HAULER:
			return _hire_price(rules.hauler_price, level(item))
	return rules.cart_prices[level(item)]


func can_buy(item: Item, diamonds: int) -> bool:
	return is_open(item) and not is_maxed(item) and diamonds >= price(item)


## Pays for the next level out of `stock`. False (and nothing changes) when that is not possible.
func buy(item: Item, stock: Stock) -> bool:
	if not can_buy(item, stock.diamonds) or not stock.spend(price(item)):
		return false
	_levels[item] += 1
	changed.emit()
	return true


## Buys the next level of a skill tree node.
func buy_node(id: StringName, stock: Stock) -> bool:
	return tree.buy(id, stock)


static func is_hire(item: Item) -> bool:
	return item == Item.SMASHER or item == Item.HAULER


## The chance to be bonked is multiplied by this.
func bonk_factor() -> float:
	return _factor(&"helmet")


## Seeing stars lasts this many times as long.
func daze_factor() -> float:
	return _factor(&"daze")


## How big the helmets are (0: none).
func helmet_level() -> int:
	return tree.levels_of(&"helmet")


## Which tool smashers hold (0: the little mallet).
func tool_level() -> int:
	return tree.levels_of(&"tool")


## A smasher's swing takes this many times as long.
func tool_time_factor() -> float:
	return _factor(&"tool")


func things_per_hit(bare: int) -> int:
	return bare + roundi(_bonus(&"hit_things"))


## The chance that a hit is a mega hit.
func mega_chance() -> float:
	return _bonus(&"mega")


func mega_hit_times() -> int:
	return tree.rules.mega_hit_times


func cart_level() -> int:
	return level(Item.CART)


func carry(bare: int) -> int:
	var cart: int = 0 if cart_level() == 0 else rules.cart_extra_carry[cart_level() - 1]
	return bare + roundi(_bonus(&"carry")) + cart


## Haulers walk this many times as fast.
func walk_factor() -> float:
	return _factor(&"walk")


## The press makes this many times as many diamonds of each thing.
func press_factor() -> float:
	return _factor(&"press")


## How big the press is drawn (0: the first one).
func press_level() -> int:
	return tree.built(&"press")


## Pulling a thing loose by hand takes this many times as long.
func pull_factor() -> float:
	return _factor(&"pull")


func has_shockwave() -> bool:
	return tree.levels_of(&"shockwave") > 0


## How far around the pointer a punch reaches, in pixels; 0 before the first fist.
func fist_radius() -> float:
	return tree.bonus(&"fist") * tree.factor(&"shockwave")


## The most extra things one punch knocks loose.
func fist_most() -> int:
	return tree.rules.shockwave_most if has_shockwave() else rules.fist_most


## The next find turns up this many times as soon.
func find_factor() -> float:
	return tree.factor(&"find_time")


## The tree's factor of this effect times the statues'.
func _factor(effect: StringName) -> float:
	return tree.factor(effect) * statues.factor(effect)


## The tree's bonus of this effect plus the statues'.
func _bonus(effect: StringName) -> float:
	return tree.bonus(effect) + statues.bonus(effect)


func _hire_price(first: int, hired: int) -> int:
	return maxi(1, roundi(first * pow(rules.hire_growth, hired) * tree.factor(&"hire_price")))


## The level of every item, by its name, and the tree by node id, so that adding items or nodes
## later keeps old saves working.
func to_save() -> Dictionary:
	var saved: Dictionary = {
		"tree": tree.to_save(), "building": tree.jobs_to_save(), "statues": statues.to_save()
	}
	for name: String in Item.keys():
		saved[name] = level(Item[name])
	return saved


## Takes over levels saved by `to_save`; unknown names are skipped, and no level goes past the last
## one or past the most gremlins there can be. A save from before the tree gets its tools, helmets
## and fist as the nodes that replaced them.
func load_save(data: Dictionary) -> void:
	_levels.fill(0)
	statues.load_save(data.get("statues", {}))
	for name: String in Item.keys():
		var item: Item = Item[name]
		var wanted: int = maxi(int(data.get(name, 0)), 0)
		if is_hire(item):
			wanted = mini(wanted, rules.max_gremlins - gremlins())
		else:
			wanted = mini(wanted, rules.cart_prices.size())
		_levels[item] = wanted
	var saved_tree: Dictionary = data.get("tree", {})
	if data.has("tree"):
		tree.load_save(saved_tree)
		tree.load_jobs(data.get("building", []))
		return
	tree.load_save({})
	for old: String in OLD_ITEMS:
		tree.set_level(OLD_ITEMS[old], int(data.get(old, 0)))
