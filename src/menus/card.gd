class_name Card
extends PanelContainer
## One card in the Crew menu: a picture, the name, one line on what it does, how many there are, and a
## button that buys the next one. The Machines menu's cards (`MachineCard`) are laid out wider, and
## a vehicle has a second button for the next level of every vehicle of its kind. Locked cards are
## dark and say what opens them. A button that can be paid for now is green.

## The buy button was pressed.
signal chosen
## The level button was pressed.
signal upgraded
## The send-away button was pressed (crew cards, spec 07 §10).
signal sent_away

## The tip of a hint's arrow: this far above the buy button and from its right end.
const ARROW_AT: Vector2 = Vector2(34.0, 8.0)

var picture: Picture
var name_label: Label
var line_label: Label
var count_label: Label
var buy_button: Button
var upgrade_button: Button
var away_button: Button
var wait_label: Label
## A hint points at this card: a still arrow points down at its buy button while the next one can
## be paid for (spec 08 §7; nothing flashes).
var pointed: bool = false
var arrow: Control = Control.new()


func _init(kind: StringName, title: String, line: String) -> void:
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	name_label = MenuStyle.label(title, MenuStyle.BIG_SIZE)
	line_label = MenuStyle.label(line, MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	count_label = MenuStyle.label("")
	buy_button = MenuStyle.button("")
	buy_button.pressed.connect(func() -> void: chosen.emit())
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.visible = false
	arrow.draw.connect(func() -> void: MenuStyle.draw_arrow(arrow, Vector2.ZERO, true))
	buy_button.add_child(arrow)
	upgrade_button = MenuStyle.button("")
	upgrade_button.pressed.connect(func() -> void: upgraded.emit())
	upgrade_button.visible = false
	away_button = MenuStyle.button("")
	away_button.pressed.connect(func() -> void: sent_away.emit())
	away_button.visible = false
	wait_label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	_lay_out(kind)


## Puts the parts on the card: here all under each other, below a big picture.
func _lay_out(kind: StringName) -> void:
	custom_minimum_size = Vector2(320, 0)
	add_theme_stylebox_override("panel", MenuStyle.frame(&"card", Vector2(18, 16)))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	picture = Picture.new(kind)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line_label.custom_minimum_size = Vector2(288, 66)
	var parts: Array[Control] = [
		picture, name_label, line_label, count_label, buy_button, upgrade_button, away_button
	]
	for part: Control in parts + ([wait_label] as Array[Control]):
		box.add_child(part)


## A dark silhouette with the era that opens it.
func show_locked(era: int, era_name: String) -> void:
	show_closed("Opens in era %d: %s" % [era, era_name])


## A dark silhouette with what opens it.
func show_closed(why: String) -> void:
	picture.lit = false
	name_label.modulate = Color(1, 1, 1, 0.5)
	count_label.text = ""
	buy_button.visible = false
	upgrade_button.visible = false
	away_button.visible = false
	wait_label.text = why


## What it costs now and how long until it can be paid. `price` -1: nothing more to buy, with
## `full_text` saying why.
func show_offer(
	count: String, price: int, can_pay: bool, wait: String, full_text: String, buys: int = 1
) -> void:
	picture.lit = true
	name_label.modulate = Color.WHITE
	count_label.text = count
	buy_button.visible = true
	if price < 0:
		buy_button.text = full_text
		buy_button.disabled = true
		wait_label.text = ""
		return
	var many: String = "" if buys == 1 else " %d" % buys
	buy_button.text = "Buy%s · %s diamonds" % [many, Short.number(price)]
	_can_pay(buy_button, can_pay)
	wait_label.text = "" if can_pay else wait


## The next level of every vehicle of this kind ("Bigger bed"); an empty `title` hides the button,
## and `price` -1 says every level is bought.
func show_upgrade(title: String, price: int, can_pay: bool) -> void:
	upgrade_button.visible = not title.is_empty() or price < 0
	if price < 0:
		upgrade_button.text = "Every level bought"
		upgrade_button.disabled = true
		return
	upgrade_button.text = "%s · %s diamonds" % [title, Short.number(price)]
	_can_pay(upgrade_button, can_pay)


## The send-away button of a crew card: one goes and `back` diamonds come back; -1: nobody can
## be sent away (none hired, or only the first one, who stays).
func show_away(back: int) -> void:
	away_button.visible = true
	away_button.disabled = back < 0
	var text: String = "- Send one away"
	if back >= 0:
		text += " · +%s" % Short.number(back)
	away_button.text = text


## A button that can be paid for now is green; one that can't is greyed out.
func _can_pay(button: Button, can_pay: bool) -> void:
	button.disabled = not can_pay
	var look: StringName = &"go" if can_pay else &"button"
	if MenuStyle.look_of(button) != look:
		MenuStyle.tint(button, look)


func _process(_delta: float) -> void:
	arrow.visible = pointed and not buy_button.disabled
	arrow.position = Vector2(buy_button.size.x - ARROW_AT.x, -ARROW_AT.y)
