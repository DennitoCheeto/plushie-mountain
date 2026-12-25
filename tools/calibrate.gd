extends SceneTree
## Works out every price from a timetable (spec 08c §7): the balance model buys in the order of today's
## prices, the purchases spread over `hours` and coming faster towards the end, and each price is what
## the yard earned since the purchase before. Writes them into data/. Run it, then run it once more
## (the order may have moved), then check with the balance tests.
##   Godot_..._console.exe --headless --path . -s tools/calibrate.gd -- hours=2.9

const SHOP_PATH: String = "res://data/shop_rules.tres"
const TREE_PATH: String = "res://data/skill_tree.tres"
const MACHINES_PATH: String = "res://data/machines.tres"
## The nearer to 0, the more the purchases crowd towards the end.
const EVEN: float = 0.75
const FIRST_SECONDS: float = 15.0

var _hours: float = 2.9
var _count: int = 369


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("hours="):
			_hours = arg.get_slice("=", 1).to_float()
	var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(Main.SHOP, Main.TREE))
	model.pace = _time_of
	var bought: Array[Dictionary] = model.play(60.0 * 3600.0, 0.25, false)
	print("%d purchases, the last after %.0f min" % [bought.size(), bought[-1]["at"] / 60.0])
	_write(bought)
	quit()


## When the purchase after `done` others is made.
func _time_of(done: int) -> float:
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
	# The first hauler, smasher, bear and so on keep their price: the fit is how fast they rise.
	var haulers: float = _growth(by_name.get("HAULER", []), Main.SHOP.hauler_price, Main.SHOP.start_hires)
	var smashers: float = _growth(by_name.get("SMASHER", []), Main.SHOP.smasher_price, Main.SHOP.start_hires)
	# A smasher costs at most about three haulers (spec 08c §6): both rise alike.
	var both: float = minf(haulers, smashers)
	shop = _set_line(shop, "hauler_growth", "%.4f" % both)
	shop = _set_line(shop, "smasher_growth", "%.4f" % (both * 1.003))
	for kind: Array in [["BIG", "big_gremlin"], ["GOLEM", "golem"], ["TRUCK", "truck"], ["DIGGER", "digger"], ["CATAPULT", "catapult"]]:
		var lines: Array = by_name.get(kind[0], [])
		if lines.is_empty():
			continue
		var first: int = maxi(_round(lines[0]["price"] / lines[0]["hire_factor"] if kind[0] in ["BIG", "GOLEM"] else lines[0]["price"]), 5)
		shop = _set_line(shop, kind[1] + "_price", str(first))
		shop = _set_line(shop, kind[1] + "_growth", "%.4f" % _growth(lines, first, 0))
	for kind: Array in [["CART", "cart_prices"], ["TRUCK_LEVEL", "truck_level_prices"], ["DIGGER_LEVEL", "digger_level_prices"], ["CATAPULT_LEVEL", "catapult_level_prices"]]:
		var prices: Array[int] = []
		for each: Dictionary in by_name.get(kind[0], []):
			prices.append(maxi(_round(each["price"]), 5 if prices.is_empty() else prices[-1]))
		if not prices.is_empty():
			shop = _set_line(shop, kind[1], "Array[int](%s)" % str(prices))
	_store(SHOP_PATH, shop)


## The growth of `first * growth ^ n` that stays under most of the hires `lines` (a quarter are
## cheaper): the first `cheap` ones cost `start_hire_share` of it and say little about the growth, and
## the tree's cheaper hires are taken out.
func _growth(lines: Array, first: float, cheap: int) -> float:
	var slopes: Array[float] = []
	for n: int in range(maxi(cheap, 1), lines.size()):
		var price: float = maxf(lines[n]["price"], 1.0)
		if "hire_factor" in lines[n] and lines[n]["name"] in ["SMASHER", "HAULER", "BIG", "GOLEM"]:
			price /= lines[n]["hire_factor"]
		slopes.append(log(maxf(price / first, 1.0)) / n)
	if slopes.is_empty():
		return 1.1
	slopes.sort()
	return maxf(exp(slopes[slopes.size() / 4]), 1.02)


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
