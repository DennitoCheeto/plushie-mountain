class_name ToolBar
extends HBoxContainer
## Four buttons; the active tool is pressed in and highlighted.

signal picked(tool: Digger.Tool)

const ACTIVE: Color = Color("#ffd36e")
const IDLE: Color = Color("#efe6d6")
const INK: Color = Color("#2f2838")

var buttons: Array[Button] = []


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	for i: int in Digger.NAMES.size():
		var button: Button = Button.new()
		button.text = "%d  %s" % [i + 1, Digger.NAMES[i]]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(170, 64)
		button.add_theme_font_size_override("font_size", 28)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, INK)
		button.add_theme_color_override("font_hover_pressed_color", INK)
		button.add_theme_stylebox_override("normal", _box(IDLE))
		button.add_theme_stylebox_override("hover", _box(IDLE.lightened(0.4)))
		button.add_theme_stylebox_override("pressed", _box(ACTIVE))
		button.add_theme_stylebox_override("hover_pressed", _box(ACTIVE))
		button.pressed.connect(picked.emit.bind(i))
		add_child(button)
		buttons.append(button)
	show_active(Digger.Tool.GRAB)


func show_active(tool: Digger.Tool) -> void:
	for i: int in buttons.size():
		buttons[i].set_pressed_no_signal(i == tool)


func _box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(18)
	box.border_color = color.darkened(0.35)
	box.border_width_bottom = 5
	return box
