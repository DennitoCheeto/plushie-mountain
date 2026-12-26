class_name WorkTable
extends VBoxContainer
## The Work page in the Crew menu (spec 08 §4): who really did what, in two lists, knocked loose and
## carried. A row per kind of worker, your fist and every machine: how many there are, how much they
## did in all and in the last minute, and how much of that each one did. The best per head is marked.

const TITLES: Dictionary[WorkLog.List, String] = {
	WorkLog.List.LOOSE: "KNOCKED LOOSE", WorkLog.List.CARRIED: "CARRIED"
}
const HEADS: PackedStringArray = ["", "have", "total", "last minute", "each", ""]
const ALL: StringName = &"all"
const BEST: String = "< best"
const NONE: String = "-"
const HELP: String = (
	'"each" is what one of them did in the last minute. On its way home a thing is often carried by '
	+ "several: a hauler, then a lift, then a belt. Each of them gets the credit."
)
## How wide the columns are at least, so that they stay put while the numbers grow.
const WIDTHS: PackedInt32Array = [176, 70, 130, 150, 80, 80]

## The chain from the mountain to the press, over the lists (spec 08c §8).
var flow_bar: FlowBar = FlowBar.new()
## The income over the last minutes (spec 08b §3), under the lists.
var income_line: IncomeLine = IncomeLine.new()
## Per list and kind (`ALL`: everything together), the labels of its row, in `HEADS` order.
var rows: Dictionary[WorkLog.List, Dictionary] = {}


func _init() -> void:
	add_theme_constant_override("separation", 6)
	flow_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(flow_bar)
	var lists: HBoxContainer = HBoxContainer.new()
	lists.add_theme_constant_override("separation", 24)
	lists.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(lists)
	for list: WorkLog.List in TITLES:
		lists.add_child(_build_list(list))
	add_child(income_line)
	var help: Label = MenuStyle.label(HELP, MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(help)


## Shows what `work` counted; `have` says how many there are of each kind. A kind shows once there is
## one of it whose job this is, or once it did something.
func show_work(work: WorkLog, have: Dictionary[StringName, int]) -> void:
	for list: WorkLog.List in TITLES:
		var best: StringName = work.best(list, have)
		for kind: StringName in WorkLog.kinds_in(list):
			var count: int = have.get(kind, 0)
			var total: int = work.total(list, kind)
			# What a kind does only now and then gets no empty row.
			var side_job: bool = WorkLog.is_side_job(list, kind)
			var shown: bool = (
				total > 0 or (kind == &"fist" and not side_job) or (count > 0 and not side_job)
			)
			_show_row(list, kind, shown)
			if not shown:
				continue
			var each: String = per_head(work.each(list, kind, count)) if count > 0 else NONE
			var cells: Array[Label] = row(list, kind)
			cells[1].text = str(count) if count > 0 else NONE
			cells[2].text = Short.full(total)
			cells[3].text = Short.full(work.last_minute(list, kind))
			cells[4].text = each
			cells[5].text = BEST if kind == best else ""
			var colour: Color = MenuStyle.GOLD if kind == best else MenuStyle.INK
			for cell: Label in cells:
				cell.add_theme_color_override("font_color", colour)
	var together: Array[Label] = row(WorkLog.List.LOOSE, ALL)
	together[2].text = Short.full(work.all_total(WorkLog.List.LOOSE))
	together[3].text = Short.full(work.all_last_minute(WorkLog.List.LOOSE))


## The labels of a row, in `HEADS` order.
func row(list: WorkLog.List, kind: StringName) -> Array[Label]:
	return rows[list][kind]


## "133", or "0.4" for the few things one does at the start.
static func per_head(things: float) -> String:
	return Short.full(roundi(things)) if things >= 10.0 else "%.1f" % things


func _build_list(list: WorkLog.List) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.add_child(MenuStyle.label(TITLES[list], MenuStyle.BIG_SIZE))
	var grid: GridContainer = GridContainer.new()
	grid.columns = HEADS.size()
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	_add_row(grid, HEADS, MenuStyle.GREY)
	rows[list] = {}
	for kind: StringName in WorkLog.kinds_in(list):
		var title: String = WorkLog.kinds_in(list)[kind]
		rows[list][kind] = _add_row(grid, [title, "", "", "", "", ""], MenuStyle.INK)
	# Only what came loose adds up: a thing is carried by several.
	if list == WorkLog.List.LOOSE:
		rows[list][ALL] = _add_row(grid, ["Together", "", "", "", "", ""], MenuStyle.GREY)
	var framed: PanelContainer = MenuStyle.panel(column, &"panel", Vector2(20, 16))
	framed.size_flags_vertical = Control.SIZE_FILL
	return framed


func _add_row(grid: GridContainer, texts: PackedStringArray, colour: Color) -> Array[Label]:
	var cells: Array[Label] = []
	for i: int in HEADS.size():
		var cell: Label = MenuStyle.label(texts[i], MenuStyle.TEXT_SIZE, colour)
		cell.custom_minimum_size = Vector2(WIDTHS[i], 0)
		# Names on the left, numbers under each other on the right.
		if i > 0 and i < HEADS.size() - 1:
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(cell)
		cells.append(cell)
	return cells


func _show_row(list: WorkLog.List, kind: StringName, shown: bool) -> void:
	for cell: Label in row(list, kind):
		cell.visible = shown
