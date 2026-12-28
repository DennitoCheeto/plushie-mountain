extends SceneTree
## Works out every price from a timetable (spec 08c §7). tools/timetable.txt says when each upgrade and
## machine level comes ("name@minute", a name once for each of its levels), `CREW_AT` how big the crew is
## by then. The balance model buys exactly in that order at those times, and each price is what the yard
## earned since the purchase before, so that a play that buys the cheapest next thing follows the same
## timetable. Writes the prices into data/; then check with the balance tests.
##   Godot_..._console.exe --headless --path . -s tools/calibrate.gd -- stretch=1.0
## `stretch` makes every time of the timetable this many times as late.

const SHOP_PATH: String = "res://data/shop_rules.tres"
const TREE_PATH: String = "res://data/skill_tree.tres"
const MACHINES_PATH: String = "res://data/machines.tres"
const TIMETABLE_PATH: String = "res://tools/timetable.txt"
## [minute, raccoons]: how big the crew is when, straight lines in between.
const CREW_AT: Array[Vector2] = [
	Vector2(0.0, 2.0),
	Vector2(1.0, 6.0),
	Vector2(3.0, 11.0),
	Vector2(8.0, 20.0),
	Vector2(15.0, 29.0),
	Vector2(22.0, 28.0),
	Vector2(30.0, 29.0),
	Vector2(45.0, 38.0),
	Vector2(60.0, 39.0),
	Vector2(90.0, 70.0),
	Vector2(120.0, 90.0),
	Vector2(142.0, 128.0),
	Vector2(150.0, 172.0),
	Vector2(157.0, 200.0),
]
## Purchases the timetable names no time for come this many seconds apart, after the last one.
const LEFT_OVER_SECONDS: float = 5.0
## No purchase comes more than this long after the one before, so that no price is many minutes of income
## (something that has to wait for room or a building lets the ones after it come early).
const LONGEST_GAP: float = 40.0
## Haulers a smasher costs at most.
const SMASHER_HAULERS: float = 2.8

var _stretch: float = 1.0
var _model: Balance
## {"at" (seconds), "name" ("" for a hire)}, in order, the bought ones taken out.
var _queue: Array[Dictionary] = []
## The entry of `_queue` chosen last, and when it is due.
var _picked: int = -1
var _due: float = 0.0
## When the last purchase was made.
var _last: float = 0.0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("stretch="):
			_stretch = arg.get_slice("=", 1).to_float()
	_read_timetable()
	_model = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(Main.SHOP, Main.TREE))
	_model.pace = func(_done: int) -> float: return _due
	_model.choose = _choose
	_model.taken = _take
	var bought: Array[Dictionary] = _model.play(60.0 * 3600.0, 0.25, true)
	var line: Array = [bought.size(), bought[-1]["at"] / 60.0, _model.empty_at / 60.0]
	print("%d purchases, the last after %.0f min, the mountain empty after %.0f min" % line)
	_write(bought)
	quit()


func _read_timetable() -> void:
	for word: String in FileAccess.get_file_as_string(TIMETABLE_PATH).split("\n"):
		for entry: String in word.split(" ", false):
			var at: float = entry.get_slice("@", 1).to_float() * 60.0 * _stretch
			_queue.append({"at": at, "name": entry.get_slice("@", 0)})
	var start: float = CREW_AT[0].y
	var hired: int = 1
	for i: int in range(1, CREW_AT.size()):
		var from: Vector2 = CREW_AT[i - 1]
		var to: Vector2 = CREW_AT[i]
		while start + hired <= to.y:
			var minute: float = lerpf(from.x, to.x, (start + hired - from.y) / (to.y - from.y))
			_queue.append({"at": minute * 60.0 * _stretch, "name": ""})
			hired += 1
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] < b["at"])


## The first entry of the timetable that can be bought now.
func _choose(next: Dictionary[String, int]) -> String:
	for i: int in _queue.size():
		var name: String = _queue[i]["name"]
		if name == "":
			name = _hire(next)
		if name != "" and next.has(name):
			_picked = i
			_due = minf(_queue[i]["at"], _last + LONGEST_GAP)
			return name
	_picked = -1
	var left: Array = next.keys()
	if left.is_empty():
		return ""
	_due += LEFT_OVER_SECONDS
	return left[0]


func _take(_name: String, time: float) -> void:
	_last = time
	if _picked >= 0:
		_queue.remove_at(_picked)
		_picked = -1


## Which hire a player takes: haulers while carrying is behind, else smashers, now and then a big gremlin or a golem instead of a smasher.
func _hire(next: Dictionary[String, int]) -> String:
	var smashers: int = _model.gear.level(Upgrades.Item.SMASHER)
	var hauling: bool = Shortage.is_hauling_behind(_model)
	var wanted: String = "HAULER" if hauling else "SMASHER"
	if not hauling:
		for other: Array in [["GOLEM", Upgrades.Item.GOLEM, 8], ["BIG", Upgrades.Item.BIG, 6]]:
			if next.has(other[0]) and _model.gear.level(other[1]) * other[2] < smashers:
				wanted = other[0]
	return wanted if next.has(wanted) else ""


