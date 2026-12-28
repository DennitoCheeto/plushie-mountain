extends GutTest
## Spec 08b §7 (#176): bugs and small things. The mouse wheel never zooms the world while a menu is
## open. A Buy button that is grey never says "Affordable now". Every locked crew card is the same
## dark silhouette. A hauler hit while loading keeps what it had. The skill tree's area buttons show
## only once the tree is bigger than the screen.

const RICH: int = 2_000_000_000
const MANY: int = 40
const MAIN: PackedScene = preload("res://src/main/main.tscn")

var _main: Main


func before_each() -> void:
	seed(176)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.load_seconds = 2.0
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_the_wheel_zooms_the_world_only_while_no_menu_is_open() -> void:
	var start: float = _main.camera.zoom.x
	for page: Menus.Page in [Menus.Page.CREW, Menus.Page.MACHINES, Menus.Page.STATUES]:
		_main.menus.open(page)
		for button: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_main._unhandled_input(_wheel(button))
		assert_false(_main.is_sliding(), "no zoom behind menu %d" % page)
	await wait_seconds(PixelZoom.SLIDE_SECONDS + 0.1)
	assert_eq(_main.camera.zoom.x, start, "the world stays as it was")
	_main.menus.close()
	_main._unhandled_input(_wheel(MOUSE_BUTTON_WHEEL_DOWN))
	assert_true(_main.is_sliding(), "with the menu closed the wheel zooms again")


func test_a_grey_buy_button_never_says_affordable_now() -> void:
	GearKit.give(_main.upgrades, {"workshop": 1, "factory": 1, "tents": 3})
	var price: int = _main.upgrades.price(Upgrades.Item.GOLEM)
	assert_gt(price, 0, "golems can be hired")
	# Diamonds came in fast lately, but in lumps: one short of the price is a moment away.
	_main.income.add(price * 100)
	_main.income.tick(1.0)
	_main.stock.diamonds = price - 1
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	var card: Card = _main.menus.crew_cards[&"golem"]
	assert_true(card.buy_button.disabled, "one diamond short")
	assert_false(card.wait_label.text.contains("now"), "not 'now': " + card.wait_label.text)
	_main.stock.diamonds = price
	_main.menus.refresh()
	assert_false(card.buy_button.disabled, "enough now")


func test_every_locked_crew_card_is_the_same_dark_silhouette() -> void:
	_main.menus.open(Menus.Page.CREW)
	await wait_process_frames(2)
	for kind: StringName in [&"big_gremlin", &"golem"]:
		var picture: Picture = _main.menus.crew_cards[kind].picture
		assert_false(picture.lit, kind + " is locked at the start")
		var dark: ShaderMaterial = picture.stage.material as ShaderMaterial
		assert_not_null(dark, kind + " is drawn dark")
		assert_eq(dark.get_shader_parameter(&"hidden"), Picture.HIDDEN, kind + ": no colour shows")


func test_a_hauler_hit_while_loading_keeps_what_it_had() -> void:
	var hauler: Hauler = _main.hauler
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in 30:
		_main.debris.lay(_lay(Vector2(700.0 + i % 3 * Debris.SPOT, Main.RULES.ground_y)))
	var loading: Callable = func() -> bool: return hauler.is_loading() and hauler.carried() >= 2
	assert_true(await wait_until(loading, 20.0), "it stands at the pile and loads")
	var had: int = hauler.carried()
	var arrived: int = _main.stock.arrived
	hauler.bonk(0.3, 2.0)
	assert_eq(hauler.carried(), had, "the load stays in the wheelbarrow")
	assert_false(hauler.is_loading())
	Engine.time_scale = 4.0
	var home: Callable = func() -> bool: return _main.stock.arrived >= arrived + had
	assert_true(await wait_until(home, 60.0), "and it brings it home after getting up")


func test_the_trees_area_buttons_show_only_once_the_tree_is_bigger_than_the_screen() -> void:
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(3)
	assert_true(_main.menus.tree_map.fits_on_screen(), "today's tree fits")
	for button: Button in _main.menus.area_buttons.values():
		assert_false(button.is_visible_in_tree(), button.text + " is hidden")
	assert_true(_main.menus.help_button.is_visible_in_tree(), "the ? stays")
	# Eras from now, with 40 nodes in every area, they come back by themselves.
	var big: Main = MAIN.instantiate()
	big.upgrades = Upgrades.new(Main.SHOP, FullTree.rules(MANY), Main.FINDS)
	add_child_autofree(big)
	await wait_physics_frames(2)
	big.menus.open(Menus.Page.TREE)
	await wait_process_frames(3)
	assert_false(big.menus.tree_map.fits_on_screen())
	for button: Button in big.menus.area_buttons.values():
		assert_true(button.is_visible_in_tree(), button.text + " shows")


func _wheel(button: MouseButton) -> InputEventMouseButton:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	click.position = Main.SCREEN / 2.0
	return click


## A thing out of the mountain, lying at `at`.
func _lay(at: Vector2) -> MeshInstance2D:
	var grid: MountainGrid = _main.mountain.grid
	var column: int = 900
	var cell: Vector2i = Vector2i(column, grid.height(column) - 1)
	while grid.is_heavy(grid.id_at(cell)):
		column += 1
		cell = Vector2i(column, grid.height(column) - 1)
	var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(cell))
	var node: MeshInstance2D = _main.mountain.copy_of(cell)
	assert_true(_main.mountain.remove(cell, true))
	node.set_meta(Debris.KIND, kind.id)
	node.position = at
	return node
