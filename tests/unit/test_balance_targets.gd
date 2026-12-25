extends GutTest
## Spec 08 §4-§6 (#143): the balance check plays the whole mountain, once without the fist and once
## with a busy one, reports every minute what the spec asks for, and holds the targets in
## data/balance_targets.tres that are switched on.

const TARGETS: BalanceTargets = preload("res://data/balance_targets.tres")
## Long enough to bring the whole mountain home.
const WHOLE_PLAY: float = 60.0 * 3600.0
## Every this many minutes one line of the report is printed once everything is bought.
const LATE_LINES: int = 30

## The whole plays, by name: {"model", "bought"}.
var _plays: Dictionary[String, Dictionary] = {}


func before_all() -> void:
	for busy: bool in [false, true]:
		var model: Balance = _new_model()
		model.busy_fist = busy
		var bought: Array[Dictionary] = model.play(WHOLE_PLAY, 0.25, true)
		_plays["busy fist" if busy else "no fist"] = {"model": model, "bought": bought}


func _new_model() -> Balance:
	return Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(Main.SHOP, Main.TREE))


## Prints a play: every purchase, every minute, and when things ran out.
func _report(name: String) -> void:
	var model: Balance = _plays[name]["model"]
	for each: Dictionary in _plays[name]["bought"]:
		var buy: Array = [each["at"], each["wait"], each["name"], each["price"], each["income"]]
		var pays: String = "opens" if each["opens"] else "%+.1f %%" % (each["gain"] * 100.0)
		buy.append_array([pays, each["limit"], ", ".join(each["cheap"])])
		gut.p("%5.0f s  wait %4.0f s  %-14s %6d  (%.2f diamonds/s, %s, limit %s) cheap: %s" % buy)
	gut.p(
		(
			"--- %s: minute, haulers per smasher, crew's share, walk to belt, mountain gone, fist"
			% name
		)
	)
	for each: Dictionary in model.snapshots:
		var minute: int = roundi(each["at"] / 60.0)
		if each["at"] > model.bought_out_at and minute % LATE_LINES != 0:
			continue
		var line: Array = [minute, each["needed"], each["share"] * 100.0, each["to_belt"]]
		line.append_array(
			[each["gone"] * 100.0, each["rested"], each["tired"], each["best"] * 100.0]
		)
		(
			gut
			. p(
				(
					"%4d min  %5.1f haulers  crew %3.0f %%  walk %4.0f s  gone %5.1f %%  fist %4.1f / %.1f (best %3.0f %%)"
					% line
				)
			)
		)
	var ends: Dictionary[String, float] = {
		"the tree is bought out": model.tree_done_at,
		"nothing is left to buy": model.bought_out_at,
		"the open levels are dug out": model.reach_end_at,
		"the whole mountain is gone": model.empty_at,
	}
	for what: String in ends:
		var at: float = ends[what] / 60.0
		var gone: float = _gone_at(model, ends[what]) * 100.0
		gut.p("%s: %s after %.0f min, %.0f %% gone" % [name, what, at, gone])


## The share of the mountain gone at about this time.
func _gone_at(model: Balance, time: float) -> float:
	var minute: int = clampi(floori(time / 60.0), 0, model.snapshots.size() - 1)
	return model.snapshots[minute]["gone"] if time < model.empty_at else 1.0


func test_the_report_has_every_minute_of_the_whole_mountain() -> void:
	for name: String in _plays:
		_report(name)
		var model: Balance = _plays[name]["model"]
		var late: int = 0
		for i: int in model.snapshots.size():
			late += int(absf(model.snapshots[i]["at"] - i * 60.0) > Balance.PLAY_ON_STEP)
		assert_eq(late, 0, "%s: a snapshot every minute" % name)
		assert_gt(model.bought_out_at, 0.0, "%s: it says when nothing is left to buy" % name)
		assert_eq(model.bought_out_at, maxf(model.bought_out_at, model.tree_done_at))
		assert_true(model.next_purchases().is_empty(), "%s: and nothing is" % name)
		assert_gt(model.empty_at, model.bought_out_at, "%s: it plays on to the end" % name)
		assert_almost_eq(model.removed, model.total(), 1.0, "%s: 100 %%" % name)
		assert_gt(model.reach_end_at, 0.0, "%s: it says when the levels are dug out" % name)


