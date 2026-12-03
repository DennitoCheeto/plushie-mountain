class_name MenuStyle
extends RefCounted
## The look shared by the menus: dark rounded plates, light text, a colour per skill tree branch.

const INK: Color = Color("#eae4ff")
const GREY: Color = Color("#8c86a8")
const DARK: Color = Color("#0b0a1d")
const PLATE: Color = Color(0.05, 0.04, 0.11, 0.92)
const BUTTON: Color = Color(0.08, 0.2, 0.2, 0.95)
const BUTTON_OFF: Color = Color(0.1, 0.09, 0.17, 0.9)
const TEXT_SIZE: int = 19
## The colour of each skill tree branch (spec 04 §6).
const BRANCH_COLOURS: Dictionary[StringName, Color] = {
	&"start": Color("#fff6e0"),
	&"base": Color("#ffe2b8"),
	&"smash": Color("#38f2c8"),
	&"haul": Color("#ffa24a"),
	&"crew": Color("#b27cff"),
	&"you": Color("#ffd23f"),
}


static func plate(color: Color, radius: int = 12, margin: int = 14) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = margin * 0.6
	box.content_margin_bottom = margin * 0.6
	return box


static func button(text: String, color: Color = BUTTON) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_size_override("font_size", TEXT_SIZE)
	made.add_theme_color_override("font_color", INK)
	made.add_theme_color_override("font_hover_color", Color.WHITE)
	made.add_theme_color_override("font_pressed_color", Color.WHITE)
	made.add_theme_color_override("font_disabled_color", GREY)
	tint(made, color)
	made.add_theme_stylebox_override("disabled", plate(BUTTON_OFF))
	return made


## Gives a button a new colour.
static func tint(made: Button, color: Color) -> void:
	made.add_theme_stylebox_override("normal", plate(color))
	made.add_theme_stylebox_override("hover", plate(color.lightened(0.15)))
	made.add_theme_stylebox_override("pressed", plate(color.lightened(0.3)))


static func label(text: String, size: int = TEXT_SIZE, color: Color = INK) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made
