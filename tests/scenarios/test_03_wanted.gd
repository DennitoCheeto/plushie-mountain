extends GutTest
## Spec 01: three hidden things, click to collect, new pile, hint.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.fixed_seed = 7
	add_child_autofree(_main)
	await wait_for_signal(_main.pile.settled, 10.0)


func test_three_things_are_hidden_and_shown_next_to_pip() -> void:
	assert_eq(_main.treasures.size(), 3)
	assert_eq(_main.board.cards.size(), 3)
	for i: int in 3:
		var thing: Thing = _main.treasures[i]
		assert_eq(_main.board.cards[i].kind.id, thing.kind.id)
		var share: float = Hider.visible_share(_main.pile, thing, thing.kind)
		assert_lt(share, 0.45, "%s shows %.2f" % [thing.kind.id, share])


func test_hiding_works_for_other_piles_too() -> void:
	for pile_seed: int in [11, 12, 13]:
		_main.fixed_seed = pile_seed
		_main.new_pile()
		await wait_for_signal(_main.pile.settled, 10.0)
		for thing: Thing in _main.treasures:
			var share: float = Hider.visible_share(_main.pile, thing, thing.kind)
			assert_lt(share, 0.45, "seed %d %s %.2f" % [pile_seed, thing.kind.id, share])


func test_a_covered_thing_cannot_be_clicked() -> void:
	var thing: Thing = _main.treasures[0]
	var at: Vector2 = _point_on(thing)
	var others: Array[Thing] = _main.pile.things().filter(
		func(other: Thing) -> bool: return other not in _main.treasures
	)
	var cover: Thing = others[0]
	# Lay a piece of junk on top so that its drawing sits exactly over that point.
	cover.global_position += at - _point_on(cover)
	_main.pile.bring_to_front(cover)
	assert_eq(_main.pile.topmost_at(at), cover)
	_click(at)
	assert_false(_main.quest.is_found(thing.kind.id))


func test_clicking_a_visible_thing_collects_it() -> void:
	var thing: Thing = _main.treasures[0]
	var id: StringName = thing.kind.id
	_main.pile.bring_to_front(thing)
	watch_signals(_main)
	_click(_point_on(thing))
	assert_true(_main.quest.is_found(id))
	assert_true(_main.board.cards[0].found)
	assert_signal_emitted(_main, "thing_found")
	await wait_physics_frames(2)
	assert_false(is_instance_valid(thing))


func test_finding_all_three_offers_a_new_pile() -> void:
	assert_false(_main.done_panel.visible)
	for thing: Thing in _main.treasures.duplicate():
		_main.pile.bring_to_front(thing)
		_click(_point_on(thing))
	assert_true(_main.done_panel.visible)
	(_main.done_panel as Button).pressed.emit()
	assert_false(_main.done_panel.visible)
	await wait_for_signal(_main.pile.settled, 10.0)
	assert_eq(_main.treasures.size(), 3)
	assert_false(_main.quest.is_complete())


func test_hint_twinkles_after_sixty_seconds_without_a_find() -> void:
	watch_signals(_main)
	_main.quest.tick(58.0)
	await wait_physics_frames(5)
	assert_signal_not_emitted(_main, "hint_shown")
	_main.quest.tick(3.0)
	await wait_physics_frames(5)
	assert_signal_emitted(_main, "hint_shown")


## A point where the thing's drawing really is.
func _point_on(thing: Thing) -> Vector2:
	for shape: PackedVector2Array in thing.kind.parts:
		var middle: Vector2 = Vector2.ZERO
		for point: Vector2 in shape:
			middle += point / shape.size()
		if thing.kind.covers(middle):
			return thing.to_global(middle * thing.draw_scale)
	return thing.global_position


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		_main._unhandled_input(event)
