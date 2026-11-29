extends GutTest
## Spec 01: moving things is heard, by material; finds and round ends are heard.

var _main: Main
var _heard: Array[StringName] = []


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.fixed_seed = 7
	add_child_autofree(_main)
	await wait_for_signal(_main.pile.settled, 10.0)
	await wait_seconds(0.5)
	_heard.clear()
	_main.sounds.played.connect(func(sound: StringName) -> void: _heard.append(sound))


func test_picking_up_each_material_plays_its_own_sound() -> void:
	for stuff: int in ThingKind.Stuff.values():
		await wait_seconds(0.4)
		_heard.clear()
		var thing: Thing = _last_of(stuff)
		_main.pile.bring_to_front(thing)
		_main.digger.press(thing.global_position)
		var picked: Thing = _main.digger.carried()[0]
		assert_eq(_heard[0], Sounds.of_stuff(picked.kind.stuff))
		_main.digger.release()


func test_brushing_is_heard() -> void:
	_main.digger.select(Digger.Tool.BRUSH)
	_main.digger.press(Vector2(900, 800))
	for step: int in 30:
		_main.digger.move(Vector2(900 + step * 15, 800))
		await wait_physics_frames(1)
	_main.digger.release()
	assert_gt(_heard.size(), 0)


func test_finding_everything_cheers() -> void:
	for thing: Thing in _main.treasures.duplicate():
		_main.pile.bring_to_front(thing)
		assert_true(_main.try_collect(_point_on(thing)))
	assert_eq(_heard.count(Sounds.FOUND), 3)
	assert_eq(_heard.count(Sounds.DONE), 1)


## The topmost thing of one material.
func _last_of(stuff: int) -> Thing:
	var same: Array[Thing] = _main.pile.things().filter(
		func(other: Thing) -> bool: return other.kind.stuff == stuff
	)
	return same[-1]


## A point where the drawing really is (a crescent has nothing in its middle).
func _point_on(thing: Thing) -> Vector2:
	for shape: PackedVector2Array in thing.kind.parts:
		for corner: Vector2 in shape:
			if thing.kind.covers(corner * 0.8):
				return thing.to_global(corner * 0.8 * thing.draw_scale)
	return thing.global_position
