class_name NextLine
extends PanelContainer
## The "Next" line under the counter (spec 06 §7): the next big step of the skill tree or the
## machines, what it costs and how long until it can be paid, and what it opens. Clicking it opens
## the menu there.

## The line was clicked.
signal clicked

## How far below the counter it sits.
const GAP: float = 8.0

var name_label: Label
var price_label: Label
var words_label: Label


func _init() -> void:
	MenuStyle.dress(self)
	add_theme_stylebox_override("panel", MenuStyle.frame(&"panel", Vector2(16, 6)))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	name_label = MenuStyle.label("")
	row.add_child(name_label)
	var gem: TextureRect = MenuStyle.icon_rect(&"diamond")
	row.add_child(gem)
	price_label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.DIAMOND)
	row.add_child(price_label)
	words_label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	row.add_child(words_label)


## "Next: The garage  ◆ 600 (in 40 s): opens bears, the lift and belts", centred under `counter`.
func show_step(title: String, price: int, wait: String, words: String, counter: Rect2) -> void:
	name_label.text = "Next: %s" % title
	price_label.text = Short.number(price)
	words_label.text = "(%s)%s" % [wait, "" if words.is_empty() else ": " + words]
	reset_size()
	position = Vector2(
		roundf(counter.get_center().x - size.x / 2.0), counter.position.y + counter.size.y + GAP
	)
	visible = true


## Everything in the line, as one text (for tests and the clip).
func text() -> String:
	return "%s %s %s" % [name_label.text, price_label.text, words_label.text]


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()