## The targets: those switched on must hold, the others only say how far off they are. Once both
## plays meet one, its switch must go on, so that it stays met.
func test_the_targets_that_are_switched_on_hold() -> void:
	for target: StringName in BalanceTargets.ALL:
		var missed: int = 0
		for name: String in _plays:
			var model: Balance = _plays[name]["model"]
			var found: Array[String] = TARGETS.misses(target, model, _plays[name]["bought"])
			var first: String = "met" if found.is_empty() else found[0]
			gut.p("%s, %s: %d misses, first: %s" % [target, name, found.size(), first])
			missed += found.size()
			if target == BalanceTargets.PAYS:
				assert_lte(found.size(), TARGETS.pays_misses, "%s: fewer pay off now" % name)
			if TARGETS.is_on(target):
				assert_eq(found.size(), 0, "%s, %s: %s" % [target, name, first])
		if not TARGETS.is_on(target):
			assert_gt(missed, 0, "%s is met now: switch it on in balance_targets.tres" % target)


func test_a_play_that_misses_a_target_is_caught() -> void:
	var good: Dictionary = {
		"at": 3600.0, "needed": 3.0, "share": 0.8, "belt": true, "to_belt": 10.0
	}
	good.merge({"rested": 10.0, "tired": 1.0})
	var bad: Dictionary[StringName, Array] = {
		BalanceTargets.HAULERS:
		[{"needed": 1.9}, {"needed": 5.1}, {"needed": 5.1, "belt": false, "to_belt": 60.0}],
		BalanceTargets.CREW: [{"share": 0.74}, {"share": 0.1, "at": 30.0 * 60.0}],
		BalanceTargets.WALK: [{"to_belt": 15.5}],
		BalanceTargets.FIST: [{"rested": 4.0}, {"rested": 37.0}, {"tired": 0.1}, {"tired": 5.0}],
	}
	var fine: Dictionary[StringName, Dictionary] = {
		BalanceTargets.CREW: {"share": 0.1, "at": 29.0 * 60.0},
		BalanceTargets.WALK: {"belt": false, "to_belt": 60.0},
		BalanceTargets.HAULERS: {"needed": 5.1, "to_belt": 15.5},
	}
	var model: Balance = _new_model()
	for target: StringName in bad:
		model.snapshots = [good, good.merged(fine.get(target, {}), true)]
		assert_eq(TARGETS.misses(target, model, []).size(), 0, "%s is met" % target)
		for change: Dictionary in bad[target]:
			model.snapshots = [good, good.merged(change, true)]
			assert_eq(TARGETS.misses(target, model, []).size(), 1, "%s: %s" % [target, change])


