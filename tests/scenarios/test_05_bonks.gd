extends GutTest
## Spec 03: a falling thing can bonk a gremlin, who flies, sees stars, gets up and goes again.

var _main: Main
var _grid: MountainGrid
var _smasher: Smasher


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	_grid = _main.mountain.grid
	_smasher = _main.smasher
	# A copy, so that the tests can make bonks certain without touching the game's numbers.
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 1.0
	await wait_physics_frames(2)


func test_a_thing_falling_in_the_mountain_bonks_and_the_gremlin_gets_up_again() -> void:
	_stand_under_the_first_column()
	var start: Vector2 = _smasher.position
	# It stands still under the thing until it is hit, and the thing falls slowly (a copy of the
	# rules): one long frame could carry it past the head in one step, too fast to be seen.
	_smasher.process_mode = Node.PROCESS_MODE_DISABLED
	_grid.rules = _grid.rules.duplicate()
	_grid.rules.gravity = 300.0
	_main.mountain.remove(Vector2i(0, 0))
	assert_true(await wait_until(_smasher.is_bonked, 2.0), "not bonked")
	_smasher.process_mode = Node.PROCESS_MODE_INHERIT
	var shown: Callable = func() -> bool: return _smasher.anim() == PixelArt.Anim.BONK
	assert_true(await wait_until(shown, 0.2), "it shows that it is bonked")
	var dazed: Callable = func() -> bool: return _smasher.bonk_state == Gremlin.Bonk.DAZED
	assert_true(await wait_until(dazed, 3.0), "never landed")
	assert_lt(_smasher.position.x, start.x - 50.0, "it should have flown off")
	assert_almost_eq(_smasher.position.y, _smasher.floor_y, 0.1)
	var up: Callable = func() -> bool: return not _smasher.is_bonked()
	assert_true(await wait_until(up, Main.CREW.daze_seconds + 1.0), "never got up")
	assert_eq(_smasher.tumble, 0.0)
	var before: int = _grid.removed_count
	var hits_again: Callable = func() -> bool: return _grid.removed_count > before
	assert_true(await wait_until(hits_again, 6.0), "did not go back to work")


func test_a_loose_thing_coming_down_bonks_and_springs_off() -> void:
	var piece: MeshInstance2D = _throw_a_piece()
	assert_true(await _keep_head_at(piece, 30.0), "not bonked")
	var height: float = piece.position.y
	await wait_process_frames(3)
	assert_lt(piece.position.y, height, "it should bounce up off the head")


func test_a_thing_below_the_head_does_not_bonk() -> void:
	var piece: MeshInstance2D = _throw_a_piece()
	assert_false(await _keep_head_at(piece, -30.0))


func test_no_second_bonk_right_after_getting_up() -> void:
	_smasher.bonk(0.1, 30.0)
	var up: Callable = func() -> bool: return not _smasher.is_bonked()
	assert_true(await wait_until(up, 3.0))
	_smasher.bonk(0.1, 30.0)
	assert_false(_smasher.is_bonked())


func test_a_bonk_interrupts_the_swing() -> void:
	var winding: Callable = func() -> bool: return _smasher.state == Smasher.State.WINDUP
	assert_true(await wait_until(winding, 3.0))
	_smasher.bonk(1.0, 5.0)
	await wait_seconds(1.0)
	assert_eq(_grid.removed_count, 0, "a bonked gremlin cannot hit")


func test_with_no_chance_nothing_bonks() -> void:
	_main.bonks.rules.bonk_chance = 0.0
	_stand_under_the_first_column()
	_main.mountain.remove(Vector2i(0, 0))
	await wait_seconds(0.4)
	assert_false(_smasher.is_bonked())


## Puts the smasher's head where the second thing of the first column is about to fall through.
func _stand_under_the_first_column() -> void:
	var above: Vector2 = _main.mountain.drawn_pose(_grid.id_at(Vector2i(0, 1))).origin
	_smasher.position = above + Vector2(0, Gremlin.HEAD_HEIGHT + 30.0)


## A thing that came loose, high up where nothing else is.
func _throw_a_piece() -> MeshInstance2D:
	var piece: MeshInstance2D = _main.mountain.copy_of(Vector2i(0, 0))
	piece.position = Vector2(900, 200)
	_main.debris.throw(piece)
	return piece


## Moves the smasher along with the piece, its head `below` pixels under it, for up to a second.
## True when that got it bonked.
func _keep_head_at(piece: MeshInstance2D, below: float) -> bool:
	for i: int in 70:
		if _smasher.is_bonked():
			return true
		if is_instance_valid(piece):
			_smasher.position = piece.position + Vector2(0, Gremlin.HEAD_HEIGHT + below)
		await wait_process_frames(1)
	return false
