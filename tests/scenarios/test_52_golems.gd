extends GutTest
## Spec 08 §4 (#147): golems jump down the shaft to the depth with the most work, one stomp brings down
## a piece of the wall as tall as the golem and cracks every big thing in it, and a golem never stands
## still: a full pile is stamped into bundles, which a hauler carries as one load.

const PATH: String = "user://test_52_golems.dat"
const SHORT_ROAD_HOME: float = -300.0
const MAIN: PackedScene = preload("res://src/main/main.tscn")
const PIT_TREE: Dictionary = {"workshop": 1, "factory": 1, "level_1": 1, "level_2": 1}

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	seed(147)
	Engine.time_scale = 1.0
	SaveFile.erase(PATH)
	_main = _start()
	_grid = _main.mountain.grid
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func after_all() -> void:
	SaveFile.erase(PATH)


func test_a_golem_jumps_down_the_shaft_and_lands_heavily_on_every_depth() -> void:
	_stand(PIT_TREE)
	_rest()
	var golem: Golem = _golem()
	var jolts: Array[float] = []
	golem.landed.connect(
		func(_at: Vector2, _radius: float) -> void: jolts.append(_main.shake.amount)
	)
	for to: int in [2, 1, 0]:
		golem.goal = to
		var flew: Array[bool] = [false]
		var climbed: Array[bool] = [false]
		var watch: Callable = func() -> void:
			flew[0] = flew[0] or golem.is_jumping()
			climbed[0] = climbed[0] or golem.is_climbing() or golem.is_riding()
		get_tree().process_frame.connect(watch)
		var there: Callable = func() -> bool: return golem.level == to and not golem.is_jumping()
		assert_true(await wait_until(there, 20.0), "it never got to depth %d" % to)
		get_tree().process_frame.disconnect(watch)
		assert_true(flew[0], "through the air")
		assert_false(climbed[0], "no ladder, no lift")
		assert_almost_eq(golem.position.y, golem.floor_of(to), 1.0, "it stands on that floor")
		var stomps: Array[int] = [0]
		var count: Callable = func(at: Vector2, _radius: float) -> void:
			stomps[0] += int(at.y < _main.pit.level_y(to))
		golem.stomped.connect(count)
		var stomped: Callable = func() -> bool: return stomps[0] > 0
		assert_true(await wait_until(stomped, 20.0), "and works there")
		golem.stomped.disconnect(count)
	assert_eq(jolts.size(), 3)
	assert_gt(jolts.min(), 1.0, "the ground shook each time")


func test_a_golem_bounds_along_a_long_way_and_stays_a_while_where_there_is_work() -> void:
	_stand(PIT_TREE)
	_rest()
	var golem: Golem = _golem()
	assert_true(golem.can_move(), "a new one may go anywhere")
	golem.position.x = golem.stand_x() - 3000.0
	var highest: Array[float] = [0.0]
	var steps: Array[int] = [0]
	golem.stepped.connect(func(_at: Vector2) -> void: steps[0] += int(golem.is_bounding()))
	var watch: Callable = func() -> void: highest[0] = maxf(highest[0], golem.hop)
	get_tree().process_frame.connect(watch)
	var from: float = golem.position.x
	await wait_seconds(2.0)
	get_tree().process_frame.disconnect(watch)
	assert_gt(highest[0], Golem.BOUND_HIGH * 0.8, "big leaps")
	assert_gt(steps[0], 1, "and it lands heavily after each")
	var walks: float = golem._haul_speed() * 2.0
	assert_gt(golem.position.x - from, walks * 2.0, "much faster than it walks")
	golem.goal = 1
	var there: Callable = func() -> bool: return golem.level == 1 and not golem.is_jumping()
	assert_true(await wait_until(there, 20.0))
	assert_false(golem.can_move(), "it has work here and only just came")
	golem._here_for = Golem.STAYS_SECONDS
	assert_true(golem.can_move(), "later it may go on")


