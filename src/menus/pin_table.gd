class_name PinTable
extends VBoxContainer
## The depth pins in the Crew menu (spec 07 §10, choice 3A): a column per open depth of the pit, a row per
## kind that can be pinned (smashers, haulers, bears). Each cell says how many are pinned there and
## how many work there now, with "-" and "+" to pin one less or one more.

## The player wants one more (`by` 1) or one less (-1) of `kind` pinned on `level`.
signal changed(kind: StringName, level: int, by: int)

const HELP: String = "Pin raccoons to a depth: they stay there. The game sends the rest where the work is."
const ROWS: Dictionary[StringName, String] = {
	&"smasher": "Smashers", &"hauler": "Haulers", &"big_gremlin": "Bears"
}
const CELL: Vector2 = Vector2(176, 0)
const HEAD_WIDTH: float = 150.0
## So many depths stand side by side; the deeper ones go into a second block below.
const PER_BLOCK: int = 7

## Each block: its names on the left, then a column per depth.
var _blocks: Array[HBoxContainer] = []
## Per level, its column; per level and kind, the cell's count, the line under it and the buttons.
var _levels: Array[VBoxContainer] = []
var _counts: Array[Dictionary] = []
var _lines: Array[Dictionary] = []
var _minus: Array[Dictionary] = []
var _plus: Array[Dictionary] = []
var _boxes: Array[Dictionary] = []
var _heads: Array[Dictionary] = []


func _init() -> void:
	add_theme_constant_override("separation", 8)
	add_child(MenuStyle.label(HELP, MenuStyle.TEXT_SIZE, MenuStyle.GREY))


func _add_block() -> void:
	var block: HBoxContainer = HBoxContainer.new()
	block.add_theme_constant_override("separation", 6)
	add_child(block)
	var names: VBoxContainer = _column()
	names.custom_minimum_size = Vector2(HEAD_WIDTH, 0)
	names.add_child(_cell_box(MenuStyle.label("")))
	var heads: Dictionary = {}
	for kind: StringName in ROWS:
		heads[kind] = MenuStyle.label(ROWS[kind])
		names.add_child(_cell_box(heads[kind]))
	block.add_child(names)
	_heads.append(heads)
	_blocks.append(block)


## Shows the pins of `levels` open levels. `pins`: the pins; `here`: kind -> how many work on
## each level now; `have`: kind -> how many there are; `reaches`: whether a bear can get to a
## level. A kind with none hired yet (`have` 0, bears before their era) shows no row.
func show_pins(
	levels: int,
	pins: CrewPins,
	here: Dictionary[StringName, PackedInt32Array],
	have: Dictionary[StringName, int],
	reaches: Callable
) -> void:
	while _levels.size() < levels:
		_add_level(_levels.size())
	for level: int in _levels.size():
		_levels[level].visible = level < levels
	for i: int in _blocks.size():
		_blocks[i].visible = i * PER_BLOCK < levels
	for kind: StringName in ROWS:
		var shown: bool = have.get(kind, 0) > 0
		for heads: Dictionary in _heads:
			((heads[kind] as Label).get_parent() as Control).visible = shown
		for level: int in levels:
			(_boxes[level][kind] as Control).visible = shown
			if not shown:
				continue
			var pinned: int = pins.at(kind, level)
			var can_go: bool = kind != &"big_gremlin" or reaches.call(level)
			(_counts[level][kind] as Label).text = str(pinned)
			var line: Label = _lines[level][kind]
			var now: PackedInt32Array = here.get(kind, PackedInt32Array())
			line.text = "%d here" % (now[level] if level < now.size() else 0)
			if not can_go:
				line.text = "no lift"
			(_minus[level][kind] as Button).disabled = pinned <= 0
			(_plus[level][kind] as Button).disabled = (
				not can_go or not pins.can_add(kind, have.get(kind, 0))
			)


## The "+" of `kind` on `level` (tests press it).
func plus(kind: StringName, level: int) -> Button:
	return _plus[level][kind]


## The "-" of `kind` on `level`.
func minus(kind: StringName, level: int) -> Button:
	return _minus[level][kind]


## How many open levels are shown.
func levels_shown() -> int:
	return _levels.filter(func(column: VBoxContainer) -> bool: return column.visible).size()


func _add_level(level: int) -> void:
	var column: VBoxContainer = _column()
	column.custom_minimum_size = CELL
	var title: String = "Ground" if level == 0 else "Depth %d" % level
	var head: Label = MenuStyle.label(title)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_cell_box(head))
	var counts: Dictionary = {}
	var lines: Dictionary = {}
	var minus_buttons: Dictionary = {}
	var plus_buttons: Dictionary = {}
	var boxes: Dictionary = {}
	for kind: StringName in ROWS:
		var cell: VBoxContainer = VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(row)
		var minus_button: Button = MenuStyle.button("-")
		minus_button.pressed.connect(func() -> void: changed.emit(kind, level, -1))
		row.add_child(minus_button)
		var count: Label = MenuStyle.label("0", MenuStyle.BIG_SIZE)
		count.custom_minimum_size = Vector2(44, 0)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(count)
		var plus_button: Button = MenuStyle.button("+")
		plus_button.pressed.connect(func() -> void: changed.emit(kind, level, 1))
		row.add_child(plus_button)
		var line: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(line)
		var box: Control = _cell_box(cell)
		column.add_child(box)
		boxes[kind] = box
		counts[kind] = count
		lines[kind] = line
		minus_buttons[kind] = minus_button
		plus_buttons[kind] = plus_button
	_counts.append(counts)
	_lines.append(lines)
	_minus.append(minus_buttons)
	_plus.append(plus_buttons)
	_boxes.append(boxes)
	_levels.append(column)
	if level >= _blocks.size() * PER_BLOCK:
		_add_block()
	_blocks[-1].add_child(column)


func _column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	return column


## Every cell of a row is equally high, so the rows line up across the columns.
func _cell_box(inside: Control) -> Control:
	var box: CenterContainer = CenterContainer.new()
	box.custom_minimum_size = Vector2(0, 66)
	box.add_child(inside)
	return box
