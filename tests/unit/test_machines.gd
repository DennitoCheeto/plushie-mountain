extends GutTest
## Spec 08 §5 (#148): the machines of the pit have levels, bought one by one in the order of
## data/machines.tres. The data is checked too, a new machine is only a new entry there, and what an
## older save bought in the skill tree becomes machine levels.

const RICH: int = 100_000_000

var _gear: Upgrades
var _machines: Machines
var _stock: Stock


func before_each() -> void:
	_gear = Upgrades.new(Main.SHOP, Main.TREE)
	_machines = _gear.machines
	_stock = Stock.new()
	_stock.diamonds = RICH


func test_the_data_is_sound() -> void:
	var taken: Dictionary[StringName, bool] = {}
	for id: StringName in _gear.tree.ids():
		taken[id] = true
	for each: Machine in Upgrades.MACHINES.machines:
		# The "Next" line and the hints know nodes, machines and levels by their names alone.
		assert_false(taken.has(each.id), "two things are called " + each.id)
		taken[each.id] = true
		for text: String in [each.title, each.line, each.full]:
			assert_false(text.is_empty(), each.id)
			assert_true(PixelFont.can_write(text), text)
		if each.is_vehicle():
			assert_has(Upgrades.Item.keys(), each.item)
			assert_true(each.level_item.is_empty() or Upgrades.Item.has(each.level_item), each.id)
			assert_true(
				each.steps.is_empty(), each.id + ": a vehicle's levels are in the shop rules"
			)
			continue
		assert_has(PixelArt.MILESTONE_NAMES, String(each.picture), each.id)
		assert_gt(each.steps.size(), 0, each.id)
		for need: StringName in each.needs:
			assert_not_null(_machines.machine(need), each.id + " needs an unknown machine")
			assert_between(each.needs[need], 1, _machines.machine(need).steps.size(), each.id)
		var last: MachineStep = null
		var values: Dictionary[StringName, float] = {}
		for step: MachineStep in each.steps:
			assert_false(taken.has(step.id), "two things are called " + step.id)
			taken[step.id] = true
			assert_true(step.effect in MachineStep.FACTORS + MachineStep.BONUSES, step.id)
			assert_gt(step.value, values.get(step.effect, 0.0), step.id + ": more than before")
			values[step.effect] = step.value
			assert_ne(MachineText.value(step), step.title, step.id + " says what it does")
			for text: String in [step.title, MachineText.value(step)]:
				assert_true(PixelFont.can_write(text), text)
			if last != null:
				assert_gte(step.era, last.era, step.id + " does not wait behind a later era")
				assert_gt(step.price, last.price, step.id + " costs more than the one before")
			last = step


func test_the_levels_are_bought_one_by_one_in_order_and_paid() -> void:
	assert_eq(_machines.level(&"shaft"), 0)
	assert_eq(_machines.next_step(&"shaft").id, &"depth_1")
	var price: int = _machines.price(&"shaft")
	_stock.diamonds = price - 1
	assert_false(_gear.machines.level_up(&"shaft", _stock), "one diamond short")
	assert_eq(_stock.diamonds, price - 1, "and nothing is paid")
	_stock.diamonds = price
	watch_signals(_gear)
	assert_true(_gear.machines.level_up(&"shaft", _stock))
	assert_signal_emitted(_gear, "changed")
	assert_eq(_stock.diamonds, 0)
	assert_eq(_machines.level(&"shaft"), 1)
	assert_eq(_machines.next_step(&"shaft").id, &"depth_2")


func test_machines_open_with_what_they_need_and_with_their_era() -> void:
	assert_true(_machines.is_open(&"shaft"))
	assert_false(_gear.machines.level_up(&"lift", _stock), "no ladders without a shaft")
	assert_eq_deep(_machines.missing(&"lift"), {&"shaft": 1})
	assert_true(_gear.machines.level_up(&"shaft", _stock))
	assert_true(
		_gear.machines.level_up(&"lift", _stock), "at once, while the shaft is still being dug"
	)
	assert_true(_machines.missing(&"belt").is_empty())
	assert_true(_gear.machines.level_up(&"belt", _stock), "the hand-cranked belt")
	assert_false(_gear.machines.level_up(&"belt", _stock), "the motor waits for the garage")
	_gear.tree.set_level(&"workshop", 1)
	assert_true(_gear.machines.level_up(&"belt", _stock))
	assert_true(_machines.missing(&"depth_belts").is_empty())
	assert_true(_gear.machines.level_up(&"depth_belts", _stock), "era 2 since #149")
	assert_false(_machines.is_open(&"depth_belts"), "longer ones wait for era 3")