func test_golems_go_to_the_depth_with_the_most_work() -> void:
	_stand(PIT_TREE)
	_rest()
	var golem: Golem = _golem()
	golem.process_mode = Node.PROCESS_MODE_DISABLED
	# Nothing is left to dig on the ground and on depth 1: their piles are full, and packed.
	var limit: int = Smasher.pile_limit_of(_main.crew, _main.upgrades)
	for level: int in [0, 1]:
		_lay(level, limit)
		assert_gt(_main.debris.pack(level, _pile_x(level), 600.0, limit, 1), 0)
		assert_eq(golem.work_on(level), 0.0)
	assert_gt(golem.work_on(2), 0.0)
	_main.spread_crew()
	assert_eq(golem.goal, 2)
	# A second one goes there too; a full pile that is not packed yet is work as well.
	_lay(1, 3 * limit)
	var second: Golem = _golem()
	second.process_mode = Node.PROCESS_MODE_DISABLED
	_main.spread_crew()
	assert_eq(second.goal, 1, "to the big pile")
	assert_eq(golem.goal, 2, "and the first one stays")


func test_a_stomp_brings_down_a_wall_as_tall_as_the_golem_and_cracks_every_big_thing_in_it(
) -> void:
	_stand(PIT_TREE)
	_rest()
	_main.crew.pile_limit = 1000
	var golem: Golem = _golem()
	golem.put_on(1)
	golem.position.x = golem.stand_x()
	var tall: float = PixelArt.GOLEM_FOOT.y * PixelArt.ART
	assert_almost_eq(_main.crew.stomp_rows * _grid.rules.cell, tall, _grid.rules.cell)
	var piece: Array[Vector2i] = golem.piece()
	assert_eq(piece.size(), golem.most(), "a whole piece")
	var rows: Dictionary[int, bool] = {}
	for at: Vector2i in piece:
		rows[at.y] = true
	assert_eq(rows.size(), _main.crew.stomp_rows)
	assert_eq(rows.keys().min(), _main.pit.level_row(1), "from its own floor up")
	var big: PackedInt32Array = []
	var light: PackedInt32Array = []
	for at: Vector2i in piece:
		if _grid.is_heavy(_grid.id_at(at)):
			big.append(_grid.id_at(at))
		else:
			light.append(_grid.id_at(at))
	assert_gt(big.size(), 0, "this seed has big things in it")
	var flew: PackedInt32Array = []
	golem.knocked.connect(
		func(_kind: ThingKind, flyer: MeshInstance2D) -> void:
			flew.append(flyer.get_meta(Mountain.THING))
	)
	golem._stomp()
	for id: int in big:
		assert_true(_grid.cracks.has(id) or _grid.broken.has(id), "each big thing cracked")
	for id: int in light:
		assert_has(flew, id, "everything light came down")
	assert_eq(flew.size(), _main.debris.loose_on(1), "it lies on that depth")


func test_a_full_pile_is_stamped_into_bundles_and_a_hauler_takes_one_in_one_go() -> void:
	_rest()
	var limit: int = Smasher.pile_limit_of(_main.crew, _main.upgrades)
	var golem: Golem = _golem()
	golem.position.x = golem.stand_x()
	_break_the_big_ones(golem)
	_lay(0, limit)
	var load_size: int = _main.upgrades.carry(_main.crew.carry)
	Engine.time_scale = 2.0
	var packed: Callable = func() -> bool: return not _main.debris.bundles_on(0).is_empty()
	assert_true(await wait_until(packed, 20.0), "it never packed the pile")
	golem.process_mode = Node.PROCESS_MODE_DISABLED
	var bundle: Bundles.Bundle = _main.debris.bundles_on(0)[0]
	assert_between(bundle.things.size(), ceili(load_size * 0.5), load_size, "one hauler's load")
	assert_true(bundle.picture.is_visible_in_tree())
	assert_eq(_main.debris.loose_on(0), limit, "the pile still counts what is in it")
	for node: MeshInstance2D in bundle.things:
		assert_false(_main.debris.is_shown(node), "the heap is smaller by that much")
	var hauler: Hauler = _main.hauler
	var arrived: int = _main.stock.arrived
	var size: int = bundle.things.size()
	hauler.position.x = bundle.at.x - 200.0
	hauler.process_mode = Node.PROCESS_MODE_INHERIT
	var loads: Array[int] = []
	var watch: Callable = func() -> void:
		if loads.is_empty() and hauler.carried() > 0:
			loads.append(hauler.carried())
	get_tree().process_frame.connect(watch)
	var took: Callable = func() -> bool: return not loads.is_empty()
	assert_true(await wait_until(took, 10.0), "nobody fetched it")
	assert_eq(loads[0], size, "the whole bundle at once")
	assert_true(hauler.has_bundle(), "and it shows as one")
	var home: Callable = func() -> bool: return _main.stock.arrived > arrived
	assert_true(await wait_until(home, 60.0))
	get_tree().process_frame.disconnect(watch)
	assert_gte(_main.stock.arrived - arrived, size, "everything in it came home")
	assert_false(hauler.has_bundle())


