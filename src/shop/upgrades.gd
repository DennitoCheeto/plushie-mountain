class_name Upgrades
extends RefCounted
## What the player has bought, what the next level costs, and what it does to the crew and the fist.

## Something was bought; its level is already raised.
signal bought(item: Item)

enum Item { SMASHER, HAULER, HELMET, TOOL, CART, FIST }

var rules: ShopRules

var _levels: Array[int] = []


func _init(new_rules: ShopRules) -> void:
	rules = new_rules
	_levels.resize(Item.size())
	_levels.fill(0)


## How often it was bought (for hiring: how many were hired).
func level(item: Item) -> int:
	return _levels[item]


## Gremlins in the crew, the first ones included.
func gremlins() -> int:
	return rules.start_gremlins + level(Item.SMASHER) + level(Item.HAULER)


## True when it cannot be bought any more: every level is bought, or the crew is full.
func is_maxed(item: Item) -> bool:
	if _is_hire(item):
		return gremlins() >= rules.max_gremlins
	return level(item) >= _prices(item).size()


## What the next level costs, or -1 when there is none.
func price(item: Item) -> int:
	if is_maxed(item):
		return -1
	match item:
		Item.SMASHER:
			return roundi(rules.smasher_price * pow(rules.hire_growth, level(item)))
		Item.HAULER:
			return roundi(rules.hauler_price * pow(rules.hire_growth, level(item)))
	return _prices(item)[level(item)]


func can_buy(item: Item, diamonds: int) -> bool:
	return not is_maxed(item) and diamonds >= price(item)


## Pays for the next level out of `stock`. False (and nothing changes) when that is not possible.
func buy(item: Item, stock: Stock) -> bool:
	if not can_buy(item, stock.diamonds) or not stock.spend(price(item)):
		return false
	_levels[item] += 1
	bought.emit(item)
	return true


## The chance to be bonked is multiplied by this.
func bonk_factor() -> float:
	return _step(rules.helmet_bonk_factor, Item.HELMET, 1.0)


## Seeing stars lasts this many times as long.
func daze_factor() -> float:
	return _step(rules.helmet_daze_factor, Item.HELMET, 1.0)


## A smasher's swing takes this many times as long.
func tool_time_factor() -> float:
	return _step(rules.tool_time_factor, Item.TOOL, 1.0)


func things_per_hit(bare: int) -> int:
	var extra: int = 0 if level(Item.TOOL) == 0 else rules.tool_extra_things[level(Item.TOOL) - 1]
	return bare + extra


func carry(bare: int) -> int:
	var extra: int = 0 if level(Item.CART) == 0 else rules.cart_extra_carry[level(Item.CART) - 1]
	return bare + extra


## Pulling a thing loose by hand takes this many times as long.
func pull_factor() -> float:
	return _step(rules.fist_pull_factor, Item.FIST, 1.0)


## How far around the pointer a punch reaches, in pixels; 0 before the first fist.
func fist_radius() -> float:
	return _step(rules.fist_radius, Item.FIST, 0.0)


func _is_hire(item: Item) -> bool:
	return item == Item.SMASHER or item == Item.HAULER


func _prices(item: Item) -> Array[int]:
	match item:
		Item.HELMET:
			return rules.helmet_prices
		Item.TOOL:
			return rules.tool_prices
		Item.CART:
			return rules.cart_prices
		Item.FIST:
			return rules.fist_prices
	return []


## The value for the bought level, or `bare` before the first one.
func _step(values: Array[float], item: Item, bare: float) -> float:
	return bare if level(item) == 0 else values[level(item) - 1]


## The level of every item, by its name, so that adding items later keeps old saves working.
func to_save() -> Dictionary:
	var saved: Dictionary = {}
	for name: String in Item.keys():
		saved[name] = level(Item[name])
	return saved


## Takes over levels saved by `to_save`; unknown names are skipped, and no level goes past the last
## one or past a full crew.
func load_save(data: Dictionary) -> void:
	_levels.fill(0)
	for name: String in Item.keys():
		var item: Item = Item[name]
		var wanted: int = maxi(data.get(name, 0), 0)
		if not _is_hire(item):
			wanted = mini(wanted, _prices(item).size())
		else:
			wanted = mini(wanted, rules.max_gremlins - gremlins())
		_levels[item] = wanted
