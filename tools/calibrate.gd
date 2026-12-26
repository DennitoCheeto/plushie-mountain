extends SceneTree
## Works out every price from a timetable (spec 08c §7): the balance model buys in the order of today's
## prices, the purchases spread over `hours` and coming faster towards the end, and each price is what
## the yard earned since the purchase before. Writes them into data/. Run it, then run it once more
## (the order may have moved), then check with the balance tests.
##   Godot_..._console.exe --headless --path . -s tools/calibrate.gd -- hours=5.2
## A play with the written prices is faster than the paced one: at 5.2 the mountain is empty after 2.9 h.

const SHOP_PATH: String = "res://data/shop_rules.tres"
const TREE_PATH: String = "res://data/skill_tree.tres"
const MACHINES_PATH: String = "res://data/machines.tres"
## The nearer to 0, the more the purchases crowd towards the end.
const EVEN: float = 0.75
const FIRST_SECONDS: float = 15.0
const LEAST_GROWTH: float = 1.02

var _hours: float = 5.2
var _count: int = 369
## Hires among the purchases, and hires made so far.
var _hires: int = 198
var _model: Balance
## Purchases made so far.
var _done: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("hours="):
			_hours = arg.get_slice("=", 1).to_float()
	_model = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(Main.SHOP, Main.TREE))
	_model.pace = _time_of
	_model.choose = _choose
	var bought: Array[Dictionary] = _model.play(60.0 * 3600.0, 0.25, false)
	print("%d purchases, the last after %.0f min" % [bought.size(), bought[-1]["at"] / 60.0])
	_write(bought)
	quit()


## What the paced play buys: hires spread evenly among the upgrades, sooner when a job is short, and
## always for the job that brings less; the upgrades in the order of today's prices. So the order does
## not hang on the prices this works out, and one run is enough.
func _choose(next: Dictionary[String, int]) -> String:
	var upgrade: String = ""
	for name: String in next:
		if not name in BalanceTargets.HIRE_NAMES and (upgrade == "" or next[name] < next[upgrade]):
			upgrade = name
	var hire: String = _hire(next)
	var hired: int = _model.gear.gremlins() - _model.gear.rules.start_gremlins
	var behind: bool = hired * _count < _done * _hires
	var short: bool = Shortage.is_carrying_short(_model) or Shortage.is_smashing_short(_model)
	if hire != "" and (upgrade == "" or behind or short):
		return hire
	return upgrade


## Which hire a player takes: the job with fewer of them (it is the cheaper one), unless the other
## job is short; now and then a big gremlin or a golem instead of a smasher.
func _hire(next: Dictionary[String, int]) -> String:
	var smashers: int = _model.gear.level(Upgrades.Item.SMASHER)
	var hauling: bool = _model.gear.level(Upgrades.Item.HAULER) <= smashers
	if Shortage.is_carrying_short(_model):
		hauling = true
	elif Shortage.is_smashing_short(_model):
		hauling = false
	var wanted: String = "HAULER" if hauling else "SMASHER"
	if not hauling:
		for other: Array in [["GOLEM", Upgrades.Item.GOLEM, 8], ["BIG", Upgrades.Item.BIG, 6]]:
			if next.has(other[0]) and _model.gear.level(other[1]) * other[2] < smashers:
				wanted = other[0]
	return wanted if next.has(wanted) else ""


func _time_of(done: int) -> float:
	_done = done
	var share: float = float(done + 1) / _count
	var part: float = (-EVEN + sqrt(EVEN * EVEN + 4.0 * (1.0 - EVEN) * share)) / (2.0 * (1.0 - EVEN))
	return FIRST_SECONDS + part * _hours * 3600.0