## Spec 08 §6 (#152): a bundle takes several stamps, and the packing drill makes them quicker.
func test_a_bundle_takes_several_stamps_and_the_packing_drill_makes_them_quicker() -> void:
	_rest()
	var golem: Golem = _golem()
	golem.process_mode = Node.PROCESS_MODE_DISABLED
	var took: Array[float] = []
	for drill: int in [0, 1]:
		GearKit.give(_main.upgrades, {"workshop": 1, "factory": 1, "golem_drill": drill})
		_lay(0, Smasher.pile_limit_of(_main.crew, _main.upgrades))
		golem._pack_x = _pile_x(0)
		golem._enter(Golem.State.PACK)
		var before: int = _main.debris.bundles_on(0).size()
		var stamps: int = 0
		var seconds: float = 0.0
		while _main.debris.bundles_on(0).size() == before and seconds < 60.0:
			var were: int = golem._stamps
			golem._clock += 0.05
			golem._stomp_cycle()
			seconds += 0.05
			stamps += int(golem._stamps > were)
		assert_eq(stamps, _main.crew.pack_stamps - 1, "and the last one makes the bundle")
		took.append(seconds)
	assert_almost_eq(took[0], _main.crew.pack_seconds, 0.5)
	var quicker: float = _main.upgrades.tree.node(&"golem_drill").values[0]
	assert_almost_eq(took[1], took[0] * quicker, 0.5)


func test_a_golem_never_stands_still_with_a_full_pile() -> void:
	_rest()
	# Nobody else carries anything away: the pile is full, packed, and stays full.
	var golem: Golem = _golem()
	golem.position.x = golem.stand_x()
	_lay(0, Smasher.pile_limit_of(_main.crew, _main.upgrades))
	var did: Dictionary[Golem.State, bool] = {}
	var idle: Array[float] = [0.0, 0.0]
	var watch: Callable = func() -> void:
		did[golem.state] = true
		var stands: bool = golem.state == Golem.State.WALK and golem.job == Golem.Job.NONE
		idle[0] = idle[0] + get_process_delta_time() if stands else 0.0
		idle[1] = maxf(idle[1], idle[0])
	get_tree().process_frame.connect(watch)
	Engine.time_scale = 4.0
	var busy: Callable = func() -> bool: return did.size() == Golem.State.size()
	assert_true(await wait_until(busy, 90.0), "it stomped, packed and carried: %s" % [did.keys()])
	await wait_seconds(20.0)
	get_tree().process_frame.disconnect(watch)
	assert_lt(idle[1], 1.0, "it never stood around")
	assert_gt(_main.stock.arrived, 0, "it took a bundle home itself")
	assert_gt(_main.work.total(WorkLog.List.CARRIED, &"golem"), 0, "and the Work page knows")