## The prices paid, by name. They never fall (`Balance.pace`), so a player who buys the cheapest thing
## first buys in this order, at these times.
func _prices(bought: Array[Dictionary]) -> Dictionary[String, Array]:
	var by_name: Dictionary[String, Array] = {}
	for each: Dictionary in bought:
		by_name.get_or_add(each["name"], []).append(each)
	return by_name


func _write(bought: Array[Dictionary]) -> void:
	var by_name: Dictionary[String, Array] = _prices(bought)
	var tree: String = FileAccess.get_file_as_string(TREE_PATH)
	for node: SkillNode in Main.TREE.nodes:
		var lines: Array = by_name.get(String(node.id), [])
		if lines.size() != node.prices.size() or lines.is_empty():
			if not node.prices.is_empty():
				print("not priced: %s, %d of %d" % [node.id, lines.size(), node.prices.size()])
			continue
		var prices: Array[int] = []
		for i: int in lines.size():
			var growth: float = Main.TREE.era_growth(node.era, lines[i]["era"])
			prices.append(_round(lines[i]["price"] / growth))
		var key: String = "prices = Array[int]"
		tree = _set_after(tree, 'id = &"%s"' % node.id, key, "%s(%s)" % [key, str(prices)])
	_store(TREE_PATH, tree)
	var machines: String = FileAccess.get_file_as_string(MACHINES_PATH)
	# Each level of a machine costs more than the one before, in the order of its levels.
	for machine: Machine in _model.gear.machines.rules.machines:
		var last: int = 0
		for step: MachineStep in machine.steps:
			var price: int = step.price
			if by_name.has(String(step.id)):
				var lines: Array = by_name[String(step.id)]
				var growth: float = Main.TREE.era_growth(step.era, lines[0]["era"])
				price = _round(lines[0]["price"] / growth)
			if price <= last:
				price = _round(last * 1.02)
			last = price
			var anchor: String = 'id = &"%s"' % step.id
			machines = _set_after(machines, anchor, "price = ", "price = %d" % price)
	_store(MACHINES_PATH, machines)
	_write_shop(by_name)


func _write_shop(by_name: Dictionary[String, Array]) -> void:
	var shop: String = FileAccess.get_file_as_string(SHOP_PATH)
	var kinds: Array[Array] = [
		["HAULER", "hauler"],
		["SMASHER", "smasher"],
		["BIG", "big_gremlin"],
		["GOLEM", "golem"],
		["TRUCK", "truck"],
		["DIGGER", "digger"],
		["CATAPULT", "catapult"],
	]
	_cap_smashers(by_name)
	var haulers: Array[int] = []
	for kind: Array in kinds:
		var prices: Array[int] = []
		for each: Dictionary in by_name.get(kind[0], []):
			# The tree's cheaper hires taken out.
			var factor: float = each["hire_factor"] if kind[0] in BalanceTargets.HIRE_NAMES else 1.0
			prices.append(_round(each["price"] / factor))
		if prices.is_empty():
			continue
		if kind[0] == "SMASHER":
			_cap_by_place(prices, haulers)
		if kind[0] == "HAULER":
			haulers = prices
		shop = _set_line(shop, kind[1] + "_price", str(prices[0]))
		var rest: Array[int] = prices.slice(1)
		if rest.is_empty():
			rest = [prices[0]]
		shop = _set_line(shop, kind[1] + "_curve", "Array[int](%s)" % str(rest))
	var lists: Array[Array] = [
		["CART", "cart_prices"],
		["TRUCK_LEVEL", "truck_level_prices"],
		["DIGGER_LEVEL", "digger_level_prices"],
		["CATAPULT_LEVEL", "catapult_level_prices"],
	]
	for kind: Array in lists:
		var prices: Array[int] = []
		for each: Dictionary in by_name.get(kind[0], []):
			prices.append(_round(each["price"]))
		if prices.size() < (Main.SHOP.get(kind[1]) as Array).size():
			print("not priced: %s, %d bought" % [kind[0], prices.size()])
		elif not prices.is_empty():
			shop = _set_line(shop, kind[1], "Array[int](%s)" % str(prices))
	_store(SHOP_PATH, shop)


## Spec 08c §6: a smasher costs about three haulers at most: at most `SMASHER_HAULERS` times the first
## hauler that costs more than the smasher before it (the hauler a cheapest-first player has next).
func _cap_smashers(by_name: Dictionary[String, Array]) -> void:
	var before: float = 0.0
	for each: Dictionary in by_name.get("SMASHER", []):
		for hauler: Dictionary in by_name.get("HAULER", []):
			var price: float = hauler["price"] / hauler["hire_factor"]
			if price >= before:
				each["price"] = minf(each["price"], SMASHER_HAULERS * price * each["hire_factor"])
				break
		before = each["price"] / each["hire_factor"]


## Spec 08c §6: the n-th smasher costs at most about three times the n-th hauler.
func _cap_by_place(smashers: Array[int], haulers: Array[int]) -> void:
	for i: int in mini(smashers.size(), haulers.size()):
		smashers[i] = mini(smashers[i], floori(2.9 * haulers[i]))


## Three figures count.
func _round(value: float) -> int:
	if value < 1000.0:
		return roundi(value)
	var unit: float = pow(10.0, floorf(log(value) / log(10.0)) - 2.0)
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
