class_name Balance
extends RefCounted
## A rough model of the economy: how fast diamonds come in for the crew and gear bought so far, and
## a player who always buys the cheapest next thing. The balance check plays it through the data to
## prove the next purchase is never far away (spec 04 §9).

## Seconds a hauler spends at the pile per thing it picks up (stepping from thing to thing).
const PICKUP_SECONDS: float = 0.6
## Share of the time a smasher really smashes (bonks, walking back to its spot).
const SMASH_SHARE: float = 0.8
## The pile lies about this far from the foot of the mountain, towards home.
const PILE_BEFORE_FACE: float = 150.0

var crew: CrewRules
var mountain: MountainRules
var camp: CampRules
var gear: Upgrades
## When each building last stood during `play`, by node id, in seconds.
var finished_at: Dictionary[String, float] = {}


func _init(
	new_crew: CrewRules, new_mountain: MountainRules, new_camp: CampRules, new_gear: Upgrades
) -> void:
	crew = new_crew
	mountain = new_mountain
	camp = new_camp
	gear = new_gear


func smashers() -> int:
	return 1 + gear.level(Upgrades.Item.SMASHER)


func haulers() -> int:
	return 1 + gear.level(Upgrades.Item.HAULER)


## How far a hauler walks from the pile to the press.
func road() -> float:
	return mountain.face_x - PILE_BEFORE_FACE - crew.home_x


## One hauler's round trip: there and back, and picking up a full load.
func trip_seconds() -> float:
	var speed: float = crew.walk_speed * gear.walk_factor()
	return 2.0 * road() / speed + gear.carry(crew.carry) * PICKUP_SECONDS


## Things all haulers and trucks bring home per second.
func haul_rate() -> float:
	return haulers() * gear.carry(crew.carry) / trip_seconds() + truck_rate()


## Things all trucks bring home per second: there and back, loading a full bed (the driver, and
## the diggers, each filling one truck at a time) and tipping it.
func truck_rate() -> float:
	var trucks: int = gear.level(Upgrades.Item.TRUCK)
	if trucks == 0:
		return 0.0
	var bed: float = gear.rules.truck_bed(gear.level(Upgrades.Item.TRUCK_LEVEL))
	var loading: float = 1.0 / crew.truck_load_seconds
	var diggers: int = mini(gear.level(Upgrades.Item.DIGGER), trucks)
	loading += (
		float(diggers)
		/ trucks
		* gear.rules.digger_bucket(gear.level(Upgrades.Item.DIGGER_LEVEL))
		/ crew.scoop_seconds
	)
	var trip: float = (
		2.0 * road() / gear.rules.truck_speed(gear.level(Upgrades.Item.TRUCK_LEVEL))
		+ bed / loading
		+ crew.tip_seconds
	)
	return trucks * bed / trip


## Things all smashers, big gremlins, junk golems and catapults knock loose per second.
func smash_rate() -> float:
	var swing: float = crew.windup_seconds + crew.leap_seconds + crew.back_seconds
	swing *= gear.tool_time_factor()
	var per_hit: float = gear.things_per_hit(crew.things_per_hit)
	per_hit *= 1.0 + gear.mega_chance() * (gear.tree.rules.mega_hit_times - 1)
	var bigs: float = gear.level(Upgrades.Item.BIG) * gear.big_things(crew.big_things_per_hit)
	bigs /= swing * crew.big_swing_factor
	var golems: float = gear.level(Upgrades.Item.GOLEM) * Golem.most_for(crew, gear)
	golems /= crew.stomp_seconds
	var flung: float = 0.0
	var catapults: int = gear.level(Upgrades.Item.CATAPULT)
	if catapults > 0:
		var numbers: Dictionary = gear.rules.catapult_at(gear.level(Upgrades.Item.CATAPULT_LEVEL))
		flung = catapults * float(numbers["things"])
		flung /= Catapult.cycle_seconds(crew, numbers["reload"])
	return (smashers() * per_hit / swing + bigs + golems + flung) * SMASH_SHARE


## What one thing is worth on average, before the press.
func mean_worth() -> float:
	var total: float = 0.0
	var kinds: Array[ThingKind] = ThingBook.junk()
	for kind: ThingKind in kinds:
		total += camp.worth_of(kind.id)
	return total / kinds.size()


## Diamonds per second: what is knocked loose and carried home, through the press.
func income() -> float:
	return minf(smash_rate(), haul_rate()) * mean_worth() * gear.press_factor()


## Everything that could be bought next, by its name: hires, carts, skill tree nodes.
func next_purchases() -> Dictionary[String, int]:
	var next: Dictionary[String, int] = {}
	for item: Upgrades.Item in Upgrades.Item.values():
		if gear.is_open(item) and not gear.is_maxed(item):
			next[Upgrades.Item.keys()[item]] = gear.price(item)
	for id: StringName in gear.tree.next_ids():
		next[String(id)] = gear.tree.price(id)
	return next


## Plays until nothing is left to buy or `limit` seconds have passed, always buying the cheapest
## next thing as soon as it can be paid. Each purchase: {"at", "name", "price", "wait" (seconds
## since the purchase before), "income" (diamonds per second after it)}.
func play(limit: float, step: float = 0.25) -> Array[Dictionary]:
	var bought: Array[Dictionary] = []
	var stock: Stock = Stock.new()
	var money: float = 0.0
	var last: float = 0.0
	var time: float = 0.0
	# The first load arrives after one walk home.
	var first_load: float = road() / crew.walk_speed
	while time < limit:
		var next: Dictionary[String, int] = next_purchases()
		if next.is_empty() and not gear.tree.is_building():
			break
		if next.is_empty():
			# Everything bought: only what the builders finish opens more.
			time += step
			_tick_builds(step, time)
			money += income() * step
			continue
		var cheapest: String = next.keys()[0]
		for name: String in next:
			if next[name] < next[cheapest]:
				cheapest = name
		if money >= next[cheapest]:
			stock.diamonds = floori(money)
			_buy(cheapest, stock)
			money -= next[cheapest]
			(
				bought
				. append(
					{
						"at": time,
						"name": cheapest,
						"price": next[cheapest],
						"wait": time - last,
						"income": income(),
					}
				)
			)
			last = time
			continue
		time += step
		_tick_builds(step, time)
		if time >= first_load:
			money += income() * step
	return bought


func _buy(name: String, stock: Stock) -> void:
	if name in Upgrades.Item.keys():
		gear.buy(Upgrades.Item[name], stock)
	else:
		gear.buy_node(StringName(name), stock)


## The builders work on; whatever stands is noted with its time.
func _tick_builds(step: float, time: float) -> void:
	var done: Array[StringName] = []
	var note: Callable = func(id: StringName) -> void: done.append(id)
	gear.tree.finished.connect(note)
	gear.tree.tick(step)
	gear.tree.finished.disconnect(note)
	for id: StringName in done:
		finished_at[String(id)] = time