func test_bundles_and_golems_survive_save_and_reload() -> void:
	_stand(PIT_TREE)
	_rest()
	var golem: Golem = _golem()
	golem.process_mode = Node.PROCESS_MODE_DISABLED
	golem.put_on(2)
	golem.goal = 1
	_lay(1, 40)
	# Bundles as big as the golem carries.
	var size: int = golem.capacity()
	assert_eq(_main.debris.pack(1, _pile_x(1), 600.0, size, 1), size)
	assert_eq(_main.debris.pack(1, _pile_x(1), 600.0, size, 1), size)
	golem._take_bundle(_main.debris.claim(golem.get_instance_id(), 1, true))
	assert_eq(golem.carried(), size)
	var ids: PackedInt32Array = golem.load_ids()
	var bundle: PackedInt32Array = _ids(_main.debris.bundles_on(1)[0])
	assert_true(_main.save())
	var again: Main = _start()
	await wait_physics_frames(1)
	assert_eq(again.golems.size(), 1)
	assert_eq([again.golems[0].level, again.golems[0].goal], [2, 1])
	assert_eq(again.golems[0].load_ids(), ids, "what it carried")
	assert_true(again.golems[0].has_bundle())
	assert_eq(again.debris.loose_on(1), 40 - size, "nothing is lost")
	assert_eq(again.debris.bundles_on(1).size(), 1)
	assert_eq(_ids(again.debris.bundles_on(1)[0]), bundle, "the bundle that still lay there")


func test_a_smasher_takes_what_it_can_out_of_a_bundle_and_a_truck_too() -> void:
	_rest()
	_lay(0, 40)
	var debris: Debris = _main.debris
	assert_eq(debris.pack(0, _pile_x(0), 600.0, 30, 1), 30)
	var x: float = debris.bundles_on(0)[0].at.x
	var paws: Array[MeshInstance2D] = debris.take_packed(debris.claim(7, 0), 10)
	assert_eq(paws.size(), 10, "only its paws full")
	assert_eq(debris.bundles_on(0)[0].things.size(), 20, "the rest stays a bundle")
	var taken: Array[MeshInstance2D] = debris.take(x, 2000.0, 30)
	assert_eq(taken.size(), 30, "first what lies around, then out of the bundle")
	assert_true(debris.bundles_on(0).is_empty())
	assert_eq(debris.loose_on(0), 0)
	for node: MeshInstance2D in paws + taken:
		node.free()


func _start() -> Main:
	var main: Main = MAIN.instantiate()
	main.crew = Main.CREW.duplicate()
	# The stomp as this test was written: balance makes it rarer and narrower (#215).
	main.crew.stomp_seconds = 2.4
	main.crew.stomp_columns = 10.0
	main.crew.home_x = SHORT_ROAD_HOME
	main.crew.load_seconds = GearKit.QUICK_LOAD
	main.save_path = PATH
	add_child_autofree(main)
	return main


## The first smasher and hauler stand still, so that only golems work.
func _rest() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED


func _stand(levels: Dictionary) -> void:
	GearKit.give(_main.upgrades, levels)
	_grid.shaft_bottom = _main.pit.shaft_bottom()


## A golem at the edge of the shaft, hired like any other.
func _golem() -> Golem:
	var golem: Golem = _main._add_golem(Main.RULES.face_x - 200.0)
	_main.upgrades.load_save({"GOLEM": _main.golems.size(), "tree": GearKit.bought(_main.upgrades)})
	return golem


func _pile_x(level: int) -> float:
	var face: float = _grid.rules.face_x + _grid.face(_main.pit.level_row(level)) * 40.0
	return maxf(face - 60.0, _main.pit.left_edge(level))


## Lays `count` things from the top of the mountain down at the face of `level`.
func _lay(level: int, count: int) -> void:
	var column: int = 900
	for i: int in count:
		while _grid.is_heavy(_grid.id_at(Vector2i(column, _grid.height(column) - 1))):
			column += 1
		var at: Vector2i = Vector2i(column, _grid.height(column) - 1)
		var node: MeshInstance2D = _main.mountain.copy_of(at)
		assert(_main.mountain.remove(at))
		var left: float = maxf(_pile_x(level) - 150.0, _main.pit.left_edge(level))
		node.position = Vector2(lerpf(left, _pile_x(level), randf()), _main.pit.level_y(level))
		_main.debris.lay(node)
		column += 1


## No big thing left in the golem's piece of the wall.
func _break_the_big_ones(golem: Golem) -> void:
	for at: Vector2i in golem.piece():
		_main.mountain.crack(at, 1000)


func _ids(bundle: Bundles.Bundle) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for node: MeshInstance2D in bundle.things:
		ids.append(node.get_meta(Mountain.THING))
	return ids
