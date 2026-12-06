extends GutTest
## Spec 06 §4, §5 (#89): the shaft, the levels of the quarry and the ladders. A level is bought in
## the tree and opens once the builders have dug the shaft down to it; the shaft lies in the hard
## ground in front of the pit, so the crew digs sideways into the pit from it. Raccoons climb ladders
## that the builders put up when the crew has to wait and take down when nobody uses them.

const TREE: TreeRules = preload("res://data/skill_tree.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const RICH: int = 10_000_000

var _gear: Upgrades
var _stock: Stock
var _pit: Pit


func before_each() -> void:
	_gear = Upgrades.new(SHOP, TREE)
	_stock = Stock.new()
	_stock.diamonds = RICH
	_pit = Pit.new(_rules(), _mountain(), _gear)


func test_only_the_ground_is_open_until_a_level_is_dug() -> void:
	assert_eq(_pit.levels(), 1)
	assert_eq(_pit.shaft_bottom(), 0, "no shaft yet")
	assert_lt(_pit.digging(), 0.0)
	assert_true(_gear.buy_node(&"big_mallet", _stock))
	assert_true(_gear.buy_node(&"level_1", _stock))
	assert_eq(_pit.levels(), 1, "bought, but the shaft is not dug yet")
	assert_eq(_pit.digging(), 0.0)
	assert_true(_pit.needs_builders())
	var seconds: float = _gear.tree.node(&"level_1").build_seconds
	_gear.tree.tick(seconds / 2.0)
	assert_almost_eq(_pit.digging(), 0.5, 0.001)
	assert_almost_eq(_pit.shaft_y(), _pit.level_y(0) + _pit.spacing() / 2.0, 0.01, "half way down")
	_gear.tree.tick(seconds / 2.0)
	assert_eq(_pit.levels(), 2)
	assert_eq(_pit.shaft_bottom(), -_rules().level_rows)
	assert_lt(_pit.digging(), 0.0)


func test_levels_lie_below_each_other_and_things_land_on_the_one_below_them() -> void:
	_open_levels(2)
	var rows: int = _rules().level_rows
	var cell: float = _mountain().cell
	assert_eq(_pit.level_row(1), -rows)
	assert_eq(_pit.level_y(0), _mountain().ground_y)
	assert_eq(_pit.level_y(2), _mountain().ground_y + 2 * rows * cell)
	assert_eq(_pit.level_at(_pit.level_y(1) + 20.0), 1)
	assert_eq(_pit.level_at(_pit.level_y(2) + 5000.0), 2, "no deeper than the deepest open level")
	assert_eq(
		_pit.level_under(_mountain().ground_y - 300.0), 0, "the mountain's things: the ground"
	)
	assert_eq(_pit.level_under(_pit.level_y(1) - cell * 0.5), 1, "level 1's bottom row")
	assert_eq(_pit.level_under(_pit.level_y(0) + cell * 0.5), 1, "the row just under the ground")
	assert_eq(_pit.left_edge(0), -INF)
	assert_between(_pit.left_edge(1), _pit.shaft_left(), _pit.shaft_right(), "the shaft's far wall")


func test_the_shaft_is_air_in_the_hard_ground_and_opens_the_pit_beside_it() -> void:
	var rules: MountainRules = _mountain()
	rules.columns = 30
	rules.rows = 12
	rules.pit_rows = 30
	var grid: MountainGrid = MountainGrid.new(rules)
	var beside: Vector2i = Vector2i(0, -12)
	assert_false(grid.is_reachable(beside), "buried before the shaft")
	assert_eq(grid.depth(beside, 3), 3)
	grid.shaft_bottom = -12
	for column: int in range(-rules.shaft_columns, 0):
		assert_true(grid.is_open(Vector2i(column, -12)), "the shaft at %d" % column)
		assert_false(grid.is_open(Vector2i(column, -13)), "the shaft has a bottom")
	assert_false(grid.is_open(Vector2i(-rules.apron - 1, -5)), "and walls")
	assert_true(grid.is_reachable(beside), "the pit next to the shaft can be dug")
	assert_eq(grid.depth(beside, 3), 0, "and touches the air")
	assert_eq(grid.depth(Vector2i(0, -14), 3), 1)


func test_digging_beside_the_shaft_makes_the_mountain_slide_in_but_never_the_ground() -> void:
	var rules: MountainRules = _mountain()
	rules.columns = 30
	rules.rows = 12
	rules.pit_rows = 30
	var grid: MountainGrid = MountainGrid.new(rules)
	grid.shaft_bottom = -12
	var total: int = grid.count()
	for i: int in 30:
		var face: int = grid.face(-12)
		assert_true(grid.remove(Vector2i(face, -12)), "dig %d" % i)
	var waves: int = 0
	while not grid.is_settled() and waves < 2000:
		grid.settle_step()
		waves += 1
	assert_true(grid.is_settled(), "the slides come to rest")
	assert_eq(grid.count(), total - 30, "nothing was lost or made")
	for column: int in range(-rules.apron, 0):
		assert_eq(grid.stack_of(column).size(), 0, "nothing slid into the shaft's ground")
	assert_lt(grid.height(1), 0, "the quarry reaches into the pit")


func test_the_first_ladder_comes_with_the_shaft_and_holds_two_climbers() -> void:
	_pit.tick(0.1)
	assert_eq(_pit.ladders.size(), 0, "no shaft, no ladder")
	_open_levels(1)
	_pit.tick(0.1)
	assert_eq(_pit.ladders.size(), 1)
	assert_eq(_pit.standing(), 1)
	var x: float = _pit.enter(1)
	assert_between(x, _pit.shaft_left(), _pit.shaft_right())
	assert_eq(_pit.enter(2), x)
	assert_true(is_nan(_pit.enter(3)), "full: the third one waits")
	_pit.leave(1)
	assert_eq(_pit.enter(3), x)


func test_builders_put_up_another_ladder_when_the_crew_waits_and_take_it_down_unused() -> void:
	_open_levels(1)
	_pit.tick(0.1)
	_pit.enter(1)
	_pit.enter(2)
	assert_true(is_nan(_pit.enter(3)))
	_pit.tick(0.1)
	assert_eq(_pit.ladders.size(), 1, "only one ladder is allowed before More ladders")
	assert_true(_gear.buy_node(&"ladders", _stock))
	assert_eq(_pit.most_ladders(), 2)
	assert_true(is_nan(_pit.enter(3)))
	_pit.tick(0.1)
	assert_eq(_pit.ladders.size(), 2, "the builders start another one")
	assert_eq(_pit.ladders[1].build, Pit.Build.PUTTING_UP)
	assert_true(_pit.needs_builders())
	assert_true(is_nan(_pit.enter(3)), "nobody climbs one that is not up yet")
	_pit.tick(_rules().ladder_build_seconds)
	assert_eq(_pit.standing(), 2)
	assert_false(_pit.needs_builders())
	var second: float = _pit.spot_x(_pit.ladders[1].spot)
	assert_ne(second, _pit.spot_x(_pit.ladders[0].spot), "side by side")
	assert_eq(_pit.enter(3), second)
	_pit.leave(3)
	_pit.tick(_rules().ladder_idle_seconds)
	assert_eq(_pit.ladders[1].build, Pit.Build.TAKING_DOWN, "nobody climbed it for a while")
	_pit.tick(_rules().ladder_build_seconds)
	assert_eq(_pit.ladders.size(), 1, "it is gone; the first one always stays")
	assert_eq(_pit.ladders[0].build, Pit.Build.UP)


func test_the_tree_allows_more_ladders_and_quicker_climbing() -> void:
	var slow: float = _pit.climb_speed()
	assert_eq(slow, _rules().climb_speed)
	assert_true(_gear.buy_node(&"big_mallet", _stock))
	assert_true(_gear.buy_node(&"level_1", _stock))
	assert_true(_gear.buy_node(&"ladders", _stock))
	assert_true(_gear.buy_node(&"ladders", _stock))
	assert_eq(_pit.most_ladders(), 3)
	assert_true(_gear.buy_node(&"quick_climb", _stock))
	assert_gt(_pit.climb_speed(), slow * 1.25)


func test_the_crew_is_shared_out_by_weight() -> void:
	assert_eq_deep(Pit.share(PackedFloat32Array([1.0, 1.0]), 6), PackedInt32Array([3, 3]))
	assert_eq_deep(Pit.share(PackedFloat32Array([6.0, 3.0, 0.0]), 9), PackedInt32Array([6, 3, 0]))
	assert_eq_deep(Pit.share(PackedFloat32Array([1.0, 1.0, 1.0]), 4), PackedInt32Array([2, 1, 1]))
	assert_eq_deep(Pit.share(PackedFloat32Array([0.0, 0.0]), 3), PackedInt32Array([3, 0]))
	var shares: PackedInt32Array = Pit.share(PackedFloat32Array([5.0, 2.0, 1.0]), 17)
	assert_eq(shares[0] + shares[1] + shares[2], 17, "everyone goes somewhere")


func test_a_few_move_at_a_time_from_the_fullest_level_to_the_emptiest() -> void:
	var now: PackedInt32Array = [6, 0, 0]
	var wanted: PackedInt32Array = [2, 2, 2]
	var found: Array[Vector2i] = Pit.moves(now, wanted, 3)
	assert_eq(found.size(), 3)
	for move: Vector2i in found:
		assert_eq(move.x, 0)
	assert_eq(found[0].y, 1)
	assert_eq(found[1].y, 2)
	assert_eq(Pit.moves(wanted, wanted, 3).size(), 0, "nothing to move")


func test_a_level_where_nothing_can_be_taken_has_no_work() -> void:
	var rules: MountainRules = _mountain()
	rules.columns = 30
	rules.rows = 12
	rules.pit_rows = 30
	var grid: MountainGrid = MountainGrid.new(rules)
	_open_levels(1)
	assert_eq(_pit.work_at(grid, 1, 6, false), 0.0, "the shaft is not dug in this grid")
	grid.shaft_bottom = _pit.shaft_bottom()
	assert_eq(_pit.work_at(grid, 1, 6, false), 6.0, "every row beside the shaft")
	assert_gt(_pit.work_at(grid, 0, 6, false), 0.0)


func test_the_ladders_are_saved() -> void:
	_open_levels(1)
	assert_true(_gear.buy_node(&"ladders", _stock))
	_pit.tick(0.1)
	_pit.enter(1)
	_pit.enter(2)
	_pit.enter(3)
	_pit.tick(2.0)
	var saved: Array = _pit.to_save()
	var loaded: Pit = Pit.new(_rules(), _mountain(), _gear)
	loaded.load_save(saved + [["broken"], [7, 0, 1.0, 0.0], [0, 0, 1.0, 0.0]])
	# Broken, unknown or doubled spots are skipped.
	assert_eq_deep(loaded.to_save(), saved)
	assert_eq(loaded.ladders[1].build, Pit.Build.PUTTING_UP)
	assert_almost_eq(loaded.ladders[1].share, _pit.ladders[1].share, 0.0001)


## The tree with this many levels standing.
func _open_levels(count: int) -> void:
	var levels: Dictionary = {}
	for i: int in count:
		levels["level_%d" % (i + 1)] = 1
	_gear.tree.load_save(levels)


func _rules() -> PitRules:
	return preload("res://data/pit_rules.tres")


func _mountain() -> MountainRules:
	return preload("res://data/mountain_rules.tres").duplicate()
