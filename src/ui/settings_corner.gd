class_name SettingsCorner
extends VBoxContainer
## A small button in the corner that opens the settings. "Start over" asks first; only a second,
## clear yes really starts over.

## The player said yes to starting over.
signal start_over

enum Step { CLOSED, OPEN, ASKING }

const INK: Color = Color("#eae4ff")
const TEXT_SIZE: int = 19
const QUESTION: String = (
	"Start over from the very beginning?\n"
	+ "The mountain, the diamonds and the crew are lost for good."
)

var step: Step = Step.CLOSED
var settings_button: Button
var start_over_button: Button
var yes_button: Button
var no_button: Button
var question_label: Label

var _menu: VBoxContainer = VBoxContainer.new()
var _question: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 8)
	_question.add_theme_constant_override("separation", 8)
	question_label = Label.new()
	question_label.text = QUESTION
	question_label.add_theme_font_size_override("font_size", TEXT_SIZE)
	question_label.add_theme_color_override("font_color", INK)
	question_label.add_theme_stylebox_override("normal", _plate(Color(0.05, 0.04, 0.11, 0.92)))
	_question.add_child(question_label)
	var answers: HBoxContainer = HBoxContainer.new()
	answers.add_theme_constant_override("separation", 8)
	yes_button = _button("Yes, start over", Color(0.45, 0.1, 0.16, 0.95), answers)
	no_button = _button("No, keep playing", Color(0.08, 0.2, 0.2, 0.9), answers)
	_question.add_child(answers)
	add_child(_question)
	start_over_button = _button("Start over...", Color(0.08, 0.2, 0.2, 0.9), _menu)
	add_child(_menu)
	settings_button = _button("Settings", Color(0.05, 0.04, 0.11, 0.85), self)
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


func _toggle() -> void:
	_go(Step.OPEN if step == Step.CLOSED else Step.CLOSED)


func _go(next: Step) -> void:
	step = next
	_menu.visible = step == Step.OPEN
	_question.visible = step == Step.ASKING


func _button(text: String, color: Color, into: Container) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _plate(color))
	button.add_theme_stylebox_override("hover", _plate(color.lightened(0.15)))
	button.add_theme_stylebox_override("pressed", _plate(color.lightened(0.3)))
	into.add_child(button)
	return button


func _plate(color: Color) -> StyleBoxFlat:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = color
	plate.set_corner_radius_all(12)
	plate.content_margin_left = 14
	plate.content_margin_right = 14
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	return plate
