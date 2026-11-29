class_name ShopRules
extends Resource
## Prices and what each purchase does (data/shop_rules.tres). In the lists, the first number is for
## level 1, the second for level 2, and so on; the number of prices is the number of levels.

@export_group("Hiring")
@export var smasher_price: int = 20
@export var hauler_price: int = 15
## Each hire of the same job costs this many times the one before.
@export var hire_growth: float = 1.28
## Gremlins the game starts with, and the most there can be.
@export var start_gremlins: int = 2
@export var max_gremlins: int = 40

@export_group("Helmets")
@export var helmet_prices: Array[int] = [60, 250, 900]
## The chance to be bonked, and the time seeing stars, are multiplied by this.
@export var helmet_bonk_factor: Array[float] = [0.6, 0.35, 0.15]
@export var helmet_daze_factor: Array[float] = [0.7, 0.45, 0.25]

@export_group("Tools")
@export var tool_prices: Array[int] = [80, 350, 1200]
## Winding up, leaping and hopping back take this many times as long.
@export var tool_time_factor: Array[float] = [0.85, 0.7, 0.55]
## Things one hit knocks loose, on top of the bare number.
@export var tool_extra_things: Array[int] = [1, 1, 2]

@export_group("Carts")
@export var cart_prices: Array[int] = [120, 600]
## Things a hauler carries, on top of the bare number.
@export var cart_extra_carry: Array[int] = [3, 7]

@export_group("Your fist")
@export var fist_prices: Array[int] = [40, 200, 800]
## Pulling a thing loose takes this many times as long.
@export var fist_pull_factor: Array[float] = [0.75, 0.55, 0.4]
## Everything reachable this close to the pointer comes loose too, in pixels.
@export var fist_radius: Array[float] = [50.0, 85.0, 130.0]
## The most extra things one punch knocks loose.
@export var fist_most: int = 12
