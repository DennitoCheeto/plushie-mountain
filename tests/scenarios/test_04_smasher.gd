extends GutTest
## Spec 03: a teal smasher walks up and knocks things loose by itself, they fly off and vanish, and
## your own hits flash too. Nobody touches the mouse unless a test says so.

var _main: Main
var _grid: MountainGrid


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	_grid = _main.mountain.grid


func test_the_smasher_knocks_the_first_thing_loose_within_two_seconds() -> void:
	var before: int = _grid.count()
	assert_true(await wait_until(_something_removed, 2.0), "nothing knocked loose")
	assert_eq(_grid.count(), before - _grid.removed_count)
	var expected: String = Percent.text(_grid.removed_count, Main.RULES.total_things)
	assert_eq(_main.percent_label.text, "Mountain removed: " + expected)


func test_it_keeps_going_on_its_own() -> void:
	var several: Callable = func() -> bool:
		return _grid.removed_count >= Main.CREW.things_per_hit * 3
	assert_true(await wait_until(several, 8.0), "stopped hitting")


func test_it_walks_up_to_the_mountain() -> void:
	var start: float = _main.smasher.position.x
	_main.smasher.position.x = start - 200.0
	await wait_seconds(0.4)
	assert_gt(_main.smasher.position.x, start - 160.0)
	assert_lt(_main.smasher.position.x, _main.smasher.stand_x() + 1.0)


func test_a_hit_sparks_and_the_loose_things_fly_off_and_vanish() -> void:
	assert_true(await wait_until(_something_removed, 2.0))
	assert_gt(_main.debris.count(), 0)
	assert_gt(_main.effects.sparks.size(), 0)
	assert_gt(_main.effects.rings.size(), 0)
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var gone: Callable = func() -> bool:
		return _main.debris.count() == 0 and _main.debris.get_child_count() == 0
	assert_true(await wait_until(gone, 4.0), "things stayed lying around")


func test_your_own_hits_flash_too() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_main.hands.press(_grid.centre(Vector2i(_grid.face(3), 3)))
	assert_true(await wait_until(_something_removed, 1.0))
	_main.hands.release()
	assert_gt(_main.effects.rings.size(), 0)
	assert_gt(_main.debris.count(), 0)


func test_the_smasher_glows_teal() -> void:
	assert_eq(_main.smasher.tint, Smasher.TEAL)


func _something_removed() -> bool:
	return _grid.removed_count > 0
