extends GutTest
## Spec 07 §4 (#113): the late game stays smooth. However it is played, the number of loose things
## is bounded: above `MountainRules.most_loose` the ones lying longest go to the press at once, so
## nothing removed is lost from the counter. A save with far more loose things loads that way too.
## Arriving at the near view, the things in view are drawn over a few frames instead of in one long
## one; the far picture shows until then.

const PATH: String = "user://test_36_speed.dat"
const MAIN: PackedScene = preload("res://src/main/main.tscn")
const LIMIT: int = 40

var _main: Main


func before_each() -> void:
	SaveFile.erase(PATH)


func after_all() -> void:
	SaveFile.erase(PATH)


func test_loose_things_stay_under_the_limit_and_the_counter_loses_nothing() -> void:
	await _start()
	var rules: MountainRules = _main.mountain.grid.rules.duplicate()
	rules.most_loose = LIMIT
	_main.mountain.grid.rules = rules
	var diamonds: int = _main.stock.diamonds
	var removed: int = _knock_loose(LIMIT * 3)
	# Only lying things are pressed: once all have landed, no more than the limit are left.
	var under: Callable = func() -> bool: return _main.debris.count() <= LIMIT
	assert_true(await wait_until(under, 8.0), "never more loose than the limit once down")
	assert_gt(_main.stock.arrived, 0, "the ones lying longest were pressed")
	assert_eq(
		_main.stock.arrived + _main.debris.count(), removed, "every removed thing is counted once"
	)
	assert_gt(_main.stock.diamonds, diamonds, "pressed as if hauled home")


func test_a_save_with_too_many_loose_things_presses_the_oldest_when_it_loads() -> void:
	var most: int = Main.RULES.most_loose
	var ids: PackedInt32Array = PackedInt32Array(range(most + 500))
	var spots: PackedVector2Array = []
	var turns: PackedFloat32Array = []
	for id: int in ids:
		spots.append(Vector2(200.0 + id % 40, Main.RULES.ground_y))
		turns.append(0.0)
	SaveFile.write(PATH, {"loose": {"ids": ids, "spots": spots, "turns": turns}})
	await _start(PATH)
	var kept: int = Debris.press_goal(most)
	assert_eq(_main.debris.lying_count(), kept, "only so many are laid down")
	assert_eq(_main.stock.arrived, ids.size() - kept, "the rest went to the press")
	assert_eq(
		_main.debris.oldest_lying().get_meta(Mountain.THING), ids.size() - kept, "the newest stay"
	)


func test_arriving_at_the_near_view_shows_the_far_picture_until_everything_is_drawn() -> void:
	await _start()
	var face: Vector2i = Smasher.cell_in_row(_main.mountain.grid, 0)
	_main.zoom_to(_main.pixels.farthest)
	await wait_process_frames(2)
	assert_false(_main.mountain.detailed)
	# The last stop with things drawn one by one: the most things in view.
	_main.zoom_to(_main.pixels.zoom_of(1), _main.to_screen(_main.mountain.grid.centre(face)))
	await wait_process_frames(1)
	assert_true(_main.mountain.detailed)
	if _main.mountain.is_filling():
		assert_true(_main.mountain.far.visible, "the far picture while things are drawn")
	var drawn: Callable = func() -> bool: return not _main.mountain.is_filling()
	assert_true(await wait_until(drawn, 5.0), "everything in view gets drawn")
	await wait_process_frames(1)
	assert_false(_main.mountain.far.visible)
	assert_true(_main.mountain.is_drawn(_main.mountain.grid.id_at(face)))


## Takes `count` things off the tops of columns far out (there is always something there) and
## throws them, as smashers do. Returns how many things are gone from the mountain.
func _knock_loose(count: int) -> int:
	var grid: MountainGrid = _main.mountain.grid
	for i: int in count:
		var column: int = 900 + i % 20
		var cell: Vector2i = Vector2i(column, grid.height(column) - 1)
		var flyer: MeshInstance2D = _main.mountain.copy_of(cell)
		assert_true(_main.mountain.remove(cell, true))
		flyer.position = Vector2(700.0 + i, Main.RULES.ground_y - 200.0)
		_main.debris.throw(flyer)
	return grid.removed_count


func _start(path: String = "") -> void:
	_main = MAIN.instantiate()
	_main.save_path = path
	add_child_autofree(_main)
	# Only the test moves things here.
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)
	# Never written back over the test's save.
	_main.save_path = ""
