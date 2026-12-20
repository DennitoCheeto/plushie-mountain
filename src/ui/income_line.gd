class_name IncomeLine
extends PanelContainer
## The income over the last minutes as a small pixel line (spec 08b §3), on the Work page: so that you
## see it climb. The newest is on the right; it keeps `Income.POINTS` points.

const TITLE: String = "DIAMONDS A SECOND, LAST 10 MINUTES"
const EMPTY: String = "The line starts once diamonds have come in for a while."
const TOP: String = "most %s"
const NOW: String = "now %s"
## How big the drawing is, and how thick its line, in screen pixels.
const ROOM: Vector2 = Vector2(1180, 96)
const PIXEL: float = 4.0
## How wide the words beside the title are kept, so that nothing jumps.
const WORDS_WIDTH: float = 160.0

var points: PackedFloat32Array = []
var most_label: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
var now_label: Label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.DIAMOND)
var empty_label: Label = MenuStyle.label(EMPTY, MenuStyle.TEXT_SIZE, MenuStyle.GREY)
var canvas: Control = Control.new()


func _init() -> void:
	add_theme_stylebox_override("panel", MenuStyle.frame(&"panel", Vector2(20, 12)))
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	var title: Label = MenuStyle.label(TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	for label: Label in [most_label, now_label]:
		label.custom_minimum_size.x = WORDS_WIDTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(label)
	canvas.custom_minimum_size = ROOM
	canvas.draw.connect(_draw_line)
	canvas.add_child(empty_label)
	column.add_child(canvas)


func show_line(new_points: PackedFloat32Array) -> void:
	points = new_points.duplicate()
	var drawn: bool = is_drawn()
	empty_label.visible = not drawn
	most_label.text = TOP % _words(most()) if drawn else ""
	now_label.text = NOW % _words(points[-1]) if drawn else ""
	canvas.queue_redraw()


## True once there are two points with something in them to draw a line between.
func is_drawn() -> bool:
	return points.size() >= 2 and most() > 0.0


func most() -> float:
	var highest: float = 0.0
	for point: float in points:
		highest = maxf(highest, point)
	return highest


## Where point `index` is in the drawing, on its pixels: the newest at the right end, 0 at the bottom.
func spot_of(index: int) -> Vector2:
	var apart: float = (ROOM.x - PIXEL) / (Income.POINTS - 1)
	var x: float = ROOM.x - PIXEL - (points.size() - 1 - index) * apart
	var y: float = (ROOM.y - PIXEL) * (1.0 - points[index] / maxf(most(), 0.001))
	return (Vector2(x, y) / PIXEL).round() * PIXEL


func _draw_line() -> void:
	# The ground line, so that it is clear where 0 is.
	canvas.draw_rect(Rect2(0.0, ROOM.y - 1.0, ROOM.x, 1.0), MenuStyle.GREY)
	if not is_drawn():
		return
	for i: int in range(1, points.size()):
		var from: Vector2 = spot_of(i - 1)
		var to: Vector2 = spot_of(i)
		# Column by column of pixels, each as high as the step up or down in it.
		var last: float = from.y
		var columns: int = maxi(1, roundi((to.x - from.x) / PIXEL))
		for column: int in range(1, columns + 1):
			var y: float = roundf(lerpf(from.y, to.y, float(column) / columns) / PIXEL) * PIXEL
			var bar: Rect2 = Rect2(from.x + column * PIXEL, minf(last, y), PIXEL, absf(y - last))
			canvas.draw_rect(bar.grow_individual(0.0, 0.0, 0.0, PIXEL), MenuStyle.DIAMOND)
			last = y


static func _words(per_second: float) -> String:
	return Income.rate_words(per_second).trim_prefix("+")
