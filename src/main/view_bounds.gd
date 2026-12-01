class_name ViewBounds
extends RefCounted
## Keeps the view on the world: never closer than `closest`, never further out than the whole world
## on one screen, and never past its edges.

## Everything worth seeing: the base, the road and the whole mountain.
var world: Rect2
var screen: Vector2
## The closest zoom (1: as close as the game starts).
var closest: float


func _init(new_world: Rect2, new_screen: Vector2, new_closest: float = 1.0) -> void:
	world = new_world
	screen = new_screen
	closest = new_closest


## The furthest zoom out: the whole world just fits on the screen.
func farthest() -> float:
	return minf(minf(screen.x / world.size.x, screen.y / world.size.y), closest)


func clamp_zoom(zoom: float) -> float:
	return clampf(zoom, farthest(), closest)


## The centre nearest to `centre` at which a view at `zoom` stays inside the world. A view wider
## than the world is centred on it; one taller than the world rests on its bottom (the ground).
func clamp_centre(centre: Vector2, zoom: float) -> Vector2:
	var half: Vector2 = screen / zoom / 2.0
	var x: float = world.get_center().x
	if half.x * 2.0 < world.size.x:
		x = clampf(centre.x, world.position.x + half.x, world.end.x - half.x)
	var y: float = world.end.y - half.y
	if half.y * 2.0 < world.size.y:
		y = clampf(centre.y, world.position.y + half.y, world.end.y - half.y)
	return Vector2(x, y)


## The centre after zooming from `old_zoom` to `new_zoom` so that the world point under
## `screen_point` stays under it (before clamping).
func zoom_around(
	centre: Vector2, old_zoom: float, new_zoom: float, screen_point: Vector2
) -> Vector2:
	var offset: Vector2 = screen_point - screen / 2.0
	return centre + offset / old_zoom - offset / new_zoom
