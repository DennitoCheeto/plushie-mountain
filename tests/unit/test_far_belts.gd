extends GutTest
## Spec 08 §5 (#149): belts to the far end. A long belt works exactly like a short one, all levels of
## the belts together reach the mountain's last column on every depth, a belt that is too short knows how
## much further the face is, and the balance check knows how steep the mountain stands at the face.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const MOUNTAIN: MountainRules = preload("res://data/mountain_rules.tres")
const PIT: PitRules = preload("res://data/pit_rules.tres")
const CREW: CrewRules = preload("res://data/crew_rules.tres")
const GAP: float = 18.0

var _gear: Upgrades
var _grid: MountainGrid
var _pit: Pit
var _belts: Belts


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	_grid = MountainGrid.new(MOUNTAIN)
	_pit = Pit.new(PIT, MOUNTAIN, _gear)
	_belts = Belts.new(_pit, Lifts.new(_pit), _grid, -1000.0)


func test_a_lane_moves_stops_and_closes_up_like_one_where_every_thing_is_moved() -> void:
	seed(149)
	var lane: BeltLane = BeltLane.new()
	# Every thing and where it lies, moved one by one.
	var things: Array = []
	var spots: Array[float] = []
	var next: int = 0
	var wrong: int = 0
	var came_off: int = 0
	for i: int in 6000:
		if spots.is_empty() or spots[-1] <= 900.0 - GAP:
			lane.put(next, 900.0)
			things.append(next)
			spots.append(900.0)
			next += 1
		var step: float = randf_range(1.0, 9.0)
		# Now and then it can not unload for a while.
		var can_unload: bool = i % 400 < 250
		var off: Array = []
		lane.move(step, GAP, can_unload, off)
		var expected: Array = []
		for each: int in spots.size():
			var least: float = 0.0 if each == 0 else spots[each - 1] + GAP
			spots[each] = spots[each] - step if can_unload else maxf(spots[each] - step, least)
		while can_unload and not spots.is_empty() and spots[0] <= 0.0:
			expected.append(things.pop_front())
			spots.pop_front()
		came_off += off.size()
		wrong += int(off != expected or lane.things() != things)
		for each: int in spots.size():
			wrong += int(absf(lane.at(each) - spots[each]) > 0.01)
	assert_eq(wrong, 0, "the same things at the same spots, every frame")
	assert_gt(came_off, 500, "a good many rode it")
	assert_eq(lane.taken, came_off)


func test_a_lane_finds_the_first_thing_from_a_place_on() -> void:
	var lane: BeltLane = BeltLane.new()
	assert_eq(lane.first_from(0.0), 0, "nothing on it")
	for i: int in 100:
		lane.put(i, 10.0 + i * GAP)
	lane.move(10.0, GAP, false, [])
	for at: float in [-5.0, 0.0, 1.0, GAP, GAP + 1.0, 500.0, 99.0 * GAP, 5000.0]:
		var expected: int = 0
		while expected < 100 and lane.at(expected) < at:
			expected += 1
		assert_eq(lane.first_from(at), expected, "from %s" % at)


func test_all_levels_together_reach_the_far_end_on_every_depth() -> void:
	_everything()
	DugMountain.dig(_grid, MOUNTAIN.columns, _pit.levels() * PIT.level_rows)
	for level: int in _pit.levels():
		assert_eq(_grid.face(_pit.level_row(level)), MOUNTAIN.columns, "all dug out")
		assert_eq(_belts.short_by(level), 0.0, "depth %d" % level)
		var end: float = _belts.level_left(level) + _belts.wanted(level)
		var far: float = _pit.face_x(_grid, level)
		assert_almost_eq(end, far - PIT.belt_face_gap, 0.5, "it ends at the last column")


func test_a_belt_that_is_too_short_knows_how_much_further_the_face_is() -> void:
	GearKit.give(_gear, {"level_1": 1, "lift": 1, "belt": 1, "level_belts": 1})
	var columns: int = 60 + ceili(_belts.reach() / MOUNTAIN.cell)
	DugMountain.dig(_grid, columns, 2 * PIT.level_rows)
	var face: float = _pit.face_x(_grid, 1) - PIT.belt_face_gap
	var missing: float = face - _belts.level_left(1) - _belts.reach()
	assert_gt(missing, PIT.belt_extend_at)
	assert_almost_eq(_belts.short_by(1), missing, 0.5)
	assert_eq(_belts.most_short, 0.0, "there is no belt yet")
	_run_until_laid()
	assert_almost_eq(_belts.most_short, maxf(missing, _belts.short_by(0)), 0.5)
	GearKit.add(_gear, &"long_belts")
	assert_eq(_belts.short_by(1), 0.0, "longer belts reach it")


func test_the_words_for_a_belt_that_is_too_short() -> void:
	assert_eq(Conveyors.short_text(800.0), "The face is 800 further on")
	assert_eq(Conveyors.short_text(0.0), "")


func test_a_dug_mountain_holds_what_is_left_and_stands_still() -> void:
	DugMountain.dig(_grid, 900, 48)
	assert_eq(_grid.count() + _grid.removed_count, _grid.total, "every thing is counted")
	assert_eq(_grid.height(899), -48)
	assert_eq(_grid.face(-48), 900)
	for column: int in range(0, MOUNTAIN.columns - 1):
		var step: int = absi(_grid.height(column + 1) - _grid.height(column))
		if step > MOUNTAIN.max_step:
			fail_test("column %d is too steep: %d" % [column, step])
			return
	pass_test("no side is too steep")


func test_the_more_is_dug_the_steeper_the_mountain_stands_and_the_further_back_the_face_is(
) -> void:
	var model: Balance = Balance.new(CREW, MOUNTAIN, Main.CAMP, _gear)
	model.removed = 100_000.0
	var calm: float = model.face_back()
	model.sliding = 200.0
	var busy: float = model.face_back()
	model.sliding = 600.0
	assert_gt(busy, calm * 1.1, "things that come down have to stand steeper first")
	assert_gt(model.face_back(), busy)
	# Measured in the real game (tools/play.gd) at minute 46: 318-329 columns.


func test_a_wagon_takes_longer_to_load_but_still_loads_more_a_second() -> void:
	var before: float = 0.0
	for level: int in SHOP.cart_extra_carry.size():
		var rate: float = SHOP.cart_holds(level) / SHOP.cart_load_time(level)
		assert_gt(rate, before, "cart level %d" % level)
		before = rate
	assert_eq(_gear.load_time, 1.0, "the wheelbarrow")
	_gear.load_save({"CART": 2, "tree": {}})
	assert_almost_eq(_gear.load_time, SHOP.cart_load_times[2], 0.001, "the wagon")


func _everything() -> void:
	var levels: Dictionary = {}
	for id: StringName in _gear.tree.ids():
		levels[String(id)] = _gear.tree.node(id).levels()
	_gear.tree.load_save(levels)
	var stock: Stock = Stock.new()
	stock.diamonds = 1_000_000_000
	for id: StringName in _gear.machines.ids():
		while _gear.machines.level_up(id, stock):
			_gear.machines.tick(1000.0)


func _run_until_laid() -> void:
	for i: int in 2400:
		_belts.lifts.tick(0.1)
		_belts.note(0)
		_belts.note(1)
		_belts.tick(0.1)