func test_a_play_with_the_wrong_pace_is_caught() -> void:
	var model: Balance = _new_model()
	var hire: Dictionary = {
		"at": 60.0, "wait": 170.0, "name": "HAULER", "price": 300, "income": 10.0
	}
	var slow: Dictionary = hire.merged({"wait": 181.0}, true)
	assert_eq(TARGETS.misses(BalanceTargets.WAIT, model, [hire]).size(), 0)
	assert_eq(TARGETS.misses(BalanceTargets.WAIT, model, [hire, slow]).size(), 1, "a long wait")
	assert_eq(TARGETS.misses(BalanceTargets.HIRES, model, [hire]).size(), 0)
	for price: int in [190, 610]:
		var wrong: Dictionary = hire.merged({"price": price}, true)
		assert_eq(TARGETS.misses(BalanceTargets.HIRES, model, [hire, wrong]).size(), 1, "a hire")
	for hours: float in [-1.0, 2.2, 3.6, 3.0]:
		model.tree_done_at = hours * 3600.0
		var found: int = TARGETS.misses(BalanceTargets.LENGTH, model, []).size()
		assert_eq(found, 0 if hours == 3.0 else 1, "the tree lasts %.1f hours" % hours)
	for end: Array in [[-1.0, 3.9, 1], [2.7, 2.7, 1], [5.1, 5.0, 1], [4.0, 3.5, 1], [4.0, 3.9, 0]]:
		model.empty_at = end[0] * 3600.0
		model.bought_out_at = end[1] * 3600.0
		var found: int = TARGETS.misses(BalanceTargets.EMPTY, model, []).size()
		assert_eq(found, end[2], "bought out after %.1f, empty after %.1f hours" % [end[1], end[0]])
	for held: float in [61.0, 60.0]:
		model.longest_held = held
		var found: int = TARGETS.misses(BalanceTargets.KEEP_UP, model, []).size()
		assert_eq(found, 1 if held > 60.0 else 0, "the machines held junk back %.0f s" % held)
	for worth: float in [-1.0, 0.9, 2.1, 1.0]:
		model.first_golem = worth
		var found: int = TARGETS.misses(BalanceTargets.GOLEM, model, []).size()
		assert_eq(found, 0 if worth == 1.0 else 1, "a golem worth %.1f" % worth)


func test_a_hauler_upgrade_that_hardly_helps_is_caught() -> void:
	var model: Balance = _new_model()
	var good: Dictionary = {"at": 60.0, "name": "baskets", "was": "HAUL", "carry": 1.21}
	var bought: Array[Dictionary] = [good]
	for fine: Dictionary in [{"name": "lift"}, {"was": "BELT"}]:
		bought.append(good.merged({"carry": 1.0}, true).merged(fine, true))
	assert_eq(TARGETS.misses(BalanceTargets.STEP, model, bought).size(), 0)
	bought.append(good.merged({"carry": 1.19}, true))
	assert_eq(TARGETS.misses(BalanceTargets.STEP, model, bought).size(), 1)
	var names: Array[String] = []
	for each: Dictionary in _plays["no fist"]["bought"]:
		if each["was"] == "HAUL":
			names.append(each["name"])
	for name: String in ["quick_feet", "baskets", "tents"]:
		assert_has(names, name, "bought while carrying was the limit")
	# Later ones come while the belt or the lift is (#149), and still help the haulers. The paved road
	# is built after it is bought (#183), so it helps only once it is laid.
	for each: Dictionary in _plays["no fist"]["bought"]:
		if each["name"] in ["lanterns", "pile_pickers"]:
			assert_gt(each["carry"], 1.02, each["name"])


func test_the_model_counts_the_real_mountain() -> void:
	var model: Balance = _new_model()
	var grid: MountainGrid = MountainGrid.new(Main.RULES)
	assert_almost_eq(model.total(), float(grid.total), grid.total * 0.005)


## The faces reach the far end exactly when all that the open levels reach is gone, and nothing
## jumps on the way: each column gives what a sloped cut through the real mountain gives.
func test_the_faces_move_back_to_the_far_end() -> void:
	var model: Balance = _new_model()
	var grid: MountainGrid = MountainGrid.new(Main.RULES)
	for deep: int in [0, 6]:
		var levels: Dictionary = {}
		for level: int in range(1, deep + 1):
			levels["level_%d" % level] = 1
		GearKit.give(model.gear, levels)
		assert_eq(model.levels(), deep + 1)
		for columns: int in [5, 25, 40, 200, 1000, 1500, 1700]:
			model.removed = _cut(grid, columns, deep * Main.PIT.level_rows)
			var back: float = model.face_back() / Main.RULES.cell
			var near: float = 3.0 + columns * 0.01
			assert_almost_eq(back, float(columns), near, "%d levels, %d columns" % [deep, columns])
		model.removed = model.reachable()
		assert_almost_eq(model.face_back() / Main.RULES.cell, float(Main.RULES.columns), 0.01)
		model.removed = model.total()
		assert_almost_eq(model.face_back() / Main.RULES.cell, float(Main.RULES.columns), 0.01)