func test_every_machine_can_be_levelled_to_its_end() -> void:
	_stock.diamonds = 100 * RICH
	_gear.tree.load_save({"workshop": 1, "factory": 1})
	var bought: int = 0
	while not _machines.next_ids().is_empty():
		assert_true(_gear.machines.level_up(_machines.next_ids()[0], _stock))
		bought += 1
	for id: StringName in _machines.ids():
		assert_true(_machines.is_maxed(id), id)
		assert_eq(_machines.price(id), -1, id)
		assert_false(_gear.machines.level_up(id, _stock), id)
		assert_eq(MachineText.next(_machines, id), "", id)
	assert_eq(
		bought,
		47,
		"18 old tree nodes (32), 15 more belts (#149), 6 depths (#150); 6 longer belts (#242)"
	)


## Spec 08d (#242): "Longer belts" has 6 levels instead of 17; an 08c save keeps what it reached.
func test_a_save_with_the_old_longer_belts_keeps_the_longest_reach() -> void:
	var old: PackedStringArray = []
	for i: int in 17:
		old.append("longer_%d" % (i + 1))
	_machines.load_save({"bought": old})
	var saved: Dictionary = _machines.to_save()
	assert_eq(saved["bought"].size(), 6, "the levels that are left")
	assert_has(Array(saved["bought"]), "longer_6", "the far end")
	_machines.load_save(saved)
	assert_eq(_machines.to_save(), saved, "saved and loaded again")


func test_a_depth_works_only_once_it_is_dug_and_quick_builders_dig_faster() -> void:
	watch_signals(_machines)
	assert_true(_gear.machines.level_up(&"shaft", _stock))
	assert_eq(_machines.level(&"shaft"), 1, "bought")
	assert_eq(_machines.bonus(&"depths"), 0.0, "not dug yet")
	assert_false(_machines.stands(&"depth_1"))
	var seconds: float = _machines.step_named(&"depth_1").build_seconds
	_gear.machines.tick(seconds / 2.0)
	assert_almost_eq(_machines.progress(&"shaft"), 0.5, 0.001)
	assert_almost_eq(_machines.seconds_left(&"shaft"), seconds / 2.0, 0.001)
	_gear.machines.tick(seconds / 2.0)
	assert_signal_emitted_with_parameters(_machines, "finished", [&"shaft"])
	assert_eq(_machines.bonus(&"depths"), 1.0)
	assert_eq(_machines.progress(&"shaft"), -1.0)
	_gear.tree.set_level(&"quick_builders", 1)
	assert_true(_gear.machines.level_up(&"shaft", _stock))
	var bare: float = _machines.step_named(&"depth_2").build_seconds
	var quick: float = _gear.tree.factor(&"build")
	assert_almost_eq(_machines.seconds_left(&"shaft"), bare * quick, 0.001)


func test_a_machine_says_what_it_does_now_and_next() -> void:
	assert_eq(MachineText.now(_machines, &"belt"), "nothing yet")
	assert_eq(
		MachineText.next(_machines, &"belt"), "Hand-cranked belt: one slow belt, cranked by hand"
	)
	GearKit.give(_gear, {"crank_belt": 1})
	assert_eq(MachineText.now(_machines, &"belt"), "one slow belt, cranked by hand")
	GearKit.give(_gear, {"belt": 2, "fast_belt": 1})
	assert_eq(MachineText.now(_machines, &"belt"), "2 motor belts, belt speed x1.5")


