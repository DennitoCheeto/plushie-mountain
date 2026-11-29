extends GutTest
## Spec 01: the pile settles, stays calm, keeps everything inside and can be rebuilt.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.fixed_seed = 7
	add_child_autofree(_main)


func test_new_pile_settles_and_stays_calm() -> void:
	await wait_for_signal(_main.pile.settled, 10.0)
	await wait_physics_frames(240)
	assert_eq(_main.pile.things().size(), _main.pile.rules.thing_count)
	assert_gt(_main.pile.calm_share(), 0.97)


func test_nothing_leaves_the_play_space() -> void:
	await wait_for_signal(_main.pile.settled, 10.0)
	for thing: Thing in _main.pile.things().slice(0, 40):
		thing.sleeping = false
		thing.linear_velocity = Vector2(9000, -9000)
	await wait_physics_frames(180)
	var inside: Rect2 = Pile.AREA.grow(40).grow_side(SIDE_TOP, 600)
	for thing: Thing in _main.pile.things():
		assert_true(inside.has_point(thing.position), "outside at %s" % thing.position)


func test_r_builds_a_new_pile() -> void:
	await wait_physics_frames(2)
	var first: Thing = _main.pile.things()[0]
	_main.fixed_seed = 8
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(first))
	assert_eq(_main.pile.things().size(), _main.pile.rules.thing_count)
