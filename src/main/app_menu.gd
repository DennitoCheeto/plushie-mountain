class_name AppMenu
extends CanvasLayer
## The game around the game (spec 09 §6, §7): the title screen, the "Menu" button, the game menu with
## its options, and what the options do. Esc and F11 come here from `Main`.

const HOME_GAP: float = 16.0
## This far below the ground, the middle of the view is down in the pit.
const PIT_DEPTH: float = 120.0
## The last era with tunes of its own.
const LAST_TUNED_ERA: int = 3

var main: Main
var options: Options
var menu: GameMenu
var menu_button: Button
## The house: back to the base, and again back to where you were (spec 09 §5).
var home_button: Button
var title: TitleScreen
var music: Music
## What "Quit" does after saving (a test sets its own).
var quit: Callable
## There is a game to continue.
var has_game: bool = false
## Where the player looked before the title screen moved the view.
var _view: Dictionary = {}


func _init(new_main: Main, saved: Dictionary) -> void:
	main = new_main
	layer = 2
	has_game = not saved.is_empty()
	options = Options.new(main.options_path)
	if not options.read():
		options.take_from_save(saved)
		options.write()


func _ready() -> void:
	quit = get_tree().quit
	menu_button = MenuStyle.button("Menu")
	menu_button.icon = MenuStyle.icon(&"settings")
	MenuStyle.dress(menu_button)
	menu_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	menu_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu_button.offset_left = -Hud.MARGIN.x
	menu_button.offset_right = -Hud.MARGIN.x
	menu_button.offset_top = -Hud.MARGIN.y
	menu_button.offset_bottom = -Hud.MARGIN.y
	menu_button.pressed.connect(open)
	main.hud.add_child(menu_button)
	_add_home_button()
	music = Music.new()
	add_child(music)
	title = TitleScreen.new()
	title.visible = false
	add_child(title)
	title.continue_asked.connect(leave_title)
	title.new_game_asked.connect(_new_game)
	title.options_asked.connect(_from_title.bind(GameMenu.Page.OPTIONS))
	title.quit_asked.connect(_quit_from_title)
	menu = GameMenu.new(options)
	add_child(menu)
	menu.quit_asked.connect(save_and_quit)
	menu.title_asked.connect(go_to_title)
	menu.visibility_changed.connect(func() -> void: title.buttons.visible = not menu.visible)
	menu.start_over_asked.connect(main.start_over)
	menu.changed.connect(_on_changed)
	menu.previewed.connect(func() -> void: main.sounds.bump(ThingKind.Stuff.METAL, 0.8))
	apply()
	# Only the game itself changes the window; a test keeps its own.
	if options.fullscreen and get_tree().current_scene == main:
		_show_fullscreen()


## Left of the "Menu" button.
func _add_home_button() -> void:
	home_button = MenuStyle.button("Home (H)")
	home_button.icon = MenuStyle.icon(&"home")
	MenuStyle.dress(home_button)
	home_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	home_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	home_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var right: float = Hud.MARGIN.x + menu_button.get_combined_minimum_size().x + HOME_GAP
	home_button.offset_left = -right
	home_button.offset_right = -right
	home_button.offset_top = -Hud.MARGIN.y
	home_button.offset_bottom = -Hud.MARGIN.y
	home_button.pressed.connect(main.home.toggle)
	main.hud.add_child(home_button)


## The music follows the player. Under the game menu it goes on as it was.
func _process(_delta: float) -> void:
	if not menu.is_open() or title.visible:
		music.go(music_place())


## Where the player is, as far as the music is concerned.
func music_place() -> StringName:
	if title.visible:
		return &"title"
	if main.menus.is_open():
		return &"tree"
	# From far out the whole world is in view: that is not being down there.
	var near: bool = main.camera.zoom.x >= main.pixels.zoom_of(HomeView.LEAST_PIXELS) * 0.999
	if near and main.camera.position.y > Main.RULES.ground_y + PIT_DEPTH:
		return &"pit"
	return StringName("era_%d" % mini(main.upgrades.tree.era(), LAST_TUNED_ERA))


func open() -> void:
	menu.from_title = false
	menu.go(GameMenu.Page.MAIN)


## The title screen or the game menu is up: the game behind takes no clicks.
func is_open() -> bool:
	return title.visible or menu.is_open()


## Esc: out of the game menu's pages, then out of an open menu, and with none open into the game
## menu. It never quits.
func escape() -> void:
	if menu.is_open():
		menu.back()
	elif title.visible:
		return
	elif main.menus.is_open():
		main.menus.close()
	else:
		open()


## Shows the title screen over the game, which looks at the foot of the mountain meanwhile.
func show_title() -> void:
	_view = view_to_save()
	main.menus.close()
	menu.go(GameMenu.Page.CLOSED)
	title.offer_continue(has_game)
	title.visible = true
	main.hud.visible = false
	main.zoom_to(main.pixels.nearest(main.bounds.closest))
	main.look_at_point(Main.SCREEN / 2.0)


func leave_title() -> void:
	title.visible = false
	main.hud.visible = true
	has_game = true
	main.zoom_to(main.pixels.nearest(_view["zoom"]))
	main.look_at_point(_view["centre"])


## From the game menu: the game is saved on the way.
func go_to_title() -> void:
	main.save()
	has_game = true
	show_title()


## Where the player looks, for the save: the title screen's own view is not theirs.
func view_to_save() -> Dictionary:
	if title != null and title.visible:
		return _view
	return {"centre": main.camera.position, "zoom": main.camera.zoom.x}


## A new game that has not been left the title screen yet is not worth a save.
func holds_back_saving() -> bool:
	return title.visible and not has_game


func _new_game() -> void:
	if has_game:
		_from_title(GameMenu.Page.ASKING)
	else:
		leave_title()


func _from_title(page: GameMenu.Page) -> void:
	menu.from_title = true
	menu.go(page)


func _quit_from_title() -> void:
	if not holds_back_saving():
		main.save()
	quit.call()


func toggle_fullscreen() -> void:
	options.fullscreen = not options.fullscreen
	menu.show_options()
	options.write()
	_show_fullscreen()


func save_and_quit() -> void:
	main.save()
	quit.call()


## Hands every option to the part of the game it is about.
func apply() -> void:
	main.shake.strength = options.shake
	main.mascot.set_on(options.foreman)
	main.sounds.volume = options.sound_volume
	music.volume = options.music_volume
	main.hud.help_label.visible = options.keys_line


func _on_changed() -> void:
	var fullscreen: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	apply()
	options.write()
	if options.fullscreen != fullscreen and get_tree().current_scene == main:
		_show_fullscreen()


func _show_fullscreen() -> void:
	DisplayServer.window_set_mode(
		(
			DisplayServer.WINDOW_MODE_FULLSCREEN
			if options.fullscreen
			else DisplayServer.WINDOW_MODE_WINDOWED
		)
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and options != null:
		AudioServer.set_bus_mute(0, options.mute_in_background)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, false)
