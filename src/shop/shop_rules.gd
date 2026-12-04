class_name ShopRules
extends Resource
## Prices of the Crew and Vehicles menus (data/shop_rules.tres). In the lists, the first number is
## for level 1, the second for level 2, and so on; the number of prices is the number of levels.
## What the skill tree does is in data/skill_tree.tres.

@export_group("Hiring")
@export var smasher_price: int = 20
@export var hauler_price: int = 15
## Each hire of the same job costs this many times the one before.
@export var hire_growth: float = 1.28
## Gremlins the game starts with, the room there is at the start (the skill tree adds more), and
## the most there can ever be.
@export var start_gremlins: int = 2
@export var start_room: int = 6
@export var max_gremlins: int = 200
## The big gremlin and the junk golem: the era that opens each (a dark silhouette until then), the
## first one's price and how much more each next one costs.
@export var big_gremlin_era: int = 2
@export var big_gremlin_price: int = 400
@export var big_gremlin_growth: float = 1.2
@export var golem_era: int = 3
@export var golem_price: int = 3000
@export var golem_growth: float = 1.2

@export_group("Vehicles")
@export var cart_era: int = 2
@export var cart_prices: Array[int] = [120, 600]
## Things a hauler carries, on top of the bare number.
@export var cart_extra_carry: Array[int] = [3, 7]
@export var catapult_era: int = 3

@export_group("Trucks")
## Trucks are bought one at a time (a convoy grows), up to `truck_most`; each costs `truck_growth`
## times the one before. Their levels make every truck better: one price and one name per level.
@export var truck_era: int = 3
@export var truck_price: int = 20000
@export var truck_growth: float = 1.3
@export var truck_most: int = 8
@export var truck_level_prices: Array[int] = [40000, 90000, 160000]
@export var truck_level_names: Array[String] = ["Bigger bed", "Turbo engine", "Giant bed"]
## Things one truck carries, and how fast it drives (pixels per second): at level 0, 1, 2, ...
@export var truck_beds: Array[int] = [30, 60, 60, 110]
@export var truck_speeds: Array[float] = [450.0, 450.0, 750.0, 750.0]

@export_group("Diggers")
## Diggers need a truck to scoop into. Bought and levelled like trucks.
@export var digger_era: int = 3
@export var digger_price: int = 30000
@export var digger_growth: float = 1.4
@export var digger_most: int = 4
@export var digger_level_prices: Array[int] = [50000, 120000]
@export var digger_level_names: Array[String] = ["Bigger bucket", "Huge bucket"]
## Things one scoop takes, at level 0, 1, 2, ...
@export var digger_buckets: Array[int] = [8, 14, 22]

@export_group("Your fist")
## The most extra things one punch knocks loose (the shockwave raises it).
@export var fist_most: int = 12

@export_group("Builders")
## Pink builder gremlins at the base in era 1, 2, 3, ... They are not hired and need no room.
@export var builders: Array[int] = [3, 5, 7]


## How many builders live at the base in this era.
func builders_in(era: int) -> int:
	if builders.is_empty():
		return 0
	return builders[clampi(era, 1, builders.size()) - 1]


## The prices of the truck levels, or of the digger levels.
func level_prices(trucks: bool) -> Array[int]:
	return truck_level_prices if trucks else digger_level_prices


## The name of a truck level ("Bigger bed") or a digger level, or "" past the last one.
func level_name(trucks: bool, level: int) -> String:
	var names: Array[String] = truck_level_names if trucks else digger_level_names
	return names[level] if level >= 0 and level < names.size() else ""


## Things one truck carries with this many levels bought.
func truck_bed(level: int) -> int:
	return truck_beds[clampi(level, 0, truck_beds.size() - 1)]


## How fast trucks drive with this many levels bought, in pixels per second.
func truck_speed(level: int) -> float:
	return truck_speeds[clampi(level, 0, truck_speeds.size() - 1)]


## Things one scoop of a digger takes with this many levels bought.
func digger_bucket(level: int) -> int:
	return digger_buckets[clampi(level, 0, digger_buckets.size() - 1)]
