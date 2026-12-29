extends GutTest
## Spec 08b playtest points 16 and 22, and the sparkles in empty sky (#235).

const DEPTH_BELTS: StringName = &"depth_belts"

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func _find_loose() -> Finds.Out:
	var finds: Finds = _main.finds
	assert_true(finds.turn_up())
	var out: Finds.Out = finds.waiting()
	var flyer: MeshInstance2D = _main.mountain.copy_of(out.cell)
	assert_true(_main.mountain.remove(out.cell, true))
	finds.track(flyer)
	_main.debris.add_child(flyer)
	_main.debris.remove_child(flyer)
	_main.debris.lay(flyer)
	return out


func test_a_find_that_lies_sparkles_and_one_deep_in_a_load_does_not() -> void:
	var out: Finds.Out = _find_loose()
	var finds: Finds = _main.finds
	assert_true(finds.is_seen(out), "it lies there")
	# Taken up into a load: outside the scene, at a place in the load, not in the world.
	assert_true(_main.debris.pick(out.node))
	out.node.position = Vector2(0.0, -240.0)
	assert_false(finds.is_seen(out))
	assert_false(finds.click(Vector2(0.0, -240.0)), "nothing to click in the sky")
	await wait_physics_frames(30)
	for child: Node in finds.get_children():
		if child is Sparkle:
			assert_gt((child as Sparkle).position.distance_to(Vector2(0.0, -240.0)), 100.0)
	out.node.free()


func test_the_belt_warns_only_when_longer_belts_can_be_bought() -> void:
	var signs: BeltSigns = _main.conveyors.signs
	var machines: Machines = _main.upgrades.machines
	assert_false(signs.can_lengthen(), "nothing built yet")
	GearKit.give(
		_main.upgrades, {"level_1": 1, "lift": 1, "crank_belt": 1, "belt": 2, "level_belts": 1}
	)
	assert_true(machines.level(DEPTH_BELTS) > 0)
	assert_false(signs.can_lengthen(), "longer belts come with the factory")
	assert_string_contains(signs.help_line(), "era 3")
	_main.upgrades.tree.set_level(&"workshop", 1)
	_main.upgrades.tree.set_level(&"factory", 1)
	assert_true(signs.can_lengthen())
	assert_string_contains(signs.help_line(), "Machines > Depth belts")


func test_heavy_hitters_stands_with_smashing() -> void:
	assert_eq(_main.upgrades.tree.node(&"heavy_hitters").branch, &"smash")
