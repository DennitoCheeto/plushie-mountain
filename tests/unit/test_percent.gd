extends GutTest
## The removed share: honest, and visibly moving from the first thing on.

const TOTAL: int = 50_000_000


func test_nothing_and_the_first_thing_read_differently() -> void:
	assert_eq(Percent.text(0, TOTAL), "0.000000%")
	assert_eq(Percent.text(1, TOTAL), "0.000002%")


func test_decimals_shrink_as_the_value_grows() -> void:
	assert_eq(Percent.text(4_999, TOTAL), "0.009998%")
	assert_eq(Percent.text(5_000, TOTAL), "0.0100%")
	assert_eq(Percent.text(500_000, TOTAL), "1.00%")


func test_it_never_claims_more_than_was_removed() -> void:
	assert_eq(Percent.text(TOTAL - 1, TOTAL), "99.99%")
	assert_eq(Percent.text(TOTAL, TOTAL), "100.00%")


func test_it_only_goes_up() -> void:
	var before: float = -1.0
	for removed: int in range(0, 20_000, 7):
		var value: float = Percent.text(removed, TOTAL).trim_suffix("%").to_float()
		assert_true(value >= before, "went down at %d" % removed)
		before = value
