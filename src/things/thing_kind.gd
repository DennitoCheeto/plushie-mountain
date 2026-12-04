class_name ThingKind
extends RefCounted
## What one sort of thing is: its material, its drawn shapes and the box it collides with.

enum Stuff { SOFT, WOOD, METAL }

var id: StringName
var stuff: Stuff
## Box (or circle, when `is_round`) that roughly matches the drawn shape, in pixels.
var size: Vector2
var is_round: bool = false
## Too heavy for hands and small tools: only a big gremlin, a drill or a golem breaks it loose.
var heavy: bool = false
## Filled shapes, drawn in order, around the thing's middle.
var parts: Array[PackedVector2Array] = []
var colors: PackedColorArray = []
## Thin lines on top (stitches, details).
var lines: Array[PackedVector2Array] = []
var line_colors: PackedColorArray = []


func _init(new_id: StringName, new_stuff: Stuff, new_size: Vector2) -> void:
	id = new_id
	stuff = new_stuff
	size = new_size


func part(shape: PackedVector2Array, color: Color) -> ThingKind:
	parts.append(shape)
	colors.append(color)
	return self


func line(points: PackedVector2Array, color: Color) -> ThingKind:
	lines.append(points)
	line_colors.append(color)
	return self


## True when the drawn shape covers `point` (in the thing's own coordinates).
func covers(point: Vector2) -> bool:
	for shape: PackedVector2Array in parts:
		if Geometry2D.is_point_in_polygon(point, shape):
			return true
	return false


## Radius of the circle around the middle that holds every drawn point.
func reach() -> float:
	var far: float = 0.0
	for shape: PackedVector2Array in parts:
		for point: Vector2 in shape:
			far = maxf(far, point.length())
	return far
