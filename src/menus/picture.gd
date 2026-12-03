class_name Picture
extends Control
## The picture on a menu card: a gremlin of its kind, or a vehicle. Locked ones are dark
## silhouettes.

const SILHOUETTE: Color = Color("#1d1a33")
const SILHOUETTE_EDGE: Color = Color("#3a3560")
const EYES: Color = Color("#14102b")
const COLOURS: Dictionary[StringName, Color] = {
	&"smasher": Color("#38f2c8"),
	&"hauler": Color("#ffa24a"),
	&"big_gremlin": Color("#b27cff"),
	&"golem": Color("#6be36b"),
	&"cart": Color("#e0475b"),
	&"truck": Color("#ffb347"),
	&"catapult": Color("#c98d63"),
	&"digger": Color("#ffd23f"),
}

var kind: StringName
var lit: bool = true:
	set(value):
		lit = value
		queue_redraw()


func _init(new_kind: StringName) -> void:
	kind = new_kind
	custom_minimum_size = Vector2(240, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var colour: Color = COLOURS.get(kind, Color.WHITE)
	var fill: Color = colour if lit else SILHOUETTE
	var middle: Vector2 = Vector2(size.x / 2.0, size.y - 22.0)
	if lit:
		draw_circle(middle + Vector2(0, -40), 72.0, Color(colour, 0.12), true, -1.0, true)
	match kind:
		&"smasher", &"hauler":
			_blob(middle, 38.0, fill)
		&"big_gremlin":
			_blob(middle, 58.0, fill)
		&"golem":
			_golem(middle, fill)
		&"cart":
			_cart(middle, fill)
		&"truck":
			_truck(middle, fill)
		&"catapult":
			_catapult(middle, fill)
		&"digger":
			_digger(middle, fill)


func _blob(feet: Vector2, radius: float, fill: Color) -> void:
	var centre: Vector2 = feet - Vector2(0, radius)
	draw_circle(centre, radius + 4.0, SILHOUETTE_EDGE if not lit else EYES, true, -1.0, true)
	draw_circle(centre, radius, fill, true, -1.0, true)
	if lit:
		draw_circle(centre + Vector2(-radius * 0.3, -radius * 0.1), radius * 0.13, EYES)
		draw_circle(centre + Vector2(radius * 0.3, -radius * 0.1), radius * 0.13, EYES)
		draw_arc(centre + Vector2(0, radius * 0.2), radius * 0.25, 0.3, PI - 0.3, 12, EYES, 3.0)


func _golem(feet: Vector2, fill: Color) -> void:
	var body: Rect2 = Rect2(feet + Vector2(-46, -112), Vector2(92, 112))
	draw_rect(body.grow(4.0), SILHOUETTE_EDGE if not lit else EYES)
	draw_rect(body, fill)
	var eye: Color = Color("#fff59a") if lit else SILHOUETTE_EDGE
	draw_circle(feet + Vector2(-18, -80), 8.0, eye)
	draw_circle(feet + Vector2(18, -80), 8.0, eye)


func _wheels(feet: Vector2, xs: Array[float], radius: float) -> void:
	for x: float in xs:
		draw_circle(feet + Vector2(x, -radius), radius + 3.0, EYES, true, -1.0, true)
		draw_circle(
			feet + Vector2(x, -radius),
			radius * 0.5,
			SILHOUETTE_EDGE if not lit else Color("#cfc8ff")
		)


func _cart(feet: Vector2, fill: Color) -> void:
	draw_rect(Rect2(feet + Vector2(-60, -72), Vector2(120, 48)), fill)
	_wheels(feet, [-36.0, 36.0], 14.0)


func _truck(feet: Vector2, fill: Color) -> void:
	draw_rect(Rect2(feet + Vector2(-90, -80), Vector2(120, 54)), fill)
	draw_rect(Rect2(feet + Vector2(34, -96), Vector2(56, 70)), fill.darkened(0.25))
	if lit:
		draw_circle(feet + Vector2(92, -46), 9.0, Color("#fff59a"))
	_wheels(feet, [-60.0, 0.0, 60.0], 16.0)


func _catapult(feet: Vector2, fill: Color) -> void:
	draw_rect(Rect2(feet + Vector2(-70, -46), Vector2(140, 20)), fill)
	draw_line(feet + Vector2(-10, -40), feet + Vector2(60, -120), fill, 10.0)
	draw_circle(feet + Vector2(62, -122), 16.0, fill)
	_wheels(feet, [-46.0, 46.0], 14.0)


func _digger(feet: Vector2, fill: Color) -> void:
	draw_rect(Rect2(feet + Vector2(-80, -84), Vector2(90, 58)), fill)
	draw_line(feet + Vector2(0, -70), feet + Vector2(60, -110), fill, 12.0)
	draw_line(feet + Vector2(60, -110), feet + Vector2(86, -50), fill, 10.0)
	draw_colored_polygon(
		[feet + Vector2(70, -54), feet + Vector2(108, -54), feet + Vector2(96, -24)], fill
	)
	_wheels(feet, [-56.0, -4.0], 15.0)
