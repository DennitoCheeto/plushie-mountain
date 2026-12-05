class_name SettingsCorner
extends VBoxContainer
## A small button with a cog in the corner that opens the settings. "Start over" asks first; only a
## second, clear yes (a red button) really starts over.

## The player said yes to starting over.
signal start_over

enum Step { CLOSED, OPEN, ASKING }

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


func _toggle() -> void:
	_go(Step.OPEN if step == Step.CLOSED else Step.CLOSED)


func _go(next: Step) -> void:
	step = next
	_menu.visible = step == Step.OPEN
	_question.visible = step == Step.ASKING


func _button(text: String, look: StringName, into: Container) -> Button:
	var button: Button = MenuStyle.button(text, look)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	into.add_child(button)
	return button
