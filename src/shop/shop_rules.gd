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
@export var truck_era: int = 3
@export var catapult_era: int = 3
@export var digger_era: int = 3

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
