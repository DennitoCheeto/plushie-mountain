extends GutTest
## ViewBounds: how far the view may zoom and where it may go.

const SCREEN: Vector2 = Vector2(1920, 1080)

## Ten screens wide and three high.
var _bounds: ViewBounds = ViewBounds.new(Rect2(-5000, -2000, 19200, 3240), SCREEN)


func test_the_farthest_zoom_fits_the_whole_world() -> void:
	assert_almost_eq(_bounds.farthest(), 0.1, 0.0001, "the width decides here")
	var tall: ViewBounds = ViewBounds.new(Rect2(0, 0, 1920, 10800), SCREEN)
	assert_almost_eq(tall.farthest(), 0.1, 0.0001, "the height decides here")


func test_a_small_world_is_never_zoomed_closer_than_closest() -> void:
	var small: ViewBounds = ViewBounds.new(Rect2(0, 0, 100, 100), SCREEN)
	assert_eq(small.farthest(), 1.0)


func test_zoom_is_kept_between_farthest_and_closest() -> void:
	assert_eq(_bounds.clamp_zoom(5.0), 1.0)
	assert_almost_eq(_bounds.clamp_zoom(0.01), 0.1, 0.0001)
	assert_eq(_bounds.clamp_zoom(0.5), 0.5)


func test_the_view_stays_inside_the_world() -> void:
	assert_eq(_bounds.clamp_centre(Vector2(-99999, -99999), 1.0), Vector2(-5000 + 960, -2000 + 540))
	assert_eq(_bounds.clamp_centre(Vector2(99999, 99999), 1.0), Vector2(14200 - 960, 1240 - 540))
	assert_eq(_bounds.clamp_centre(Vector2(100, 200), 1.0), Vector2(100, 200), "inside: untouched")


func test_a_view_bigger_than_the_world_is_centred_across_and_rests_on_the_ground() -> void:
	var centre: Vector2 = _bounds.clamp_centre(Vector2(-99999, -99999), 0.1)
	assert_eq(centre.x, 4600.0)
	var half_height: float = SCREEN.y / 0.1 / 2.0
	assert_eq(centre.y, 1240.0 - half_height)


func test_zooming_keeps_the_point_under_the_pointer() -> void:
	var centre: Vector2 = Vector2(1000, 500)
	var pointer: Vector2 = Vector2(1700, 200)
	var under: Vector2 = centre + (pointer - SCREEN / 2.0) / 1.0
	var after: Vector2 = _bounds.zoom_around(centre, 1.0, 0.25, pointer)
	assert_true((after + (pointer - SCREEN / 2.0) / 0.25).is_equal_approx(under))
	assert_eq(_bounds.zoom_around(centre, 1.0, 0.25, SCREEN / 2.0), centre, "the middle stays")
