class_name HomeView
extends RefCounted
## The Home button and key H (spec 09 §5): the view goes to the base; pressed again there, back to
## where the player looked before (or to the foot of the mountain when they never were elsewhere).

## Far out, "Home" comes in this close, in screen pixels per art pixel, so that the base is seen.
const LEAST_PIXELS: int = 2
## The view is still at the base when it is this close to where "Home" put it (world pixels).
const NEAR: float = 8.0

var main: Main

## Where the player looked before going home.
var _back_centre: Vector2
var _back_zoom: float = 0.0


func _init(new_main: Main) -> void:
	main = new_main


## The middle of the view at the base, at the zoom of now.
func spot() -> Vector2:
	var base: Vector2 = Vector2(main.crew.home_x + Camp.FIRE_X, Main.SCREEN.y / 2.0)
	return main.bounds.clamp_centre(base, main.camera.zoom.x)


## False from far out: there the whole world is in view and nothing is "at" the base.
func is_home() -> bool:
	return not _is_far() and main.camera.position.distance_to(spot()) <= NEAR


func _is_far() -> bool:
	return main.camera.zoom.x < main.pixels.zoom_of(LEAST_PIXELS) * 0.999


func toggle() -> void:
	if is_home():
		_leave()
		return
	_back_centre = main.camera.position
	_back_zoom = main.camera.zoom.x
	if _is_far():
		main.zoom_to(main.pixels.nearest(main.pixels.zoom_of(LEAST_PIXELS)))
	main.look_at_point(spot())


func _leave() -> void:
	if _back_zoom <= 0.0:
		main.zoom_to(main.pixels.nearest(main.bounds.closest))
		main.look_at_point(Main.SCREEN / 2.0)
		return
	main.zoom_to(_back_zoom)
	main.look_at_point(_back_centre)