func _write(bought: Array[Dictionary]) -> void:
	var by_name: Dictionary[String, Array] = {}
	for each: Dictionary in bought:
		by_name.get_or_add(each["name"], []).append(each)
	var tree: String = FileAccess.get_file_as_string(TREE_PATH)
	for node: SkillNode in Main.TREE.nodes:
		var lines: Array = by_name.get(String(node.id), [])
		if lines.size() != node.prices.size() or lines.is_empty():
			continue
		var prices: Array[int] = []
		for i: int in lines.size():
			var base: float = lines[i]["price"] / Main.TREE.era_growth(node.era, lines[i]["era"])
			prices.append(maxi(_round(base), 5 if i == 0 else prices[i - 1]))
		tree = _set_after(tree, 'id = &"%s"' % node.id, "prices = Array[int]", "prices = Array[int](%s)" % str(prices))
	_store(TREE_PATH, tree)
	var machines: String = FileAccess.get_file_as_string(MACHINES_PATH)
	for name: String in by_name:
		if machines.contains('id = &"%s"' % name):
			var price: int = maxi(_round(by_name[name][0]["price"]), 5)
			machines = _set_after(machines, 'id = &"%s"' % name, "price = ", "price = %d" % price)
	_store(MACHINES_PATH, machines)
	var shop: String = FileAccess.get_file_as_string(SHOP_PATH)
	# The first hauler and smasher keep their price. Each job has its own curve, by how many of it
	# there are: carriers are needed in far greater numbers early on, so the tenth smasher comes much
	# later than the tenth hauler. Bought at the same time, both cost about the same (spec 08c §6).
	for kind: Array in [["HAULER", "hauler", Main.SHOP.hauler_price], ["SMASHER", "smasher", Main.SHOP.smasher_price]]:
		var curve: Array[int] = _curve(by_name.get(kind[0], []), kind[2])
		shop = _set_line(shop, kind[1] + "_curve", "Array[int](%s)" % str(curve))
	for kind: Array in [["BIG", "big_gremlin"], ["GOLEM", "golem"]]:
		var lines: Array = by_name.get(kind[0], [])
		if lines.is_empty():
			continue
		var first: int = maxi(_round(lines[0]["price"] / lines[0]["hire_factor"]), 5)
		shop = _set_line(shop, kind[1] + "_price", str(first))
		shop = _set_line(shop, kind[1] + "_curve", "Array[int](%s)" % str(_curve(lines, first)))
	for kind: Array in [["TRUCK", "truck"], ["DIGGER", "digger"], ["CATAPULT", "catapult"]]:
		var lines: Array = by_name.get(kind[0], [])
		if lines.is_empty():
			continue
		var first: int = maxi(_round(lines[0]["price"]), 5)
		shop = _set_line(shop, kind[1] + "_price", str(first))
		shop = _set_line(shop, kind[1] + "_growth", "%.4f" % _growth(lines, first))
	for kind: Array in [["CART", "cart_prices"], ["TRUCK_LEVEL", "truck_level_prices"], ["DIGGER_LEVEL", "digger_level_prices"], ["CATAPULT_LEVEL", "catapult_level_prices"]]:
		var prices: Array[int] = []
		for each: Dictionary in by_name.get(kind[0], []):
			prices.append(maxi(_round(each["price"]), 5 if prices.is_empty() else prices[-1]))
		if not prices.is_empty():
			shop = _set_line(shop, kind[1], "Array[int](%s)" % str(prices))
	_store(SHOP_PATH, shop)


## The curve of `ShopRules.curve_price` through the paced prices of the hires `lines`, the tree's
## cheaper hires taken out: at each point the middle price of the hires around it, never rising by
## less than `LEAST_GROWTH` a hire.
func _curve(lines: Array, first: float) -> Array[int]:
	var every: int = Main.SHOP.curve_every
	var half: int = floori(every / 2.0)
	var curve: Array[int] = []
	var before: float = first
	var at: int = every
	while at - half < lines.size():
		var around: Array[float] = []
		for n: int in range(at - half, mini(at + half + 1, lines.size())):
			around.append(lines[n]["price"] / lines[n]["hire_factor"])
		around.sort()
		before = maxf(around[floori(around.size() / 2.0)], before * pow(LEAST_GROWTH, every))
		curve.append(_round(before))
		at += every
	return curve


## The growth of `first * growth ^ n` that stays under most of the vehicles `lines` (a quarter are
## cheaper).
func _growth(lines: Array, first: float) -> float:
	var slopes: Array[float] = []
	for n: int in range(1, lines.size()):
		slopes.append(log(maxf(lines[n]["price"] / first, 1.0)) / n)
	if slopes.is_empty():
		return 1.1
	slopes.sort()
	return maxf(exp(slopes[floori(slopes.size() / 4.0)]), 1.02)


## Two figures that count.
func _round(value: float) -> int:
	if value < 100.0:
		return roundi(value)
	var unit: float = pow(10.0, floorf(log(value) / log(10.0)) - 1.0)
	return roundi(roundf(value / unit) * unit)


## Replaces the first line starting with `key` after `anchor`.
func _set_after(text: String, anchor: String, key: String, line: String) -> String:
	var from: int = text.find("\n" + key, text.find(anchor))
	var to: int = text.find("\n", from + 1)
	return text.left(from + 1) + line + text.substr(to)


func _set_line(text: String, key: String, value: String) -> String:
	var from: int = text.find("\n%s = " % key)
	var to: int = text.find("\n", from + 1)
	return text.left(from + 1) + "%s = %s" % [key, value] + text.substr(to)


func _store(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