## Things gone from the real mountain when its foot lies `columns` further back and the rest has slid
## to the steepest slope, and the pit is `deep` rows deep up to there.
func _cut(grid: MountainGrid, columns: int, deep: int) -> float:
	var gone: float = float(columns * deep)
	for column: int in Main.RULES.columns:
		var slope: int = maxi(0, (column - columns) * Main.RULES.max_step)
		gone += maxi(0, grid.height(column) - slope)
	return gone


func test_a_smasher_needs_as_many_haulers_as_carry_what_it_digs() -> void:
	var model: Balance = _new_model()
	var needed: float = model.haulers_per_smasher()
	var dug: float = model.smash_rate()
	assert_almost_eq(model._haul_rate(needed), dug, 0.001, "one smasher, that many haulers")
	GearKit.give(model.gear, {"baskets": 1})
	assert_lt(model.haulers_per_smasher(), needed, "bigger baskets: fewer haulers")
	GearKit.give(model.gear, {"harder_hits": 1})
	assert_gt(model.haulers_per_smasher(), needed, "harder hits: more haulers")
	GearKit.give(model.gear, {"level_1": 1, "level_2": 1})
	needed = model.haulers_per_smasher()
	assert_almost_eq(model._haul_rate(needed), model.smash_rate(), 0.001, "with levels too")


func test_the_walk_to_the_belt_grows_until_the_belt_is_longer() -> void:
	var model: Balance = _new_model()
	var tree: Dictionary = {"workshop": 1, "factory": 1, "level_1": 1, "lift": 1, "belt": 1}
	GearKit.give(model.gear, tree)
	var near: float = model.walk_to_belt()
	model.removed = 100_000.0
	var far: float = model.walk_to_belt()
	assert_gt(far, near, "the face moved back")
	tree["level_belts"] = 1
	GearKit.give(model.gear, tree)
	var along: float = model.walk_to_belt()
	assert_almost_eq(far - along, model.belts.reach() / model.walk_speed(), 1.5, "a belt's reach")
	tree["long_belts"] = 1
	GearKit.give(model.gear, tree)
	assert_lt(model.walk_to_belt(), along, "a longer belt")


func test_a_busy_fist_digs_and_frees_the_smashers_to_carry() -> void:
	var model: Balance = _new_model()
	# A crew that carries nearly all it digs, so that nearly every smasher has to smash.
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	GearKit.give(model.gear, {"tents": 3, "quick_feet": 1})
	for i: int in 3:
		assert_true(model.gear.buy(Upgrades.Item.SMASHER, stock))
	while model._haul_rate(model.haulers() + 1) < model.smash_rate():
		if not model.gear.buy(Upgrades.Item.HAULER, stock):
			break
	assert_lt(model._haul_rate(model.haulers()), model.smash_rate())
	var dug: float = model.dig_rate()
	var hauled: float = model.haul_rate()
	assert_eq(dug, model.smash_rate(), "without the fist only the crew digs")
	model.busy_fist = true
	assert_almost_eq(model.dig_rate(), dug + model._fist_rate(), 0.001)
	assert_eq(model.rates()[Balance.Stage.DIG], model.dig_rate())
	assert_gt(model.haul_rate(), hauled, "the smashers it stands in for carry")
	assert_eq(model.smash_rate(), dug, "the crew itself digs no more")


func test_a_play_stops_when_nothing_is_left_to_buy_unless_it_is_whole() -> void:
	var model: Balance = _new_model()
	model.gear.load_save(_plays["no fist"]["model"].gear.to_save())
	assert_eq(model.play(3600.0).size(), 0)
	assert_eq(model.bought_out_at, 0.0)
	assert_eq(model.removed, 0.0, "it stopped at once")
	model.play(3600.0, 0.25, true)
	assert_gt(model.removed, 0.0, "it plays on")


