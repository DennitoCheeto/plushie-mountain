extends GutTest
## What arrives home is counted once and paid in buttons.


func test_delivering_counts_the_things_and_pays_buttons() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(3, 1)
	stock.deliver(2, 4)
	assert_eq(stock.arrived, 5)
	assert_eq(stock.buttons, 11)


func test_spending_takes_buttons_but_never_what_arrived() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(10, 1)
	assert_true(stock.spend(7))
	assert_eq(stock.buttons, 3)
	assert_eq(stock.arrived, 10)
	assert_false(stock.spend(4))
	assert_false(stock.spend(-1))
	assert_eq(stock.buttons, 3)


func test_nothing_or_less_changes_nothing() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(0, 1)
	stock.deliver(-2, 1)
	assert_eq(stock.arrived, 0)
	assert_eq(stock.buttons, 0)
