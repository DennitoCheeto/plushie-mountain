class_name SettingsCorner
extends VBoxContainer
## A small button with a cog in the corner that opens the settings: how much the screen shakes (a
## slider from off to full, spec 07 choice 4A), the Foreman on or off (spec 07 §9) and "Start over",
## which asks first; only a second, clear yes (a red button) really starts over.

## The player said yes to starting over.
signal start_over
## The player moved the shake slider: 0 never shakes, 1 shakes fully.
signal shake_changed(strength: float)
## The player switched the Foreman on or off.
signal foreman_changed(on: bool)

enum Step { CLOSED, OPEN, ASKING }

const QUESTION: String = (
	"Start over from the very beginning?\n"
	+ "The mountain, the diamonds and the crew are lost for good."
)

const FOREMAN_ON: String = "Foreman: on"
const FOREMAN_OFF: String = "Foreman: off"

## The shake slider: steps of a quarter from off to full, and how big it and its parts are.
const SHAKE_STEP: float = 0.25
const SLIDER_WIDTH: float = 220.0
const SLIDER_HEIGHT: float = 12.0
const HANDLE_SIZE: int = 24
const LABEL_WIDTH: float = 60.0

var step: Step = Step.CLOSED
var settings_button: Button
var start_over_button: Button
var yes_button: Button
var no_button: Button
var question_label: Label
var shake_slider: HSlider
var shake_label: Label
var foreman_button: Button
## Whether the switch shows the Foreman on.
var foreman_on: bool = true

var _menu: VBoxContainer = VBoxContainer.new()
var _question: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	MenuStyle.dress(self)
	add_theme_constant_override("separation", 8)
	_question.add_theme_constant_override("separation", 8)
	question_label = MenuStyle.label(QUESTION)
	question_label.add_theme_stylebox_override("normal", MenuStyle.frame(&"panel"))
	_question.add_child(question_label)
	var answers: HBoxContainer = HBoxContainer.new()
	answers.add_theme_constant_override("separation", 8)
	yes_button = _button("Yes, start over", &"danger", answers)
	no_button = _button("No, keep playing", &"button", answers)
	_question.add_child(answers)
	add_child(_question)
	_menu.add_child(_shake_row())
	foreman_button = _button("", &"button", _menu)
	foreman_button.pressed.connect(_switch_foreman)
	show_foreman(true)
	start_over_button = _button("Start over...", &"button", _menu)
	add_child(_menu)
	settings_button = _button("Settings", &"button", self)
	settings_button.icon = MenuStyle.icon(&"settings")
	settings_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	settings_button.pressed.connect(_toggle)
	start_over_button.pressed.connect(_go.bind(Step.ASKING))
	no_button.pressed.connect(_go.bind(Step.CLOSED))
	yes_button.pressed.connect(
		func() -> void:
			_go(Step.CLOSED)
			start_over.emit()
	)
	for box: Control in [_menu, _question, answers]:
		box.size_flags_horizontal = Control.SIZE_SHRINK_END
	question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Only the buttons catch the mouse; the empty corner around them leaves the mountain clickable.
	for box: Control in [self, _menu, _question, answers, question_label]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_go(Step.CLOSED)


## Pins it to the bottom right corner of its parent, `margin` in from the edges; it grows up and to
## the left when it opens.
func pin_bottom_right(margin: float) -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -margin
	offset_right = -margin
	offset_top = -margin * 0.8
	offset_bottom = -margin * 0.8


## Shows the shake strength the game has (from the save) without telling anyone it changed.
func show_shake(strength: float) -> void:
	shake_slider.set_value_no_signal(strength)
	shake_label.text = shake_words(strength)


## Shows whether the Foreman is on, without telling anyone it changed.
func show_foreman(on: bool) -> void:
	foreman_button.text = FOREMAN_ON if on else FOREMAN_OFF
	foreman_on = on


func _switch_foreman() -> void:
	show_foreman(not foreman_on)
	foreman_changed.emit(foreman_on)


## How the slider's value reads next to it.
static func shake_words(strength: float) -> String:
	if strength <= 0.0:
		return "Off"
	if strength >= 1.0:
		return "Full"
	return "%d%%" % roundi(strength * 100.0)


## Switches the game's window between fullscreen and a window.
static func toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func _toggle() -> void:
	_go(Step.OPEN if step == Step.CLOSED else Step.CLOSED)


func _go(next: Step) -> void:
	step = next
	_menu.visible = step == Step.OPEN
	_question.visible = step == Step.ASKING


## "Screen shake", the slider in pixel squares (a dark groove, gold up to the handle), and its value.
func _shake_row() -> PanelContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(MenuStyle.label("Screen shake"))
	shake_slider = HSlider.new()
	shake_slider.min_value = 0.0
	shake_slider.max_value = 1.0
	shake_slider.step = SHAKE_STEP
	shake_slider.value = 1.0
	shake_slider.focus_mode = Control.FOCUS_NONE
	shake_slider.custom_minimum_size = Vector2(SLIDER_WIDTH, 0.0)
	shake_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shake_slider.add_theme_stylebox_override("slider", _box(MenuStyle.DARK, Color("#3a4466")))
	var filled: StyleBoxFlat = _box(MenuStyle.GOLD, MenuStyle.DARK)
	shake_slider.add_theme_stylebox_override("grabber_area", filled)
	shake_slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	var handle: ImageTexture = _handle()
	for look: String in ["grabber", "grabber_highlight"]:
		shake_slider.add_theme_icon_override(look, handle)
	shake_slider.value_changed.connect(
		func(value: float) -> void:
			shake_label.text = shake_words(value)
			shake_changed.emit(value)
	)
	row.add_child(shake_slider)
	shake_label = MenuStyle.label(shake_words(1.0))
	shake_label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	row.add_child(shake_label)
	var box: PanelContainer = MenuStyle.panel(row)
	box.size_flags_horizontal = Control.SIZE_SHRINK_END
	return box


## A flat box of square pixels: `fill` inside a 3-pixel `edge`, `SLIDER_HEIGHT` tall.
static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = fill
	made.border_color = edge
	made.set_border_width_all(3)
	made.anti_aliasing = false
	made.content_margin_top = SLIDER_HEIGHT / 2.0
	made.content_margin_bottom = SLIDER_HEIGHT / 2.0
	return made


## The slider's handle: a light square with a dark edge, on whole pixels.
static func _handle() -> ImageTexture:
	var side: int = HANDLE_SIZE
	var picture: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	picture.fill(MenuStyle.DARK)
	picture.fill_rect(Rect2i(3, 3, side - 6, side - 6), MenuStyle.INK)
	return ImageTexture.create_from_image(picture)


func _button(text: String, look: StringName, into: Container) -> Button:
	var button: Button = MenuStyle.button(text, look)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	into.add_child(button)
	return button