func test_a_purchase_that_brings_too_little_is_caught() -> void:
	var model: Balance = _new_model()
	var good: Dictionary = {"at": 60.0, "name": "baskets", "gain": 0.02, "opens": false}
	var bought: Array[Dictionary] = [good, good.merged({"gain": 0.0, "opens": true}, true)]
	assert_eq(TARGETS.misses(BalanceTargets.PAYS, model, bought).size(), 0, "2 %, or opens")
	for bad: Dictionary in [{"gain": 0.019}, {"gain": -1.0}]:
		var with_bad: Array[Dictionary] = [good, good.merged(bad, true)]
		assert_eq(TARGETS.misses(BalanceTargets.PAYS, model, with_bad).size(), 1, str(bad))


func test_an_upgrade_that_does_not_earn_is_caught() -> void:
	var model: Balance = _new_model()
	var good: Dictionary = {"at": 60.0, "name": "baskets", "raise": 0.02, "fist": false}
	good["opens"] = false
	var opens: Dictionary = good.merged({"raise": 0.0, "opens": true}, true)
	var fist: Dictionary = good.merged({"raise": 0.0, "fist": true}, true)
	assert_eq(TARGETS.misses(BalanceTargets.EARNS, model, [good, opens, fist]).size(), 0)
	var poor: Dictionary = good.merged({"raise": 0.019}, true)
	assert_eq(TARGETS.misses(BalanceTargets.EARNS, model, [poor]).size(), 1, "its job is no excuse")
	model.busy_fist = true
	assert_eq(TARGETS.misses(BalanceTargets.EARNS, model, [fist]).size(), 1, "with the fist")


func test_a_long_time_without_earning_more_is_caught() -> void:
	var model: Balance = _new_model()
	var earns: Dictionary = {"at": 100.0, "name": "HAULER", "raise": 0.05}
	var idle: Dictionary = {"at": 200.0, "name": "helmets", "raise": 0.0}
	var soon: Dictionary = earns.merged({"at": 220.0}, true)
	var late: Dictionary = earns.merged({"at": 221.0}, true)
	assert_eq(TARGETS.misses(BalanceTargets.NEXT_EARNING, model, [earns, idle, soon]).size(), 0)
	assert_eq(TARGETS.misses(BalanceTargets.NEXT_EARNING, model, [earns, idle, late]).size(), 1)


func test_dear_hires_and_a_slowing_game_are_caught() -> void:
	var model: Balance = _new_model()
	var now: Dictionary = {"at": 60.0, "smasher_price": 30, "hauler_price": 10}
	now["shortage"] = {"hires": 5, "seconds": 120.0}
	var hire: Dictionary = {"at": 60.0, "name": "SMASHER", "price": 600, "income": 10.0}
	model.snapshots = [now]
	assert_eq(TARGETS.misses(BalanceTargets.HIRE_PRICE, model, [hire]).size(), 0)
	assert_eq(TARGETS.misses(BalanceTargets.SHORTAGE, model, []).size(), 0)
	var dear: Dictionary = hire.merged({"price": 610}, true)
	assert_eq(TARGETS.misses(BalanceTargets.HIRE_PRICE, model, [dear]).size(), 1, "over a minute")
	model.snapshots = [now.merged({"smasher_price": 31}, true)]
	assert_eq(TARGETS.misses(BalanceTargets.HIRE_PRICE, model, [hire]).size(), 1, "3 haulers")
	for short: Dictionary in [{"hires": 6, "seconds": 10.0}, {"hires": 1, "seconds": 121.0}]:
		model.snapshots = [now.merged({"shortage": short}, true)]
		assert_eq(TARGETS.misses(BalanceTargets.SHORTAGE, model, []).size(), 1, str(short))
	var later: Dictionary = hire.merged({"at": 2.0 * 3600.0}, true)
	var latest: Dictionary = hire.merged({"at": 2.0 * 3600.0 + 1.0}, true)
	assert_eq(TARGETS.misses(BalanceTargets.SPEEDS_UP, model, [hire, later, latest]).size(), 0)
	assert_eq(TARGETS.misses(BalanceTargets.SPEEDS_UP, model, [hire, later]).size(), 1)


