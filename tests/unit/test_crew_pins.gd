extends GutTest
## Spec 07 §10 (#123): the level pins (`CrewPins`), who the `Foreman` pins, and what sending a
## raccoon away gives back (`Upgrades.send_away`), without a scene.

const RICH: int = 10_000_000

var _pins: CrewPins


func before_each() -> void:
	_pins = CrewPins.new()


func test_pins_count_per_kind_and_level_and_never_more_than_there_are() -> void:
	assert_true(_pins.change(&"hauler", 3, 1, 2))
	assert_true(_pins.change(&"hauler", 3, 1, 2))
	assert_false(_pins.change(&"hauler", 1, 1, 2), "only two haulers")
	assert_false(_pins.can_add(&"hauler", 2))
	assert_eq(_pins.at(&"hauler", 3), 2)
	assert_eq(_pins.total(&"hauler"), 2)
	assert_eq(_pins.of(&"hauler", 5), PackedInt32Array([0, 0, 0, 2, 0]))
	assert_eq(_pins.at(&"smasher", 3), 0, "kinds are apart")
	assert_true(_pins.change(&"hauler", 3, -1, 2))
	assert_false(_pins.change(&"smasher", 0, -1, 5), "never below none")
	assert_false(_pins.change(&"golem", 0, 1, 5), "golems work on the ground")


func test_after_a_raccoon_left_the_deepest_pins_come_off_first() -> void:
	_pins.change(&"smasher", 0, 1, 9)
	_pins.change(&"smasher", 2, 1, 9)
	_pins.change(&"smasher", 4, 1, 9)
	_pins.change(&"smasher", 4, 1, 9)
	_pins.fit(&"smasher", 2)
	assert_eq(_pins.of(&"smasher", 5), PackedInt32Array([1, 0, 1, 0, 0]))
	_pins.fit(&"smasher", 5)
	assert_eq(_pins.total(&"smasher"), 2, "fitting never adds")


func test_pins_survive_saving_and_an_old_save_pins_nothing() -> void:
	_pins.change(&"smasher", 1, 1, 9)
	_pins.change(&"big_gremlin", 2, 1, 9)
	var again: CrewPins = CrewPins.new()
	again.load_save(_pins.to_save())
	assert_eq(again.of(&"smasher", 3), _pins.of(&"smasher", 3))
	assert_eq(again.of(&"big_gremlin", 3), _pins.of(&"big_gremlin", 3))
	again.load_save({})
	assert_eq(again.total(&"smasher"), 0)


func test_the_foreman_pins_who_goes_there_already_then_the_last_hired() -> void:
	var crew: Array[Gremlin] = []
	for i: int in 5:
		crew.append(autofree(Gremlin.new(Color.WHITE, null)))
	crew[1].goal = 2
	Foreman.pin(crew, PackedInt32Array([0, 0, 2]))
	assert_eq(crew[1].pinned, 2, "it was going there already")
	assert_eq(crew[4].pinned, 2, "then the last hired")
	for i: int in [0, 2, 3]:
		assert_eq(crew[i].pinned, -1)
	assert_eq(crew[4].goal, 2, "sent there")
	# One less: one of them is free again, the other stays.
	Foreman.pin(crew, PackedInt32Array([0, 0, 1]))
	var pinned: Array = crew.filter(func(each: Gremlin) -> bool: return each.pinned == 2)
	assert_eq(pinned.size(), 1)
	assert_eq(pinned[0], crew[1], "who was pinned first stays")


func test_sending_one_away_frees_its_room_and_gives_back_half_its_last_price() -> void:
	var gear: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	var stock: Stock = Stock.new()
	stock.diamonds = RICH
	assert_eq(gear.send_away(Upgrades.Item.SMASHER), -1, "the first smasher stays")
	assert_eq(gear.send_away(Upgrades.Item.SMASHER, stock), -1)
	assert_true(gear.buy(Upgrades.Item.SMASHER, stock))
	var last: int = gear.price(Upgrades.Item.SMASHER)
	assert_true(gear.buy(Upgrades.Item.SMASHER, stock))
	var hired: int = gear.gremlins()
	var before: int = stock.diamonds
	var arrived: int = stock.arrived
	var back: int = gear.send_away(Upgrades.Item.SMASHER, stock)
	assert_eq(back, floori(last * Main.SHOP.send_away_share))
	assert_eq(stock.diamonds, before + back)
	assert_eq(stock.arrived, arrived, "the percentage does not move")
	assert_eq(gear.gremlins(), hired - 1, "its room is free")
	assert_eq(gear.level(Upgrades.Item.SMASHER), 1)
	assert_eq(gear.price(Upgrades.Item.SMASHER), last, "hiring again costs what it cost")
