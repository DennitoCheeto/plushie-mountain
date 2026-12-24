class_name AppMenu
extends CanvasLayer
## The game around the game (spec 09 §6, §7): the "Menu" button, the game menu with its options, and
## what the options do. Esc and F11 come here from `Main`.

var main: Main
var options: Options
var menu: GameMenu
var menu_button: Button
## What "Quit" does after saving (a test sets its own).
var quit: Callable


func _init(new_main: Main, saved: Dictionary) -> void:
	main = new_main
	layer = 2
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
	menu = GameMenu.new(options)
	add_child(menu)
	menu.quit_asked.connect(save_and_quit)
	menu.start_over_asked.connect(main.start_over)
	menu.changed.connect(_on_changed)
	menu.previewed.connect(func() -> void: main.sounds.bump(ThingKind.Stuff.METAL, 0.8))
	apply()
	# Only the game itself changes the window; a test keeps its own.
	if options.fullscreen and get_tree().current_scene == main:
		_show_fullscreen()


func open() -> void:
	menu.go(GameMenu.Page.MAIN)


func is_open() -> bool:
	return menu.is_open()


## Esc: out of the game menu's pages, then out of an open menu, and with none open into the game
## menu. It never quits.
func escape() -> void:
	if menu.is_open():
		menu.back()
	elif main.menus.is_open():
		main.menus.close()
	else:
		open()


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
