class_name ShopPanel
extends VBoxContainer
## One button per purchase: what the next level is, and what it costs. Grey while it cannot be
## bought. Keys 1 to 6 press them too.

## The player pressed the button of this purchase.
signal chosen(item: Upgrades.Item)

const WIDTH: float = 400.0
const INK: Color = Color("#eae4ff")
const GREY: Color = Color("#8c86a8")
const TEXT_SIZE: int = 19
## What each level is called; a hire is always the same.
const NAMES: Dictionary[Upgrades.Item, Array] = {
	Upgrades.Item.SMASHER: ["Hire smasher"],
	Upgrades.Item.HAULER: ["Hire hauler"],
	Upgrades.Item.HELMET: ["Helmets", "Bigger helmets", "Huge helmets"],
	Upgrades.Item.TOOL: ["Big mallets", "Pickaxes", "Drills"],
	Upgrades.Item.CART: ["Carts", "Big wagons"],
	Upgrades.Item.FIST: ["Strong fist", "Stronger fist", "Mighty fist"],
}
const HINTS: Dictionary[Upgrades.Item, String] = {
	Upgrades.Item.SMASHER: "one more teal gremlin",
	Upgrades.Item.HAULER: "one more orange gremlin",
	Upgrades.Item.HELMET: "fewer, shorter bonks",
	Upgrades.Item.TOOL: "faster, more per hit",
	Upgrades.Item.CART: "haulers carry more",
	Upgrades.Item.FIST: "punch faster and wider",
}

var gear: Upgrades
var buttons: Dictionary[Upgrades.Item, Button] = {}


func _init(new_gear: Upgrades) -> void:
	gear = new_gear
	add_theme_constant_override("separation", 8)
	for item: Upgrades.Item in Upgrades.Item.values():
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(WIDTH, 0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", TEXT_SIZE)
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_disabled_color", GREY)
		button.add_theme_stylebox_override("normal", _plate(Color(0.08, 0.2, 0.2, 0.9)))
		button.add_theme_stylebox_override("hover", _plate(Color(0.1, 0.32, 0.3, 0.95)))
		button.add_theme_stylebox_override("pressed", _plate(Color(0.14, 0.45, 0.4, 1.0)))
		button.add_theme_stylebox_override("disabled", _plate(Color(0.05, 0.04, 0.11, 0.8)))
		button.pressed.connect(func() -> void: chosen.emit(item))
		add_child(button)
		buttons[item] = button


## Updates every button for this many diamonds in the stock.
func refresh(money: int) -> void:
	var key: int = 1
	for item: Upgrades.Item in buttons:
		var button: Button = buttons[item]
		button.text = "%d  %s\n     %s" % [key, _title(item), _cost(item)]
		button.tooltip_text = HINTS[item]
		button.disabled = not gear.can_buy(item, money)
		key += 1


func _title(item: Upgrades.Item) -> String:
	var names: Array = NAMES[item]
	if names.size() == 1:
		return "%s  (%d)" % [names[0], _crew_of(item)]
	var level: int = gear.level(item)
	var shown: String = names[mini(level, names.size() - 1)]
	return "%s  %d/%d" % [shown, mini(level + 1, names.size()), names.size()]


func _cost(item: Upgrades.Item) -> String:
	if gear.is_maxed(item):
		return "crew is full" if _is_hire(item) else "all bought"
	return "%s diamonds  ·  %s" % [Short.number(gear.price(item)), HINTS[item]]


## How many of this job there are now (the game starts with one of each).
func _crew_of(item: Upgrades.Item) -> int:
	return 1 + gear.level(item)


static func _is_hire(item: Upgrades.Item) -> bool:
	return item == Upgrades.Item.SMASHER or item == Upgrades.Item.HAULER


func _plate(color: Color) -> StyleBoxFlat:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = color
	plate.set_corner_radius_all(12)
	plate.content_margin_left = 14
	plate.content_margin_right = 14
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	return plate
