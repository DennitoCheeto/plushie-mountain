extends GutTest
## Big numbers are shown short (1.2K, 34M) and never more than there is.


func test_small_numbers_stay_as_they_are() -> void:
	assert_eq(Short.number(0), "0")
	assert_eq(Short.number(7), "7")
	assert_eq(Short.number(999), "999")


func test_thousands_and_more_get_a_letter() -> void:
	assert_eq(Short.number(1000), "1K")
	assert_eq(Short.number(1234), "1.2K")
	assert_eq(Short.number(34_000_000), "34M")
	assert_eq(Short.number(5_600_000_000), "5.6B")
	assert_eq(Short.number(7_000_000_000_000), "7T")


func test_it_rounds_down() -> void:
	assert_eq(Short.number(1999), "1.9K")
	assert_eq(Short.number(999_999), "999K")
	assert_eq(Short.number(99_999), "99K")


func test_minus_keeps_its_sign() -> void:
	assert_eq(Short.number(-1500), "-1.5K")
