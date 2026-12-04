extends GutTest
## Spec 05 §3: the view rests only on zoom stops where every art pixel is a whole square of screen
## pixels (4, 3, 2, 1 on a 1920x1080 screen), then a few far stops down to the whole world.

const FARTHEST: float = 0.07


func test_on_a_1920x1080_screen_the_stops_are_4_3_2_and_1_pixels_then_the_far_view() -> void:
	var stops: PackedFloat32Array = PixelZoom.new(1.0, FARTHEST).stops()
	assert_eq(stops[0], 1.0)
	assert_eq(stops[1], 0.75)
	assert_eq(stops[2], 0.5)
	assert_eq(stops[3], 0.25)
	assert_almost_eq(stops[stops.size() - 1], FARTHEST, 0.0001, "the last stop: the whole world")
	for i: int in range(1, stops.size()):
		assert_lt(stops[i], stops[i - 1], "each stop is further out")


func test_on_any_screen_the_pixel_stops_are_whole_screen_pixels() -> void:
	# A 1600x900 window, 1920x1080, 2560x1440 and 4K.
	for screen_scale: float in [1600.0 / 1920.0, 1.0, 2560.0 / 1920.0, 2.0]:
		var zoom: PixelZoom = PixelZoom.new(screen_scale, FARTHEST)
		for pixels: int in range(zoom.closest_pixels(), 0, -1):
			var stop: float = zoom.stops()[zoom.closest_pixels() - pixels]
			var on_screen: float = stop * PixelArt.ART * screen_scale
			assert_almost_eq(on_screen, float(pixels), 0.0001)


func test_the_closest_stop_is_the_biggest_whole_one_that_shows_as_much_as_4_on_1080() -> void:
	assert_eq(PixelZoom.new(1600.0 / 1920.0, FARTHEST).closest_pixels(), 3)
	assert_eq(PixelZoom.new(1.0, FARTHEST).closest_pixels(), 4)
	assert_eq(PixelZoom.new(2560.0 / 1920.0, FARTHEST).closest_pixels(), 5)
	assert_eq(PixelZoom.new(2.0, FARTHEST).closest_pixels(), 8)
	assert_eq(PixelZoom.new(0.1, FARTHEST).closest_pixels(), 1, "never less than one pixel")


func test_a_zoom_between_stops_snaps_to_the_nearest() -> void:
	var zoom: PixelZoom = PixelZoom.new(1.0, FARTHEST)
	assert_eq(zoom.nearest(0.6), 0.5, "an old save at 0.6 rests at 2 pixels")
	assert_eq(zoom.nearest(0.9), 1.0)
	assert_eq(zoom.nearest(5.0), 1.0)
	assert_almost_eq(zoom.nearest(0.001), FARTHEST, 0.0001)


func test_the_next_stop_out_and_in_and_it_stays_at_the_ends() -> void:
	var zoom: PixelZoom = PixelZoom.new(1.0, FARTHEST)
	assert_eq(zoom.next(1.0, true), 0.75)
	assert_eq(zoom.next(0.75, false), 1.0)
	assert_eq(zoom.next(1.0, false), 1.0)
	assert_almost_eq(zoom.next(FARTHEST, true), FARTHEST, 0.0001)


func test_pixel_art_is_drawn_down_to_one_pixel_and_no_further() -> void:
	var zoom: PixelZoom = PixelZoom.new(1.0, FARTHEST)
	assert_true(zoom.is_near(0.25))
	assert_false(zoom.is_near(0.24))
