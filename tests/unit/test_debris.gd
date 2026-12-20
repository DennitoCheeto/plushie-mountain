extends GutTest
## #65: a flying thing keeps its turn and size to itself and only hands them to its drawing when it
## comes to rest. Others still see where it is all the way.

const GROUND: float = 500.0

var _debris: Debris


func before_each() -> void:
	_debris = Debris.new(GROUND, 0.0)
	add_child_autofree(_debris)


func test_a_thrown_thing_is_followed_in_the_air_and_lies_where_it_landed() -> void:
	var node: MeshInstance2D = _thing(Vector2(900, 100))
	_debris.throw(node)
	var path: Array[Vector2] = [node.position]
	for frame: int in 600:
		if _debris.lying_count() == 1:
			break
		_debris._process(1.0 / 60.0)
		path.append(node.position)
	assert_eq(_debris.lying_count(), 1, "it came to rest")
	assert_gt(path.size(), 10)
	assert_ne(path[1], path[0], "its position moves while it flies")
	assert_lt(node.position.x, 900.0, "it flew towards home")
	assert_between(node.position.y, GROUND, GROUND + 30.0, "it lies on the ground")
	assert_eq(node.scale, Vector2.ONE * Debris.LYING_SCALE, "it shrank to its lying size")
	# Pixel art lies by whole quarter turns (spec 05), so that its pixels stay square.
	var quarters: float = node.rotation / (PI / 2.0)
	assert_almost_eq(quarters, roundf(quarters), 0.0001, "it lies at a whole quarter turn")
	assert_true(_debris.is_shown(node))
	var saved: Dictionary = _debris.to_save()
	assert_almost_eq((saved["turns"] as PackedFloat32Array)[0], node.rotation, 0.0001)


func test_a_thing_picked_out_of_the_air_keeps_its_turn() -> void:
	var node: MeshInstance2D = _thing(Vector2(900, 100))
	_debris.throw(node)
	for frame: int in 10:
		_debris._process(1.0 / 60.0)
	var saved: Dictionary = _debris.to_save()
	assert_true(_debris.pick(node))
	assert_almost_eq(node.rotation, (saved["turns"] as PackedFloat32Array)[0], 0.0001)
	assert_lt(node.scale.x, 1.0, "it had begun to shrink")
	node.free()


## Spec 07 §5 (#116): a face's pile counts what lies there and what still flies to it, so a crowd
## of smashers never knocks loose past the limit while their things are in the air.
func test_the_pile_of_a_level_counts_lying_and_flying_things() -> void:
	assert_eq(_debris.loose_on(0), 0)
	var flyer: MeshInstance2D = _thing(Vector2(900, 100))
	_debris.throw(flyer)
	_laid(Vector2(300, GROUND))
	assert_eq(_debris.lying_on(0), 1)
	assert_eq(_debris.loose_on(0), 2, "one lies, one flies")
	for frame: int in 600:
		_debris._process(1.0 / 60.0)
	assert_eq(_debris.lying_on(0), 2, "both lie")
	assert_eq(_debris.loose_on(0), 2, "the flyer is not counted twice")
	var other: MeshInstance2D = _thing(Vector2(900, 100))
	_debris.throw(other)
	assert_true(_debris.pick(other))
	other.free()
	assert_eq(_debris.loose_on(0), 2, "picked out of the air: gone from the pile")