func test_what_was_bought_and_is_being_dug_comes_back() -> void:
	for id: StringName in [&"shaft", &"lift", &"lift", &"belt", &"shaft"]:
		assert_true(_gear.machines.level_up(id, _stock))
	_gear.machines.tick(5.0)
	var again: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	again.load_save(_gear.to_save())
	assert_eq_deep(again.to_save(), _gear.to_save())
	assert_eq(again.machines.level(&"lift"), 2)
	assert_eq(again.machines.unbuilt(&"shaft"), 2)
	assert_almost_eq(again.machines.progress(&"shaft"), _machines.progress(&"shaft"), 0.0001)
	# Unknown steps, steps that were never bought and broken entries are skipped.
	var broken: Dictionary = _machines.to_save()
	broken["bought"].append("warp_drive")
	broken["building"].append_array([["depth_5", 3.0], ["lift_1", 3.0], ["warp_drive", 1.0], 7])
	again.machines.load_save(broken)
	assert_eq_deep(again.machines.to_save(), _machines.to_save())


func test_what_an_old_save_bought_in_the_tree_becomes_exactly_those_levels() -> void:
	# As a spec 07 save has it: no "machines", the nodes in the tree, Level 3 still being dug. The
	# player bought the fast winch but never climbing, so the card has a gap.
	var old: Dictionary = {
		"tree":
		{
			"workshop": 1,
			"big_mallet": 1,
			"level_1": 1,
			"level_2": 1,
			"level_3": 1,
			"ladders": 1,
			"lift": 2,
			"fast_lift": 2,
			"crank_belt": 1,
			"belt": 1,
		},
		"building": [["level_3", 12.0]],
	}
	_gear.load_save(old)
	assert_eq(_gear.tree.level(&"workshop"), 1, "the rest of the tree stays")
	assert_eq(_machines.level(&"shaft"), 3)
	assert_eq(_machines.bonus(&"depths"), 2.0, "the third is still being dug")
	assert_almost_eq(_machines.seconds_left(&"shaft"), 12.0, 0.001)
	assert_eq(_machines.bonus(&"lifts"), 2.0)
	var second: float = _machines.step_named(&"winch_2").value
	assert_eq(_machines.factor(&"lift_speed"), second, "both winches")
	assert_eq(_machines.factor(&"climb"), 1.0, "nothing is given away either")
	assert_eq(_machines.level(&"lift"), 5)
	assert_eq(_machines.next_step(&"lift").id, &"climb_1", "the gap is filled first")
	assert_eq(_machines.bonus(&"belts"), 1.0)
	assert_eq(_machines.level(&"belt"), 2)


func test_every_level_of_the_old_nodes_became_its_own_machine_level() -> void:
	var became: Dictionary[StringName, bool] = {}
	for node: StringName in Machines.OLD_NODES:
		assert_null(_gear.tree.node(node), "%s is no longer in the tree" % node)
		for step: StringName in Machines.OLD_NODES[node]:
			assert_not_null(_machines.step_named(step), step)
			assert_false(became.has(step), "%s came from two levels" % step)
			became[step] = true
	assert_eq(Machines.OLD_NODES.size(), 18)
	assert_eq(became.size(), 32)


func test_a_new_machine_is_only_a_new_entry_in_the_data() -> void:
	var step: MachineStep = MachineStep.new()
	step.id = &"magnet_1"
	step.title = "Big magnet"
	step.price = 10
	step.effect = &"lift_load"
	step.value = 7.0
	var magnet: Machine = Machine.new()
	magnet.id = &"magnet"
	magnet.title = "Magnet"
	magnet.picture = &"pipe"
	magnet.steps = [step]
	var rules: MachineRules = MachineRules.new()
	rules.machines = Upgrades.MACHINES.machines + ([magnet] as Array[Machine])
	_gear.machines = Machines.new(rules, _gear.tree)
	var page: MachinesPage = MachinesPage.new(_gear, Income.new(), _stock)
	add_child_autofree(page)
	page.refresh()
	assert_eq(page.cards.size(), Upgrades.MACHINES.machines.size() + 1, "it has its card")
	assert_true(_gear.machines.level_up(&"magnet", _stock))
	assert_eq(_gear.machines.bonus(&"lift_load"), 7.0, "and it works")
