extends GutTest
## A batch keeps its used slots packed: removing a thing moves the last one into its slot.

var _batch: ThingBatch


func before_each() -> void:
	var square: PackedVector2Array = [
		Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 0), Vector2(4, 4), Vector2(0, 4)
	]
	var white: PackedColorArray = []
	white.resize(square.size())
	white.fill(Color.WHITE)
	_batch = ThingBatch.new(ThingMesh.to_mesh(square, white))
	add_child_autofree(_batch)


func test_things_get_the_next_free_slot_and_are_all_drawn() -> void:
	assert_eq(_batch.add(10, Transform2D()), 0)
	assert_eq(_batch.add(11, Transform2D()), 1)
	assert_eq(_batch.count(), 2)
	assert_eq(_batch.multimesh.visible_instance_count, 2)


func test_removing_moves_the_last_thing_into_the_gap() -> void:
	for id: int in [10, 11, 12]:
		_batch.add(id, Transform2D())
	assert_eq(_batch.remove(0), 12, "the last thing moves")
	assert_eq(_batch.ids, PackedInt64Array([12, 11]))
	assert_eq(_batch.remove(1), -1, "removing the last thing moves nothing")
	assert_eq(_batch.ids, PackedInt64Array([12]))
	assert_eq(_batch.multimesh.visible_instance_count, 1)


func test_a_full_batch_grows_and_keeps_every_thing() -> void:
	var many: int = ThingBatch.GROW * 3 + 5
	for id: int in many:
		_batch.add(id, Transform2D(0.0, Vector2(id, 0)))
	assert_eq(_batch.count(), many)
	assert_gte(_batch.multimesh.instance_count, many)
	assert_eq(_batch.multimesh.visible_instance_count, many)
	assert_eq(_batch.ids[many - 1], many - 1)


func test_ids_of_nodes_fit() -> void:
	var node: Node = Node.new()
	var id: int = node.get_instance_id()
	_batch.add(id, Transform2D())
	assert_eq(_batch.ids[0], id, "node ids are larger than 32 bits")
	node.free()