func test_a_shortage_is_measured_in_hires() -> void:
	var model: Balance = _new_model()
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	GearKit.give(model.gear, {"tents": 3, "bunk_huts": 2})
	for i: int in 6:
		assert_true(model.gear.buy(Upgrades.Item.SMASHER, stock))
	var short: Dictionary = Shortage.measure(model)
	assert_gt(short["hires"], 0, "six more smashers and no hauler: carrying is short")
	assert_eq(model.gear.level(Upgrades.Item.HAULER), 0, "nobody was really hired")
	for i: int in short["hires"]:
		assert_true(model.gear.buy(Upgrades.Item.HAULER, stock))
	assert_eq(Shortage.measure(model)["hires"], 0, "that many haulers fix it")


## Spec 08b §4: a raccoon goes where the work is, so a better mallet, a smasher or a bear also helps while
## carrying is the limit (they were the purchases that did nothing), and with nothing to carry a hauler digs.
func test_any_hire_and_any_tool_makes_the_whole_crew_stronger() -> void:
	var stock: Stock = Stock.new()
	stock.diamonds = 100_000_000
	var tree: Dictionary = {"tents": 3, "workshop": 1, "bunk_huts": 2, "big_mallet": 1}
	for item: Upgrades.Item in [Upgrades.Item.SMASHER, Upgrades.Item.HAULER, Upgrades.Item.BIG]:
		var model: Balance = _new_model()
		GearKit.give(model.gear, tree)
		for i: int in 3:
			assert_true(model.gear.buy(Upgrades.Item.SMASHER, stock))
		assert_eq(model.bottleneck(), Balance.Stage.HAUL, "carrying is the limit")
		var before: float = model.flow()
		assert_true(model.gear.buy(item, stock))
		assert_gt(model.flow(), before * 1.02, "one more %s" % Upgrades.Item.keys()[item])
	var model: Balance = _new_model()
	GearKit.give(model.gear, tree)
	var before: float = model.flow()
	assert_eq(model.bottleneck(), Balance.Stage.HAUL)
	GearKit.give(model.gear, tree.merged({"harder_hits": 1}))
	# Only a little: a smasher brings a quarter of a hauler's load. #184 makes it worth 2 %.
	assert_gt(model.flow(), before, "harder hits leave time to carry")
	# Far too many haulers: those with nothing to carry dig.
	for i: int in 12:
		assert_true(model.gear.buy(Upgrades.Item.HAULER, stock))
	assert_eq(model.bottleneck(), Balance.Stage.DIG, "digging is the limit")
	assert_gt(model.flow(), model.smash_rate(), "the haulers dig too")
	before = model.flow()
	assert_true(model.gear.buy(Upgrades.Item.HAULER, stock))
	assert_gt(model.flow(), before, "one more still helps")


## Spec 08b §1: what every purchase brings is measured; a building only once it stands.
func test_the_play_measures_what_every_purchase_brings() -> void:
	var bought: Array[Dictionary] = _plays["no fist"]["bought"]
	var small: int = 0
	var opened: Array[String] = []
	for each: Dictionary in bought:
		assert_ne(each["gain"], -1.0, each["name"] + " was measured")
		small += int(not each["opens"] and each["gain"] < TARGETS.pays_least)
		if each["opens"]:
			opened.append(each["name"])
	for name: String in ["tents", "depth_1", "workshop"]:
		assert_has(opened, name, "opens something new")
	gut.p("purchases that bring under 2 %%: %d of %d" % [small, bought.size()])
	assert_lte(small, TARGETS.pays_misses, "spec 08b §1: every purchase pays off")
	var first_smasher: Dictionary = bought[bought.find_custom(_named.bind("SMASHER"))]
	assert_gt(
		first_smasher["gain"], 0.02, "the second smasher digs more while digging is the limit"
	)


func _named(each: Dictionary, name: String) -> bool:
	return each["name"] == name
