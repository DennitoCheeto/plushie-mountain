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


func _thing(at: Vector2) -> MeshInstance2D:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.mesh = ThingMesh.to_mesh(
		PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(0, 5)]),
		PackedColorArray([Color.RED, Color.RED, Color.RED])
	)
	node.position = at
	return node