## #132: below the ground the face is a wall. A thing that bounced off a head towards the junk
## lands at the end of the floor, never inside the junk where a hauler would walk on air.
func test_below_the_ground_nothing_lands_past_the_face() -> void:
	var rules: MountainRules = preload("res://data/mountain_rules.tres").duplicate()
	rules.columns = 30
	rules.rows = 12
	rules.pit_rows = 30
	var gear: Upgrades = Upgrades.new(
		preload("res://data/shop_rules.tres"), preload("res://data/skill_tree.tres")
	)
	GearKit.give(gear, {"level_1": 1})
	var pit: Pit = Pit.new(preload("res://data/pit_rules.tres"), rules, gear)
	var grid: MountainGrid = MountainGrid.new(rules)
	grid.shaft_bottom = pit.shaft_bottom()
	var debris: Debris = Debris.new(rules.ground_y, 0.0)
	add_child_autofree(debris)
	debris.pit = pit
	debris.grid = grid
	var face: float = pit.face_x(grid, 1)
	var node: MeshInstance2D = _thing(Vector2(face - 20.0, pit.level_y(1) - 60.0))
	debris.throw(node)
	debris._flying[0].speed = Vector2(900.0, -300.0)
	for frame: int in 600:
		if debris.lying_on(1) == 1:
			break
		debris._process(1.0 / 60.0)
	assert_eq(debris.lying_on(1), 1, "it came to rest on level 1")
	assert_lt(node.position.x, face, "it lies on the floor, before the face")
	assert_gt(node.position.x, pit.shaft_left(), "and in the pit")


func _thing(at: Vector2) -> MeshInstance2D:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.mesh = ThingMesh.to_mesh(
		PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(0, 5)]),
		PackedColorArray([Color.RED, Color.RED, Color.RED])
	)
	node.position = at
	return node


## Spec 07 §4 (#113): a late save had 115,000 things lying; the lists are kept per level and per
## spot, so taking is quick, and still oldest first.
func test_take_gives_the_oldest_within_reach_on_its_level_only() -> void:
	var far_one: MeshInstance2D = _laid(Vector2(2000, GROUND))
	var old: MeshInstance2D = _laid(Vector2(130, GROUND))
	var newer: MeshInstance2D = _laid(Vector2(100, GROUND))
	var newest: MeshInstance2D = _laid(Vector2(70, GROUND))
	var taken: Array[MeshInstance2D] = _debris.take(100.0, 40.0, 2)
	assert_eq(taken, [old, newer] as Array[MeshInstance2D], "the two oldest in reach")
	assert_eq(_debris.lying_count(), 2)
	assert_eq(_debris.take(100.0, 40.0, 5), [newest] as Array[MeshInstance2D])
	assert_eq(_debris.take(100.0, 40.0, 5).size(), 0, "nothing else lies in reach")
	assert_eq(_debris.oldest_lying(), far_one)
	for node: MeshInstance2D in taken + [newest]:
		node.free()


func test_the_oldest_of_a_level_is_told_apart_from_the_oldest_of_all() -> void:
	assert_null(_debris.oldest_on(0))
	var old: MeshInstance2D = _laid(Vector2(130, GROUND))
	_laid(Vector2(100, GROUND))
	assert_eq(_debris.oldest_on(0), old)
	assert_null(_debris.oldest_on(1), "nothing lies on level 1")


func test_take_oldest_hands_over_the_oldest_no_hauler_goes_for() -> void:
	var first: MeshInstance2D = _laid(Vector2(100, GROUND))
	var second: MeshInstance2D = _laid(Vector2(100, GROUND))
	var third: MeshInstance2D = _laid(Vector2(300, GROUND))
	var fourth: MeshInstance2D = _laid(Vector2(300, GROUND))
	assert_eq(_debris.claim(7), first, "a hauler goes for the oldest")
	var taken: Array[MeshInstance2D] = _debris.take_oldest(2)
	assert_eq(taken, [second, third] as Array[MeshInstance2D], "the claimed one stays")
	assert_eq(_debris.lying_count(), 2)
	assert_eq(_debris.count(), 2)
	assert_false(second.has_meta(Debris.LYING))
	assert_true(_debris.is_shown(fourth), "the next one in its spot is drawn")
	assert_eq(_debris.take(100.0, 20.0, 5), [first] as Array[MeshInstance2D])
	for node: MeshInstance2D in taken + [first]:
		node.free()


func test_loose_things_wait_outside_the_scene_and_go_with_the_debris() -> void:
	var lying: MeshInstance2D = _laid(Vector2(100, GROUND))
	var flying: MeshInstance2D = _thing(Vector2(900, 100))
	_debris.throw(flying)
	assert_false(lying.is_inside_tree(), "drawn in a batch, never a node in the scene")
	assert_false(flying.is_inside_tree())
	assert_eq(_debris.things().size(), 2)
	_debris.free()
	assert_false(is_instance_valid(lying), "freed with the debris")
	assert_false(is_instance_valid(flying))


