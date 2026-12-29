class_name StatueList
extends VBoxContainer
## The Statues page of the menus (spec 07 §8): every kind of find with its picture, its name and
## what its statue gives now. Finds not home yet are dark shapes; the first of a pair says the
## other one is still out there.

const HEADER: String = "Statues %d / %d   ·   Every statue helps for good."
const NOT_YET: String = "Not found yet"
const NOT_YET_HINT: String = "Still somewhere in the mountain. Keep digging!"
const PAIR_LEFT: String = "The other one is still out there: find it for more."
## The picture, this many screen pixels per art pixel; unfound ones in the darkest colour.
const PICTURE_SCALE: int = 4
const HINT_WIDTH: float = 600.0
const DARK: Color = Color("#3a4466")

var statues: Statues
var header: Label
## Per kind, in the order they turn up: its picture, name and what it gives.
var pictures: Dictionary[StringName, TextureRect] = {}
var names: Dictionary[StringName, Label] = {}
var hints: Dictionary[StringName, Label] = {}


func _init(new_statues: Statues) -> void:
	statues = new_statues
	add_theme_constant_override("separation", 18)
	header = MenuStyle.label("")
	add_child(header)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 48)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for kind: StringName in kinds():
		grid.add_child(_entry(kind))
	refresh()


## Every kind of find, in the order the first of each turns up.
func kinds() -> Array[StringName]:
	var found: Array[StringName] = []
	for kind: StringName in statues.rules.order:
		if not kind in found:
			found.append(kind)
	return found


func refresh() -> void:
	header.text = HEADER % [statues.count(), statues.rules.order.size()]
	for kind: StringName in pictures:
		var info: FindInfo = statues.rules.info(kind)
		var level: int = statues.level(kind)
		pictures[kind].modulate = Color.WHITE if level > 0 else DARK
		names[kind].text = NOT_YET if level == 0 else info.title
		if info.count() > 1 and level > 0:
			names[kind].text += "  (%d / %d)" % [level, info.count()]
		names[kind].add_theme_color_override(
			"font_color", MenuStyle.GOLD if level > 0 else MenuStyle.GREY
		)
		hints[kind].text = NOT_YET_HINT if level == 0 else statues.hint(kind)
		if level > 0 and level < info.count():
			hints[kind].text += "\n" + PAIR_LEFT


func _entry(kind: StringName) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(740, 0)
	var picture: TextureRect = TextureRect.new()
	picture.texture = PixelArt.find_picture(kind)
	picture.custom_minimum_size = Vector2.ONE * PixelArt.THING_CELL * PICTURE_SCALE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 4)
	lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	var name_label: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GOLD)
	lines.add_child(name_label)
	var hint: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Without a width of its own, a wrapping label first asks for a letter a line, and the window
	# grows past the screen.
	hint.custom_minimum_size.x = HINT_WIDTH
	lines.add_child(hint)
	pictures[kind] = picture
	names[kind] = name_label
	hints[kind] = hint
	return row
