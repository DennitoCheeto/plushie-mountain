extends GutTest
## Spec 05, step 7 (#76): the screen and the menus are pixel art. Money and diamonds per second on
## dark pixel panels top left; Crew, Tree and Vehicles buttons with icons and red badges top right;
## the pixel font everywhere; pixel frames for the menus, cards and settings; the cards show the
## crew and the vehicles in their own pixel art; "+120" floats up where diamonds are made. Every
## name says raccoon, bear, fridge tower and so on: no "gremlin" is left on the screen.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const RICH: int = 100_000_000
const SHORT_ROAD_HOME: float = 90.0

var _main: Main


func before_each() -> void:
	seed(76)
	_main = MAIN.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	_main.crew.load_seconds = GearKit.QUICK_LOAD
	add_child_autofree(_main)
	_main.bonks.rules = Main.CREW.duplicate()
	_main.bonks.rules.bonk_chance = 0.0
	await wait_physics_frames(2)


## Every label and button under `node`.
func _controls(node: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in node.get_children():
		if child is Label or child is Button:
			found.append(child as Control)
		found.append_array(_controls(child))
	return found


func _text_of(control: Control) -> String:
	return (control as Label).text if control is Label else (control as Button).text


## What the screen can say: every label and button with each menu open, every tree node, every
## find, and the notes that pop up.
func _every_text() -> Array[String]:
	var texts: Array[String] = []
	for page: Menus.Page in [Menus.Page.CREW, Menus.Page.TREE, Menus.Page.MACHINES]:
		_main.menus.open(page)
		for control: Control in _controls(_main.hud):
			texts.append(_text_of(control))
	var tree: SkillTree = _main.upgrades.tree
	for id: StringName in tree.ids():
		texts.append(tree.node(id).title)
		texts.append(tree.node(id).hint)
	for find: FindInfo in Main.FINDS.kinds:
		texts.append(find.title)
		texts.append_array(find.hints)
	for era: int in range(1, tree.rules.eras() + 1):
		texts.append(tree.rules.era_name(era))
	texts.append_array(Main.SHOP.truck_level_names)
	texts.append_array(Main.SHOP.catapult_level_names)
	texts.append_array(Main.SHOP.digger_level_names)
	texts.append_array(Menus.ROOM_NODES)
	for note: String in [
		Main.BURIED_NOTE,
		Main.TOO_HEAVY_NOTE,
		Main.CLOCK_NOTE,
		Main.ERA_NOTE,
		Main.FIND_NOTE,
		FindToast.TITLE,
		FindToast.MORE,
		StatueList.HEADER,
		StatueList.NOT_YET_HINT,
		StatueList.PAIR_LEFT,
		Main.HELP,
	]:
		texts.append(note)
	return texts


func test_no_gremlin_is_left_on_the_screen() -> void:
	_main.stock.diamonds = RICH
	_main.menus.refresh()
	var texts: Array[String] = _every_text()
	assert_gt(texts.size(), 150)
	for text: String in texts:
		assert_false(text.to_lower().contains("gremlin"), "still says gremlin: " + text)
	var cards: Dictionary[StringName, Card] = _main.menus.crew_cards
	assert_eq(cards[&"big_gremlin"].name_label.text, "Bear")
	assert_eq(_main.upgrades.tree.node(&"flats").title, "Fridge tower")
	assert_eq(_main.upgrades.tree.node(&"tents").title, "More dens")
	assert_eq(_main.upgrades.tree.node(&"bunk_huts").title, "Trash-can bunks")


func test_every_text_is_written_in_the_pixel_font() -> void:
	_main.stock.diamonds = RICH
	_main.menus.refresh()
	for text: String in _every_text():
		assert_true(PixelFont.can_write(text), "a letter the font lacks: " + text)
	var controls: Array[Control] = _controls(_main.hud)
	assert_gt(controls.size(), 30)
	for control: Control in controls:
		assert_eq(control.get_theme_font(&"font"), PixelFont.font(), _text_of(control))
	assert_eq(_main.hud.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "no pixel smoothed")


func test_the_menus_cards_and_settings_wear_pixel_frames_and_icons() -> void:
	var frames: Texture2D = PixelArt.texture(PixelArt.UI_FRAMES)
	var boxes: Array[StyleBox] = [
		_main.menus.window.get_theme_stylebox(&"panel"),
		_main.menus.crew_cards[&"smasher"].get_theme_stylebox(&"panel"),
		_main.menus.machines_page.cards[&"truck"].get_theme_stylebox(&"panel"),
		_main.menus.close_button.get_theme_stylebox(&"normal"),
		_main.settings.settings_button.get_theme_stylebox(&"normal"),
		_main.settings.yes_button.get_theme_stylebox(&"normal"),
		_main.settings.question_label.get_theme_stylebox(&"normal"),
		_main.diamonds_label.get_parent().get_parent().get_theme_stylebox(&"panel"),
		_main.percent_label.get_parent().get_theme_stylebox(&"panel"),
	]
	for box: StyleBox in boxes:
		assert_is(box, StyleBoxTexture)
		assert_eq((box as StyleBoxTexture).texture, frames)
	assert_ne(
		(boxes[5] as StyleBoxTexture).region_rect,
		(boxes[4] as StyleBoxTexture).region_rect,
		"starting over is a red button"
	)
	for page: Menus.Page in _main.menus.bar_buttons:
		var icon: AtlasTexture = _main.menus.bar_buttons[page].icon as AtlasTexture
		assert_eq(icon.atlas, PixelArt.texture(PixelArt.ICONS))
	assert_not_null(_main.settings.settings_button.icon, "a cog")


func test_the_open_menus_button_is_framed_in_yellow() -> void:
	var tree: Button = _main.menus.bar_buttons[Menus.Page.TREE]
	assert_eq(MenuStyle.look_of(tree), &"button")
	_main.menus.open(Menus.Page.TREE)
	assert_eq(MenuStyle.look_of(tree), &"on")
	assert_eq(MenuStyle.look_of(_main.menus.bar_buttons[Menus.Page.CREW]), &"button")
	_main.menus.close()
	assert_eq(MenuStyle.look_of(tree), &"button")


func test_a_buy_button_is_green_when_it_can_be_paid() -> void:
	_main.menus.open(Menus.Page.CREW)
	var hauler: Card = _main.menus.crew_cards[&"hauler"]
	_main.stock.diamonds = 0
	_main.menus.refresh()
	assert_true(hauler.buy_button.disabled)
	assert_eq(MenuStyle.look_of(hauler.buy_button), &"button")
	_main.stock.diamonds = RICH
	_main.menus.refresh()
	assert_false(hauler.buy_button.disabled)
	assert_eq(MenuStyle.look_of(hauler.buy_button), &"go")


func test_each_card_shows_its_kind_in_pixel_art_and_locked_ones_as_silhouettes() -> void:
	var sheets: Dictionary[StringName, String] = {
		&"smasher": PixelArt.RACCOONS,
		&"hauler": PixelArt.RACCOONS,
		&"big_gremlin": PixelArt.BEAR,
		&"golem": PixelArt.GOLEM,
		&"cart": PixelArt.CART,
		&"truck": PixelArt.TRUCK,
		&"catapult": PixelArt.CATAPULT,
		&"digger": PixelArt.DIGGER,
	}
	var cards: Dictionary[StringName, Card] = _main.menus.crew_cards.merged(
		_main.menus.machines_page.cards
	)
	_main.menus.open(Menus.Page.CREW)
	_main.menus.open(Menus.Page.MACHINES)
	for kind: StringName in sheets:
		var picture: Picture = cards[kind].picture
		var paths: Array[String] = []
		for part: Node in picture.stage.get_children():
			paths.append((part as Sprite2D).texture.resource_path)
		assert_has(paths, sheets[kind], "%s shows its own picture" % kind)
		assert_eq(picture.stage.scale, Vector2.ONE * picture.pixel_scale, "whole pixels")
		var box: Rect2 = picture.drawn_box()
		var shown: Vector2 = box.size * picture.pixel_scale
		var room: Vector2 = picture.custom_minimum_size
		assert_true(shown.x <= room.x and shown.y <= room.y, "%s fits" % kind)
		var fills: Vector2 = shown / room
		assert_gt(maxf(fills.x, fills.y), 0.6, "%s is not tiny: %s" % [kind, shown])
	assert_null(cards[&"smasher"].picture.stage.material, "the first kinds are in colour")
	assert_not_null(cards[&"big_gremlin"].picture.stage.material, "the bear waits for era 2")
	assert_not_null(cards[&"truck"].picture.stage.material)


func test_money_and_diamonds_per_second_sit_top_left_and_statues_once_there_are_some() -> void:
	_main.stock.diamonds = 12_480
	for second: int in 10:
		_main.income.add(4)
		_main.income.tick(1.0)
	_main._show_counts()
	assert_eq(_main.diamonds_label.text, "12K")
	assert_almost_eq(_main.income.rate(), 4.0, 0.2)
	assert_eq(_main.rate_label.text, Income.rate_words(_main.income.rate()))
	var corner: Rect2 = Rect2(Vector2.ZERO, Main.SCREEN / 3.0)
	assert_true(corner.encloses(_main.diamonds_label.get_global_rect()), "top left")
	assert_false(_main.statues_panel.visible, "no statues yet")
	_main.upgrades.statues.add(&"shoe")
	_main._show_counts()
	assert_true(_main.statues_panel.is_visible_in_tree())
	assert_eq(_main.statues_label.text, "Statues 1 / %d" % Main.FINDS.order.size())


func test_diamonds_float_up_from_the_press_as_one_number_per_burst() -> void:
	var camp: Camp = _main.camp
	assert_eq(camp.gains.size(), 0)
	_main._on_delivered([&"sock", &"book"] as Array[StringName])
	var first: int = _main.stock.diamonds
	assert_eq(camp.gains.size(), 1)
	assert_eq(camp.gains[0].worth, first)
	_main._on_delivered([&"car"] as Array[StringName])
	assert_eq(camp.gains.size(), 1, "a load right after adds to the same number")
	assert_eq(camp.gains[0].worth, _main.stock.diamonds)
	var start: Vector2 = camp.gain_at(camp.gains[0])
	assert_lt(start.y, -camp.press_width(), "over the press")
	await wait_seconds(Camp.GAIN_MERGE + 0.1)
	assert_lt(camp.gain_at(camp.gains[0]).y, start.y, "it rises")
	_main._on_delivered([&"sock"] as Array[StringName])
	assert_eq(camp.gains.size(), 2, "a later load gets its own number")
	await wait_seconds(Camp.GAIN_SECONDS + 0.2)
	assert_eq(camp.gains.size(), 0, "and they are gone again")
