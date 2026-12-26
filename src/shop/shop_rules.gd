class_name ShopRules
extends Resource
## Prices of the Crew and Machines menus (data/shop_rules.tres). In the lists, the first number is
## for level 1, the second for level 2, and so on; the number of prices is the number of levels.
## What the skill tree does is in data/skill_tree.tres.

@export_group("Hiring")
@export var smasher_price: int = 20
@export var hauler_price: int = 15
## Spec 08b §7 (A7): a quicker start. The first this many smashers and haulers each cost this share of
## their price in era 1.
@export var start_hires: int = 0
@export var start_hire_share: float = 1.0
## What a hire costs as the crew grows (spec 08c §6): the first of a job costs its `*_price`; its
## curve holds the price of hire `curve_every`, twice that, and so on, and in between the price rises
## by the same factor each time. Past the last number it rises on as before. A table, not one growth
## factor: income rises far too unevenly for that (`tools/calibrate.gd` writes it).
@export var curve_every: int = 4
@export var smasher_curve: Array[int] = [85, 360]
@export var hauler_curve: Array[int] = [27, 73]
## Gremlins the game starts with, the room there is at the start (the skill tree adds more), and
## the most there can ever be.
@export var start_gremlins: int = 2
@export var start_room: int = 6
@export var max_gremlins: int = 200
## Every bought upgrade makes junk pay this share more (spec 08c §3, choice A).
@export var upgrade_pays: float = 0.025
## A raccoon sent away (spec 07 §10) gives back this share of what the last one of its kind cost.
@export var send_away_share: float = 0.5
## The big gremlin and the junk golem: the era that opens each (a dark silhouette until then), the
## first one's price and how much more each next one costs.
@export var big_gremlin_era: int = 2
@export var big_gremlin_price: int = 400
@export var big_gremlin_curve: Array[int] = [1700]
@export var golem_era: int = 3
@export var golem_price: int = 1100
@export var golem_curve: Array[int] = [4700]

@export_group("Vehicles")
@export var cart_era: int = 2
@export var cart_prices: Array[int] = [120, 600]
## What a hauler pushes holds so many things, on top of what its paws carry: the wheelbarrow every
## hauler has from the start (spec 08 §4), then the cart of level 1, 2, ...
@export var cart_extra_carry: Array[int] = [9, 12, 17]
## Filling it takes this many times as long as the wheelbarrow (`CrewRules.load_seconds`): a wagon
## holds far more, so loading stays worth hands even when the belt is close (#149).
@export var cart_load_times: Array[float] = [1.0, 1.0, 1.0]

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

@export_group("Catapults")
## Catapults fling their own gremlin up the mountain; bought and levelled like trucks.
@export var catapult_era: int = 3
@export var catapult_price: int = 60000
@export var catapult_growth: float = 1.6
@export var catapult_most: int = 3
@export var catapult_level_prices: Array[int] = [80000, 150000]
@export var catapult_level_names: Array[String] = ["Longer arm", "Spring winch"]
## At level 0, 1, 2, ...: how many columns behind the foot of the mountain the gremlin lands at
## most, how wide the crater it blasts is (pixels), the most things it knocks loose, and the
## seconds the arm takes to reload.
@export var catapult_reach_columns: Array[int] = [14, 26, 26]
@export var catapult_radius: Array[float] = [150.0, 220.0, 220.0]
@export var catapult_things: Array[int] = [30, 60, 60]
@export var catapult_reload_seconds: Array[float] = [7.0, 7.0, 3.5]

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

@export_group("Top speeds")
## Spec 07 §7: the fastest raccoons may look, as a factor of their bare speed. Upgrades past it
## (the tree, statues) do not make them faster: walking and climbing past it make loads bigger by
## what is left over, swinging past it makes every hit knock loose more.
@export var walk_top: float = 2.2
@export var climb_top: float = 2.0
## The shortest swing, as a share of the bare swing (tool factors multiply below 1).
@export var swing_top: float = 0.45

@export_group("Your fist")
## The circle around the pointer before any fist is bought, in pixels; the fist nodes add to it.
@export var hand_radius: float = 40.0
## The things one punch takes at most with 0, 1, 2, ... levels of the nodes that make its circle wider
## (the fists and shockwaves), on average: 1.5 is now one, now two. Rested, the fist stays worth about
## 10 smashers (spec 08 §4).
@export var fist_most: Array[float] = [1.0, 1.5]
## At a pile the fist grabs a handful instead (spec 08b §5, choice 2A): `grab_times` as many things as a
## punch takes, in `grab_pull` times as long. A tired fist only grabs what its punch would take.
@export var grab_times: float = 3.0
@export var grab_pull: float = 4.0
## A fist that does nothing gets this many seconds of full punches back in `rest_seconds`; the
## stamina nodes make more of the first and less of the second.
@export var stamina_seconds: float = 8.0
@export var rest_seconds: float = 6.0
## A tired fist's punch takes this many times as long and loosens this share of the things (at least
## one): worth about one smasher.
@export var tired_pull: float = 6.0
@export var tired_share: float = 0.5

@export_group("Builders")
## Pink builder gremlins at the base in era 1, 2, 3, ... They are not hired and need no room.
@export var builders: Array[int] = [3, 5, 7]


## How many builders live at the base in this era.
func builders_in(era: int) -> int:
	if builders.is_empty():
		return 0
	return builders[clampi(era, 1, builders.size()) - 1]


## Things the wheelbarrow (level 0) or the cart of this level holds.
func cart_holds(level: int) -> int:
	if cart_extra_carry.is_empty():
		return 0
	return cart_extra_carry[clampi(level, 0, cart_extra_carry.size() - 1)]


## Loading a full cart of `level` takes this many times as long as a wheelbarrow.
func cart_load_time(level: int) -> float:
	if cart_load_times.is_empty():
		return 1.0
	return cart_load_times[clampi(level, 0, cart_load_times.size() - 1)]


## The prices of the levels of a kind of vehicle (&"truck", &"digger", &"catapult").
func level_prices(kind: StringName) -> Array[int]:
	match kind:
		&"truck":
			return truck_level_prices
		&"digger":
			return digger_level_prices
	return catapult_level_prices


## The name of a level of a kind of vehicle ("Bigger bed"), or "" past the last one.
func level_name(kind: StringName, level: int) -> String:
	var names: Array[String] = catapult_level_names
	if kind == &"truck":
		names = truck_level_names
	elif kind == &"digger":
		names = digger_level_names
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


## A catapult's numbers with this many levels bought: {"reach", "radius", "things", "reload"}.
func catapult_at(level: int) -> Dictionary:
	var at: int = clampi(level, 0, catapult_radius.size() - 1)
	return {
		"reach": catapult_reach_columns[mini(at, catapult_reach_columns.size() - 1)],
		"radius": catapult_radius[at],
		"things": catapult_things[mini(at, catapult_things.size() - 1)],
		"reload": catapult_reload_seconds[mini(at, catapult_reload_seconds.size() - 1)],
	}


## The price of the hire after `index` others of a job whose first costs `first` and whose prices go
## on as `curve` says, before any discount.
func curve_price(first: int, curve: Array[int], index: int) -> float:
	if curve.is_empty():
		return first
	var part: int = mini(floori(float(index) / curve_every), curve.size() - 1)
	var from: float = first if part == 0 else float(curve[part - 1])
	var ratio: float = curve[part] / maxf(from, 1.0)
	return from * pow(ratio, float(index - part * curve_every) / curve_every)
