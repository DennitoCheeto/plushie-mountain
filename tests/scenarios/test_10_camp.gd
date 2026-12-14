extends GutTest
## Spec 04 (#46): things that arrive at the base go into the junk press and become diamonds, worth
## what their kind is worth; there are no buttons anywhere; the percentage counts only what arrived
## and only goes up; big numbers are shown short.

## Home right next to the mountain, so that loads arrive quickly (the long road is test_09).
const SHORT_ROAD_HOME: float = 90.0

var _main: Main
## Diamonds the deliveries should have made, by the worth of each kind in the data file.
var _expected: int = 0
var _loads: Array[Array] = []


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	_expected = 0
	_loads.clear()
	_main.hauler.delivered.connect(_on_delivered)


func test_the_base_is_a_camp_with_a_press() -> void:
	assert_not_null(_main.camp)
	assert_eq(_main.camp.position, Vector2(SHORT_ROAD_HOME, Main.RULES.ground_y))
	assert_false(_main.camp.is_pressing())


func test_what_arrives_is_pressed_into_diamonds_by_its_worth() -> void:
	var several: Callable = func() -> bool: return _loads.size() >= 3
	# It loads faster than the smasher digs, so it goes home with small loads.
	_main.crew.load_seconds = 1.0
	Engine.time_scale = 3.0
	assert_true(await wait_until(several, 90.0), "three loads never came home")
	Engine.time_scale = 1.0
	assert_eq(_main.stock.diamonds, _expected)
	assert_gt(_main.stock.diamonds, 0)
	for cargo: Array in _loads:
		for kind: StringName in cargo:
			assert_true(Main.CAMP.worth.has(kind), "a delivered thing forgot its kind: '%s'" % kind)
	assert_eq(_main.diamonds_label.text, Short.number(_main.stock.diamonds))


func test_the_press_shakes_and_diamonds_pop_out() -> void:
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	var cargo: Array[StringName] = [&"book", &"car"]
	_main._on_delivered(cargo)
	assert_true(_main.camp.is_pressing())
	assert_eq(_main.camp.pops.size(), Main.CAMP.worth_of_load(cargo))
	assert_eq(_main.camp.puffs.size(), 1)
	# They pop out one after the other, so the last one lives a little longer.
	await wait_seconds(Camp.DIAMOND_SECONDS + Camp.MOST_PER_PRESS * 0.08 + 0.2)
	assert_false(_main.camp.is_pressing())
	assert_eq(_main.camp.pops.size(), 0, "the diamonds are gone again")


func test_there_are_no_buttons_anywhere() -> void:
	assert_false("buttons" in _main.stock, "no button money left")
	_main.stock.diamonds += 1000
	_main._on_delivered([&"sock"] as Array[StringName])
	for text: String in _shown_texts(_main):
		assert_false(text.to_lower().contains("button"), "still says buttons: " + text)
	assert_eq(_main.diamonds_label.text, Short.number(_main.stock.diamonds))


func test_the_percentage_counts_only_arrivals_and_only_goes_up() -> void:
	_main.stock.diamonds += 1_000_000
	var before: String = _main.percent_label.text
	assert_true(_main.buy(Upgrades.Item.SMASHER))
	assert_true(_main.buy_node(&"helmets"))
	assert_eq(_main.percent_label.text, before, "spending does not change it")
	var last: int = 0
	var wrong: int = 0
	for frame: int in 6000:
		if frame >= 600 and last > 0:
			break
		await wait_process_frames(1)
		if _main.stock.arrived < last:
			wrong += 1
		last = _main.stock.arrived
		if frame % 30 == 0 and _main.upgrades.can_buy(Upgrades.Item.HAULER, _main.stock.diamonds):
			_main.buy(Upgrades.Item.HAULER)
	assert_eq(wrong, 0)
	assert_gt(last, 0)
	var expected: String = Percent.text(_main.stock.arrived, _main.mountain.grid.total)
	assert_eq(_main.percent_label.text, "Mountain removed: " + expected)


func test_big_numbers_are_shown_short() -> void:
	_main.stock.diamonds = 1_234_567 - Main.CAMP.worth_of(&"button")
	_main._on_delivered([&"button"] as Array[StringName])
	assert_eq(_main.diamonds_label.text, "1.2M")


func _on_delivered(kinds: Array[StringName]) -> void:
	_loads.append(kinds)
	_expected += Main.CAMP.worth_of_load(kinds)


## Every text on a label or a button under `node`.
func _shown_texts(node: Node) -> Array[String]:
	var texts: Array[String] = []
	for child: Node in node.get_children():
		if child is Label:
			texts.append((child as Label).text)
		elif child is Button:
			texts.append((child as Button).text)
		texts.append_array(_shown_texts(child))
	return texts
