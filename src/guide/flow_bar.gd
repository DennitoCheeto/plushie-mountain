class_name FlowBar
extends VBoxContainer
## The flow bar on the Work page of the Crew menu (spec 07 §2.3, spec 08c §8): the chain dig > carry >
## lift > belt > press, each link with how many things a second it passed lately. It only shows numbers:
## no link is marked as the limit. Clicking a link asks for the menu that improves it (`chosen`).

## A link was clicked.
signal chosen(link: Flow.Link)

## One clickable box per link, in `Flow.Link` order, and the words in it.
var cells: Array[PanelContainer] = []
var labels: Array[Label] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	for link: int in Flow.NAMES.size():
		if link > 0:
			var arrow: Label = MenuStyle.label(">", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
		var label: Label = MenuStyle.label("")
		var cell: PanelContainer = MenuStyle.panel(label, &"panel", Vector2(10, 4))
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.gui_input.connect(_on_input.bind(link))
		row.add_child(cell)
		cells.append(cell)
		labels.append(label)


## Shows each link's things a second (`rates`, in `Flow.Link` order), "-" for links not in use. The
## belt also shows how many things a second the belts home can carry at most (`belt_most`, spec 07
## §6): "Belt 8/s of 24".
func show_flow(rates: Array[float], in_use: Array[bool], belt_most: float = 0.0) -> void:
	for link: int in cells.size():
		var used: bool = link < in_use.size() and in_use[link]
		var number: String = Flow.words(rates[link]) if used and link < rates.size() else "-"
		if used and link == Flow.Link.BELT and belt_most > 0.0:
			number += " of " + Flow.words(belt_most).trim_suffix("/s")
		labels[link].text = "%s %s" % [Flow.NAMES[link], number]
		labels[link].modulate = MenuStyle.INK if used else MenuStyle.GREY


## Everything in the bar, as one text (for tests and the clip).
func text() -> String:
	var parts: PackedStringArray = []
	for label: Label in labels:
		parts.append(label.text)
	return " > ".join(parts)


func _on_input(event: InputEvent, link: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		chosen.emit(link as Flow.Link)
		cells[link].accept_event()