## Spec 08 §4 (#145): a pile is a heap you can see grow: what lies on top is drawn higher, what comes
## down lands on it, and the things themselves stay on the floor where the haulers find them.
func test_a_pile_grows_into_a_heap_and_sinks_again() -> void:
	var here: Array[MeshInstance2D] = []
	var last: float = 0.0
	assert_eq(_debris.heap_height(300.0, 0), 0.0)
	for count: int in Debris.SHOWN_PER_SPOT:
		here.append(_laid(Vector2(300, GROUND)))
		var height: float = _debris.heap_height(300.0, 0)
		assert_gte(height, last, "it never sinks while things come")
		last = height
	assert_gt(last, 100.0, "higher than a raccoon's knees")
	assert_eq(_debris.heap_height(300.0, 1), 0.0, "not on another level")
	assert_eq(_debris.heap_height(900.0, 0), 0.0, "not elsewhere")
	for node: MeshInstance2D in here:
		assert_eq(node.position.y, GROUND, "the thing itself lies on the floor")
	for i: int in 3:
		here.append(_laid(Vector2(300, GROUND)))
	assert_eq(_debris.heap_height(300.0, 0), last, "the rest is hidden in it")
	for node: MeshInstance2D in _debris.take(300.0, 20.0, 12, 0):
		node.free()
	assert_lt(_debris.heap_height(300.0, 0), last, "carried off, it sinks")


func _laid(at: Vector2) -> MeshInstance2D:
	var node: MeshInstance2D = _thing(at)
	_debris.lay(node)
	return node


## Spec 08b §5 (#181): what the fist throws stays a loose thing until it lands, then whoever waits for it
## gets all of it, once.
func test_a_tossed_handful_stays_loose_until_it_is_handed_over() -> void:
	for x: float in [300.0, 310.0, 320.0]:
		_laid(Vector2(x, GROUND))
	var handful: Array[MeshInstance2D] = _debris.take(310.0, 100.0, 2, 0)
	assert_eq(handful.size(), 2)
	var got: Array[MeshInstance2D] = []
	var landed: Callable = func(things: Array[MeshInstance2D]) -> void: got.append_array(things)
	_debris.toss(handful, Vector2(-500, GROUND), landed)
	assert_eq(_debris.count(), 3, "still loose")
	assert_eq(_debris.loose_on(0), 1, "but in no pile")
	assert_eq((_debris.to_save()["ids"] as PackedInt32Array).size(), 3, "and saved")
	var highest: float = GROUND
	for frame: int in 600:
		if not got.is_empty():
			break
		_debris._process(1.0 / 60.0)
		highest = minf(highest, handful[0].position.y)
	assert_eq(got, handful)
	assert_lt(highest, GROUND - Debris.TOSS_ARC.x * 0.9, "in an arc")
	assert_eq(got[1].position, Vector2(-500, GROUND))
	assert_eq(_debris.count(), 1, "handed over")
	for node: MeshInstance2D in got:
		node.free()


func test_a_pile_is_where_it_is_drawn() -> void:
	assert_false(_debris.is_pile_at(Vector2(300, GROUND), 0), "nothing there")
	_laid(Vector2(300, GROUND))
	assert_true(_debris.is_pile_at(Vector2(305, GROUND), 0))
	assert_false(_debris.is_pile_at(Vector2(305, GROUND - 200.0), 0), "far above a flat one")
	assert_false(_debris.is_pile_at(Vector2(500, GROUND), 0), "beside it")
	for i: int in 30:
		_laid(Vector2(300, GROUND))
	assert_true(_debris.is_pile_at(Vector2(305, GROUND - 200.0), 0), "a heap is higher")
	assert_false(_debris.is_pile_at(Vector2(305, GROUND + 200.0), 0), "below the floor")
