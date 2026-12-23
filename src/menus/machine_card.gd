class_name MachineCard
extends Card
## One card in the Machines menu (spec 08 §5): a small picture, the name and the level, what it does
## now, what the next level does, and the button that buys it. A vehicle counts how many there are
## and has a second button for their levels.

const WIDTH: float = 498.0
const NEXT: String = "Next: "

## What the next level does.
var next_label: Label
## The player opened this card by clicking the machine in the yard (or a hint): its frame is gold.
var picked: bool = false:
	set(value):
		if value != picked:
			picked = value
			_show_frame()


## The picture beside the words, the buttons below them.
func _lay_out(kind: StringName) -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	size_flags_vertical = Control.SIZE_FILL
	_show_frame()
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(top)
	picture = Picture.new(kind, Picture.SMALL)
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(picture)
	var words: VBoxContainer = VBoxContainer.new()
	words.add_theme_constant_override("separation", 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	next_label = MenuStyle.label("")
	next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for part: Label in [name_label, count_label, line_label, next_label]:
		words.add_child(part)
	box.add_child(wait_label)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	for button: Button in [buy_button, upgrade_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(button)


## A machine with `level` levels: what it does `now` and what the `next` level does.
func show_level(level: int, now: String, next: String) -> void:
	count_label.text = "Level %d" % level
	line_label.text = now
	next_label.text = "" if next.is_empty() else NEXT + next
	next_label.visible = not next.is_empty()


func show_offer(
	count: String, price: int, can_pay: bool, wait: String, full_text: String, buys: int = 1
) -> void:
	super(count, price, can_pay, wait, full_text, buys)
	wait_label.visible = not wait_label.text.is_empty()


func show_closed(why: String) -> void:
	super(why)
	next_label.visible = false
	wait_label.visible = true


func _show_frame() -> void:
	var look: StringName = &"on" if picked else &"card"
	add_theme_stylebox_override("panel", MenuStyle.frame(look, Vector2(16, 12)))
