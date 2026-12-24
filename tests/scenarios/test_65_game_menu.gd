extends GutTest
## Spec 09 §6, §7 (#203): the game menu and the options. Esc never quits at once; the options are
## kept in their own file and take over an old save's shake and Foreman switch.

const MAIN: PackedScene = preload("res://src/main/main.tscn")
const PATH: String = "user://test_65_game_menu.dat"
const OPTIONS: String = "user://test_65_game_menu.cfg"

var _main: Main
var _quits: Array[int] = [0]


func before_each() -> void:
	_erase()
	_quits = [0]
	_main = _start()
	await wait_physics_frames(2)


func after_all() -> void:
	_erase()


func test_esc_opens_the_menu_and_never_quits() -> void:
	var menu: GameMenu = _main.app.menu
	assert_false(menu.visible)
	_esc()
	assert_eq(menu.page, GameMenu.Page.MAIN)
	assert_true(menu.continue_button.is_visible_in_tree())
	_esc()
	assert_false(menu.visible, "again: back to the game")
	assert_eq(_quits[0], 0)
	assert_false(FileAccess.file_exists(PATH), "and nothing was saved on the way")


func test_esc_closes_an_open_menu_first_and_steps_back_out_of_options() -> void:
	var menu: GameMenu = _main.app.menu
	_main.menus.open(Menus.Page.CREW)
	_esc()
	assert_false(_main.menus.is_open())
	assert_false(menu.visible)
	_esc()
	menu.options_button.pressed.emit()
	assert_true(menu.sound_slider.is_visible_in_tree())
	_esc()
	assert_eq(menu.page, GameMenu.Page.MAIN)


func test_behind_the_menu_nothing_opens_or_zooms() -> void:
	_main.app.menu_button.pressed.emit()
	var zoom: float = _main.camera.zoom.x
	_key(KEY_C)
	assert_false(_main.menus.is_open())
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	_main._unhandled_input(wheel)
	await wait_seconds(0.3)
	assert_eq(_main.camera.zoom.x, zoom)
	_main.app.menu.continue_button.pressed.emit()
	assert_false(_main.app.menu.visible)


func test_quit_saves_first() -> void:
	_main.stock.diamonds = 1234
	_esc()
	_main.app.menu.quit_button.pressed.emit()
	assert_eq(_quits[0], 1)
	assert_eq(SaveFile.read(PATH)["stock"]["diamonds"], 1234)


func test_options_change_the_game_and_survive_starting_over() -> void:
	var menu: GameMenu = _main.app.menu
	_esc()
	menu.options_button.pressed.emit()
	menu.sound_slider.value = 0.5
	menu.shake_slider.value = 0.25
	menu.foreman_button.pressed.emit()
	menu.keys_button.pressed.emit()
	menu.mute_button.pressed.emit()
	assert_eq(_main.sounds.volume, 0.5)
	assert_eq(_main.shake.strength, 0.25)
	assert_false(_main.mascot.talk.on)
	assert_false(_main.hud.help_label.visible)
	assert_eq(menu.sound_label.text, "50%")
	assert_eq(menu.keys_button.text, "Keys line: off")
	_main.start_over()
	_main.free()
	var again: Main = _start()
	assert_eq(again.sounds.volume, 0.5)
	assert_eq(again.shake.strength, 0.25)
	assert_false(again.mascot.talk.on)
	assert_false(again.hud.help_label.visible)
	assert_true(again.app.options.mute_in_background)
	assert_eq(again.app.menu.sound_slider.value, 0.5)


func test_an_old_saves_shake_and_foreman_move_to_the_options() -> void:
	var data: Dictionary = _main.save_data()
	data["settings"] = {"strength": 0.5}
	data["foreman"] = {"on": false, "said": PackedStringArray()}
	_main.free()
	_erase()
	assert_true(SaveFile.write(PATH, data))
	var loaded: Main = _start()
	assert_eq(loaded.shake.strength, 0.5)
	assert_false(loaded.mascot.talk.on)
	var kept: Options = Options.new(OPTIONS)
	assert_true(kept.read(), "written at once")
	assert_eq(kept.shake, 0.5)
	assert_false(kept.foreman)


func _start() -> Main:
	var main: Main = MAIN.instantiate()
	main.save_path = PATH
	main.options_path = OPTIONS
	add_child_autofree(main)
	main.app.quit = func() -> void: _quits[0] += 1
	return main


func _erase() -> void:
	SaveFile.erase(PATH)
	DirAccess.remove_absolute(OPTIONS)


func _esc() -> void:
	_key(KEY_ESCAPE)


func _key(code: Key) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	_main._unhandled_input(key)
