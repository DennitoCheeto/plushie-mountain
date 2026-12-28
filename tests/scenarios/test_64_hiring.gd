extends GutTest
## Spec 08c §6 (#214): the crew card hires one raccoon at a time and says calmly which job is short,
## and a lift or belt card says that its next level also makes junk pay more.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 2_000_000_000

var _main: Main


func before_each() -> void:
	_gut_layer(false)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	var rules: ShopRules = Main.SHOP.duplicate()
	_main.upgrades.rules = rules
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func after_each() -> void:
	_gut_layer(true)


## The window of the test runner would take the clicks.
func _gut_layer(shown: bool) -> void:
	var layer: CanvasLayer = gut.get_parent() as CanvasLayer
	if layer != null:
		layer.visible = shown


func test_the_card_hires_one_and_it_walks_out() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var card: Card = _main.menus.crew_cards[&"hauler"]
	var price: int = _main.upgrades.price(Upgrades.Item.HAULER)
	assert_eq(card.buy_button.text, "Buy · %s diamonds" % Short.number(price))
	var had: int = _main.haulers.size()
	card.buy_button.pressed.emit()
	assert_eq(_main.haulers.size(), had + 1, "one walks out of the tent")
	assert_eq(_main.upgrades.level(Upgrades.Item.HAULER), 1)
	assert_eq(_main.stock.diamonds, RICH - price)
	assert_eq(card.count_label.text, "You have 2")


func test_the_hire_menu_says_which_job_is_short() -> void:
	_main.menus.open(Menus.Page.CREW)
	_main.menus.refresh()
	assert_string_contains(_main.menus.crew_label.text, "Room for more smashers")
	var things: Array = []
	var full: int = Smasher.pile_limit_of(_main.crew, _main.upgrades)
	for i: int in full:
		var cell: Vector2i = Vector2i(900 + i, _main.mountain.grid.height(900 + i) - 1)
		things.append(_main.mountain.copy_of(cell))
		assert_true(_main.mountain.remove(cell, true))
	for thing: MeshInstance2D in things:
		_main.debris.throw(thing)
	_main.menus.refresh()
	assert_string_contains(_main.menus.crew_label.text, "Piles are growing")


func test_a_lift_card_says_that_junk_pays_more_and_the_shaft_does_not() -> void:
	GearKit.give(_main.upgrades, {"level_1": 1})
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(2)
	var page: MachinesPage = _main.menus.machines_page
	assert_string_contains(page.cards[&"lift"].next_label.text, "Junk pays 2.5 % more.")
	assert_false(page.cards[&"shaft"].next_label.text.contains("Junk pays"))
