extends GutTest
## What arrives at the base is counted once and paid in diamonds.


func test_delivering_counts_the_things_and_pays_diamonds() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(3, 4)
	stock.deliver(2, 7)
	assert_eq(stock.arrived, 5)
	assert_eq(stock.diamonds, 11)


func test_spending_takes_diamonds_but_never_what_arrived() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(10, 10)
	assert_true(stock.spend(7))
	assert_eq(stock.diamonds, 3)
	assert_eq(stock.arrived, 10)
	assert_false(stock.spend(4))
	assert_false(stock.spend(-1))
	assert_eq(stock.diamonds, 3)


func test_nothing_or_less_changes_nothing() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(0, 5)
	stock.deliver(-2, 5)
	stock.deliver(1, -5)
	assert_eq(stock.arrived, 1)
	assert_eq(stock.diamonds, 0)


func test_a_saved_stock_comes_back() -> void:
	var stock: Stock = Stock.new()
	stock.deliver(12, 345)
	var loaded: Stock = Stock.new()
	loaded.load_save(stock.to_save())
	assert_eq(loaded.arrived, 12)
	assert_eq(loaded.diamonds, 345)
	loaded.load_save({})
	assert_eq(loaded.diamonds, 0)
