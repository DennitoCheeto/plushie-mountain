class_name WantedCard
extends Control
## The picture of one missing thing; gets a green tick once found.

const PAPER: Color = Color("#efe6d6")
const FOUND_PAPER: Color = Color("#bfe3b4")
const TICK: Color = Color("#2f7d4a")

var kind: ThingKind
var found: bool = false


func _init(new_kind: ThingKind) -> void:
	kind = new_kind
	custom_minimum_size = Vector2(118, 118)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mark_found() -> void:
	found = true
	queue_redraw()


func _draw() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = FOUND_PAPER if found else PAPER
	box.set_corner_radius_all(20)
	box.shadow_color = Color(0, 0, 0, 0.3)
	box.shadow_size = 6
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	draw_set_transform(size / 2.0)
	draw_mesh(ThingMesh.of(kind, 1.35), null)
	draw_set_transform(Vector2.ZERO)
	if found:
		draw_polyline(Shapes.points([72, 90, 86, 104, 110, 70]), TICK, 9.0, true)
