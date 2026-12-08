extends GutTest
## Spec 07 §8 (#115): the flow bar's numbers and its red link. `Flow` turns the game's running
## totals into things a second over the last few seconds, and names the link that holds the chain
## back: the one furthest along with things waiting in front of it.

const ALL_IN_USE: Array[bool] = [true, true, true, true, true]
const NO_LIFT_OR_BELT: Array[bool] = [true, true, false, false, true]


func test_no_rate_before_two_samples() -> void:
	var flow: Flow = Flow.new(10.0)
	assert_eq(flow.rate(Flow.Link.DIG), 0.0)
	flow.sample(0.5, _totals(100, 0, 0, 0, 0))
	assert_eq(flow.rate(Flow.Link.DIG), 0.0, "one sample is no rate yet")


func test_a_rate_is_things_a_second_over_the_window() -> void:
	var flow: Flow = Flow.new(10.0)
	for i: int in 41:
		# Every half second: 4 dug, 1 carried, the press 1 every second.
		flow.sample(0.5, _totals(4 * i, i, 0, 0, floori(i / 2.0)))
	assert_almost_eq(flow.rate(Flow.Link.DIG), 8.0, 0.001)
	assert_almost_eq(flow.rate(Flow.Link.CARRY), 2.0, 0.001)
	assert_almost_eq(flow.rate(Flow.Link.LIFT), 0.0, 0.001)
	assert_almost_eq(flow.rate(Flow.Link.PRESS), 1.0, 0.05)


func test_only_the_last_seconds_count() -> void:
	var flow: Flow = Flow.new(10.0)
	var dug: int = 0
	for i: int in 20:
		dug += 10
		flow.sample(0.5, _totals(dug, 0, 0, 0, 0))
	assert_almost_eq(flow.rate(Flow.Link.DIG), 20.0, 0.001, "20 a second while digging")
	for i: int in 20:
		flow.sample(0.5, _totals(dug, 0, 0, 0, 0))
	assert_almost_eq(flow.rate(Flow.Link.DIG), 0.0, 0.001, "10 s later it shows the stop")
	dug += 5
	flow.sample(0.5, _totals(dug, 0, 0, 0, 0))
	assert_almost_eq(flow.rate(Flow.Link.DIG), 0.5, 0.001, "a new hauler shows at once")


func test_only_differences_count() -> void:
	var flow: Flow = Flow.new(10.0)
	# A loaded save: the press had pressed 5000 before.
	flow.sample(0.0, _totals(0, 0, 0, 0, 5000))
	flow.sample(1.0, _totals(0, 0, 0, 0, 5003))
	assert_almost_eq(flow.rate(Flow.Link.PRESS), 3.0, 0.001)
	flow.sample(1.0, _totals(0, 0, 0, 0, 0))
	assert_eq(flow.rate(Flow.Link.PRESS), 0.0, "a total that went down is never negative")


func test_with_nothing_waiting_digging_is_the_limit() -> void:
	assert_eq(Flow.limit(ALL_IN_USE, _waiting(false, false, false)), Flow.Link.DIG)


func test_things_waiting_at_the_faces_make_carrying_the_limit() -> void:
	assert_eq(Flow.limit(ALL_IN_USE, _waiting(true, false, false)), Flow.Link.CARRY)


func test_the_limit_is_the_jam_furthest_along() -> void:
	assert_eq(Flow.limit(ALL_IN_USE, _waiting(true, true, false)), Flow.Link.LIFT)
	assert_eq(Flow.limit(ALL_IN_USE, _waiting(true, true, true)), Flow.Link.BELT)
	assert_eq(Flow.limit(ALL_IN_USE, _waiting(false, true, false)), Flow.Link.LIFT)


func test_a_link_not_there_yet_is_never_the_limit() -> void:
	assert_eq(Flow.limit(NO_LIFT_OR_BELT, _waiting(true, true, true)), Flow.Link.CARRY)
	assert_eq(Flow.limit(NO_LIFT_OR_BELT, _waiting(false, true, true)), Flow.Link.DIG)


func test_numbers_are_short() -> void:
	assert_eq(Flow.words(8.0), "8/s")
	assert_eq(Flow.words(0.5), "0.5/s")
	assert_eq(Flow.words(1234.0), "1.2K/s")
	assert_eq(Flow.words(0.0), "0/s")


func test_every_name_uses_letters_the_font_has() -> void:
	for name: String in Flow.NAMES:
		assert_true(PixelFont.can_write(name + " 0.5/s > -"), name)
	assert_eq(Flow.NAMES.size(), Flow.Link.size(), "a name per link")


func _totals(dig: int, carry: int, lift: int, belt: int, press: int) -> PackedInt64Array:
	return PackedInt64Array([dig, carry, lift, belt, press])


## Waiting at the faces, the lift and the belt; never at digging or the press.
func _waiting(faces: bool, lift: bool, belt: bool) -> Array[bool]:
	return [false, faces, lift, belt, false]
