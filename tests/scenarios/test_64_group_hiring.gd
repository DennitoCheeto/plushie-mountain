extends GutTest
## Spec 08b §8 (#184): the crew card sells a whole group once the crew is big, they all walk out, and a
## lift or belt card says that its next level also makes junk pay more.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 100_000_000

var _main: Main


func before_each() -> void:
	_gut_layer(false)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	var rules: ShopRules = Main.SHOP.duplicate()
	rules.group_from_crew = 2
	rules.group_size = 2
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


func test_the_card_offers_the_group_and_all_of_them_walk_out() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var card: Card = _main.menus.crew_cards[&"hauler"]
	var price: int = _main.upgrades.price(Upgrades.Item.HAULER)
	assert_eq(card.buy_button.text, "Buy 2 · %s diamonds" % Short.number(price))
	var had: int = _main.haulers.size()
	card.buy_button.pressed.emit()
	assert_eq(_main.haulers.size(), had + 2, "two walk out of the tent")
	assert_eq(_main.upgrades.level(Upgrades.Item.HAULER), 2)
	assert_eq(_main.stock.diamonds, RICH - price)
	assert_eq(card.count_label.text, "You have 3")


func test_a_lift_card_says_that_junk_pays_more_and_the_shaft_does_not() -> void:
	GearKit.give(_main.upgrades, {"level_1": 1})
	_main.menus.open(Menus.Page.MACHINES)
	await wait_process_frames(2)
	var page: MachinesPage = _main.menus.machines_page
	assert_string_contains(page.cards[&"lift"].next_label.text, "Junk pays 2.5 % more.")
	assert_false(page.cards[&"shaft"].next_label.text.contains("Junk pays"))
