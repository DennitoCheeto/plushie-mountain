class_name TitleScreen
extends Control
## The title screen (spec 09 §6, choice 4A): the name and four scrap metal buttons over the real
## game, without its numbers and buttons. It only shows and reports; `AppMenu` does what is asked.

signal continue_asked
signal new_game_asked
signal options_asked
signal quit_asked

const NAME: String = "JUNKPAW MOUNTAIN"
const NAME_SIZE: int = PixelFont.HEIGHT * 11
const NAME_OUTLINE: int = 24
const NAME_TOP: float = 110.0
const BUTTONS_TOP: float = 340.0
const BUTTON_SIZE: Vector2 = Vector2(420, 84)

var name_label: Label
var continue_button: Button
var new_game_button: Button
var options_button: Button
var quit_button: Button
var buttons: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	MenuStyle.dress(self)
	# The game behind it cannot be clicked.
	mouse_filter = Control.MOUSE_FILTER_STOP
	name_label = MenuStyle.label(NAME, NAME_SIZE, MenuStyle.GOLD)
	name_label.add_theme_color_override("font_outline_color", MenuStyle.DARK)
	name_label.add_theme_constant_override("outline_size", NAME_OUTLINE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.size = Vector2(Main.SCREEN.x, NAME_SIZE)
	name_label.position = Vector2(0.0, NAME_TOP)
	add_child(name_label)
	buttons.add_theme_constant_override("separation", 22)
	buttons.position = Vector2((Main.SCREEN.x - BUTTON_SIZE.x) / 2.0, BUTTONS_TOP)
	add_child(buttons)
	continue_button = _button("Continue", continue_asked)
	new_game_button = _button("New game", new_game_asked)
	options_button = _button("Options", options_asked)
	quit_button = _button("Quit", quit_asked)
	offer_continue(false)


## With a saved game "Continue" is there and is the main button; without one "New game" is.
func offer_continue(saved: bool) -> void:
	continue_button.visible = saved
	MenuStyle.tint(continue_button, &"plate_go")
	MenuStyle.tint(new_game_button, &"plate" if saved else &"plate_go")


func _button(text: String, asked: Signal) -> Button:
	var made: Button = MenuStyle.button(text, &"plate")
	made.custom_minimum_size = BUTTON_SIZE
	made.add_theme_font_size_override("font_size", MenuStyle.BIG_SIZE)
	made.pressed.connect(asked.emit)
	buttons.add_child(made)
	return made
