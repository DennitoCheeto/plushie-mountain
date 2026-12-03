class_name Card
extends PanelContainer
## One card in the Crew or Vehicles menu: a picture, the name, one line on what it does, how many
## there are, and a button that buys the next one. Locked cards are dark and say which era opens
## them.

## The buy button was pressed.
signal chosen

var picture: Picture
var name_label: Label
var line_label: Label
var count_label: Label
var buy_button: Button
var wait_label: Label


func _init(kind: StringName, title: String, line: String) -> void:
	custom_minimum_size = Vector2(320, 0)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_theme_stylebox_override("panel", MenuStyle.plate(Color(0.09, 0.08, 0.18, 0.95), 16, 16))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	picture = Picture.new(kind)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	name_label = MenuStyle.label(title, 26)
	box.add_child(name_label)
	line_label = MenuStyle.label(line, 17, MenuStyle.GREY)
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.custom_minimum_size = Vector2(288, 48)
	box.add_child(line_label)
	count_label = MenuStyle.label("", 19)
	box.add_child(count_label)
	buy_button = MenuStyle.button("")
	buy_button.pressed.connect(func() -> void: chosen.emit())
	box.add_child(buy_button)
	wait_label = MenuStyle.label("", 17, MenuStyle.GREY)
	box.add_child(wait_label)


## A dark silhouette with the era that opens it.
func show_locked(era: int) -> void:
	picture.lit = false
	name_label.modulate = Color(1, 1, 1, 0.5)
	count_label.text = ""
	buy_button.visible = false
	wait_label.text = "Opens in era %d: %s" % [era, SkillTree.ERA_NAMES[era]]


## What it costs now and how long until it can be paid. `price` -1: nothing more to buy, with
## `full_text` saying why.
func show_offer(count: String, price: int, can_pay: bool, wait: String, full_text: String) -> void:
	picture.lit = true
	name_label.modulate = Color.WHITE
	count_label.text = count
	buy_button.visible = true
	if price < 0:
		buy_button.text = full_text
		buy_button.disabled = true
		wait_label.text = ""
		return
	buy_button.text = "Buy  ·  %s diamonds" % Short.number(price)
	buy_button.disabled = not can_pay
	wait_label.text = "" if can_pay else wait
