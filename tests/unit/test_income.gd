extends GutTest
## Spec 04 §9: a price you can't afford yet shows how long until you can, from the diamonds that came
## in lately.


func test_nothing_came_in_yet() -> void:
	var income: Income = Income.new()
	income.tick(10.0)
	assert_eq(income.rate(), 0.0)
	assert_eq(income.seconds_until(5), -1.0)
	assert_string_contains(income.wait_text(5), "haulers")


func test_the_rate_of_the_last_minute() -> void:
	var income: Income = Income.new()
	for second: int in 30:
		income.add(2)
		income.tick(1.0)
	assert_almost_eq(income.rate(), 2.0, 0.01)
	assert_almost_eq(income.seconds_until(80), 40.0, 0.5)
	assert_eq(income.wait_text(80), "in 40 s")


func test_old_diamonds_drop_out_of_the_window() -> void:
	var income: Income = Income.new()
	income.add(600)
	for second: int in Income.WINDOW + 5:
		income.tick(1.0)
	assert_eq(income.rate(), 0.0)


func test_enough_is_now() -> void:
	var income: Income = Income.new()
	assert_eq(income.seconds_until(0), 0.0)
	assert_eq(income.wait_text(-3), "now")


func test_waits_are_written_short() -> void:
	assert_eq(Income.wait_words(0.0), "now")
	assert_eq(Income.wait_words(0.4), "in 1 s", 'a price not yet there is never "now"')
	assert_eq(Income.wait_words(39.2), "in 40 s")
	assert_eq(Income.wait_words(150.0), "in 3 min")
	assert_eq(Income.wait_words(4.0 * 3600.0), "in 4 h")


func test_the_rate_next_to_the_money_is_short() -> void:
	assert_eq(Income.rate_words(0.0), "+0/s")
	assert_eq(Income.rate_words(0.46), "+0.4/s", "a tenth, rounded down")
	assert_eq(Income.rate_words(4.0), "+4/s")
	assert_eq(Income.rate_words(9.95), "+9.9/s")
	assert_eq(Income.rate_words(12.7), "+12/s")
	assert_eq(Income.rate_words(1234.0), "+1.2K/s")
