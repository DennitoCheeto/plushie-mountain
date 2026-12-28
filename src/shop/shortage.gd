class_name Shortage
extends RefCounted
## Spec 08c §2: there are two jobs, smashing and carrying. When one is short, how many hires, one at a
## time, fix it, and what they cost (measured on the balance model).

## A job is short when the other one brings more than this many times as much.
const SHORT_BY: float = 1.25
## A shortage that more hires than this do not fix counts as not fixed.
const MOST_HIRES: int = 30


## {"hires" (0 when no job is short), "seconds" (of income they cost together)} for `model` as it
## stands. Nobody is really hired.
static func measure(model: Balance) -> Dictionary:
	var gear: Upgrades = model.gear
	var item: Upgrades.Item = Upgrades.Item.HAULER
	var short: Callable = is_carrying_short.bind(model)
	if not is_carrying_short(model):
		item = Upgrades.Item.SMASHER
		short = is_smashing_short.bind(model)
	var had: int = gear.level(item)
	var earned: float = model.income()
	var cost: float = 0.0
	var hires: int = 0
	while hires < MOST_HIRES and short.call():
		cost += gear._hire_price(item, had + hires)
		hires += 1
		gear._levels[item] = had + hires
	gear._levels[item] = had
	return {"hires": hires, "seconds": cost / maxf(earned, 1e-9)}


## What comes loose and has to be carried, a second.
static func _to_carry(model: Balance) -> float:
	return model.dig_rate() * (1.0 - model.caught_share())


## What the haulers alone, and a grabbing fist, can carry a second.
static func _carried(model: Balance) -> float:
	return model._haul_rate(model.haulers()) + model._grab_rate()


## Piles grow.
static func is_carrying_short(model: Balance) -> bool:
	return _to_carry(model) > _carried(model) * SHORT_BY


## Piles are gone.
static func is_smashing_short(model: Balance) -> bool:
	return _carried(model) > _to_carry(model) * SHORT_BY


## Carrying brings less than what comes loose, by however little.
static func is_hauling_behind(model: Balance) -> bool:
	return _to_carry(model) > _carried(model)
