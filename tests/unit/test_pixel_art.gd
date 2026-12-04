extends GutTest
## Spec 05: every sheet the drawing tool wrote uses only the 32 palette colours, has the layout the
## game expects, and turns into meshes of whole art pixels.


func test_every_sheet_uses_only_the_palette_and_no_see_through_pixels() -> void:
	for sheet: String in PixelArt.SHEETS:
		var picture: Image = PixelArt.image(sheet)
		var strangers: Dictionary[String, int] = {}
		var half_seen: int = 0
		for y: int in picture.get_height():
			for x: int in picture.get_width():
				var colour: Color = picture.get_pixel(x, y)
				if colour.a8 == 0:
					continue
				if colour.a8 != 255:
					half_seen += 1
				var code: String = colour.to_html(false)
				if not code in PixelArt.PALETTE:
					strangers[code] = strangers.get(code, 0) + 1
		assert_eq(strangers.size(), 0, "%s: colours outside Endesga 32: %s" % [sheet, strangers])
		assert_eq(half_seen, 0, "%s: a pixel is either there or not" % sheet)


func test_the_palette_has_32_different_colours() -> void:
	var seen: Dictionary[String, bool] = {}
	for code: String in PixelArt.PALETTE:
		seen[code] = true
	assert_eq(seen.size(), 32)


func test_the_raccoon_sheet_has_every_frame_of_every_kind_and_nothing_more() -> void:
	var picture: Image = PixelArt.image(PixelArt.RACCOONS)
	var cell: int = PixelArt.RACCOON_CELL
	assert_eq(picture.get_width(), PixelArt.RACCOON_COLUMNS * cell)
	assert_eq(picture.get_height(), PixelArt.Kind.size() * PixelArt.Anim.size() * cell)
	for kind: int in PixelArt.Kind.size():
		for anim: int in PixelArt.Anim.size():
			for column: int in PixelArt.RACCOON_COLUMNS:
				var row: int = kind * PixelArt.Anim.size() + anim
				var used: bool = (
					picture
					. get_region(Rect2i(column * cell, row * cell, cell, cell))
					. get_used_rect()
					. has_area()
				)
				var wanted: bool = column < PixelArt.FRAMES[anim]
				assert_eq(used, wanted, "kind %d, animation %d, frame %d" % [kind, anim, column])


func test_a_raccoon_stands_on_its_feet_in_every_frame() -> void:
	var picture: Image = PixelArt.image(PixelArt.RACCOONS)
	var cell: int = PixelArt.RACCOON_CELL
	for frame: int in [0, 5, 18, 33, 60]:
		var at: Vector2i = Vector2i(
			frame % PixelArt.RACCOON_COLUMNS, frame / PixelArt.RACCOON_COLUMNS
		)
		var used: Rect2i = (
			picture.get_region(Rect2i(at * cell, Vector2i(cell, cell))).get_used_rect()
		)
		if not used.has_area():
			continue
		assert_almost_eq(used.end.y, PixelArt.RACCOON_FOOT.y + 1, 1, "frame %d" % frame)


func test_frames_count_on_and_wrap_around_within_their_animation() -> void:
	var walk: int = PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, PixelArt.Anim.WALK, 0)
	assert_eq(walk, (PixelArt.Kind.SMASHER * PixelArt.Anim.size()) * PixelArt.RACCOON_COLUMNS)
	assert_eq(PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, PixelArt.Anim.WALK, 5), walk + 1)
	var idle: int = PixelArt.raccoon_frame(PixelArt.Kind.HAULER, PixelArt.Anim.IDLE, 0)
	assert_eq(PixelArt.raccoon_frame(PixelArt.Kind.HAULER, PixelArt.Anim.IDLE, 2), idle)


func test_the_things_sheet_has_a_shade_for_every_tint_and_every_column() -> void:
	var picture: Image = PixelArt.image(PixelArt.THINGS)
	assert_eq(PixelArt.SHADES, ThingLook.TINTS.size())
	assert_eq(picture.get_height(), PixelArt.SHADES * PixelArt.THING_CELL)
	assert_eq(picture.get_width(), (PixelArt.ARMCHAIR_COLUMN + 1) * PixelArt.THING_CELL)
	for column: int in PixelArt.ARMCHAIR_COLUMN + 1:
		for shade: int in PixelArt.SHADES:
			var cell: Rect2i = Rect2i(
				column * PixelArt.THING_CELL,
				shade * PixelArt.THING_CELL,
				PixelArt.THING_CELL,
				PixelArt.THING_CELL
			)
			assert_true(picture.get_region(cell).get_used_rect().has_area())


func test_a_darker_shade_is_darker() -> void:
	var dark: Color = PixelArt.main_colour(PixelArt.THINGS, PixelArt.thing_cell(&"ball", 0, 0))
	var light: Color = PixelArt.main_colour(PixelArt.THINGS, PixelArt.thing_cell(&"ball", 0, 4))
	assert_lt(dark.get_luminance(), light.get_luminance())


func test_a_mesh_is_made_of_whole_art_pixels_and_covers_exactly_the_drawn_ones() -> void:
	var cell: Rect2i = PixelArt.thing_cell(&"car", 0, 3)
	var mesh: ArrayMesh = PixelArt.mesh_of(PixelArt.THINGS, cell)
	var points: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var area: float = 0.0
	for i: int in range(0, points.size(), 3):
		for point: Vector2 in [points[i], points[i + 1], points[i + 2]]:
			assert_almost_eq(fposmod(point.x, PixelArt.ART), 0.0, 0.001)
			assert_almost_eq(fposmod(point.y, PixelArt.ART), 0.0, 0.001)
		area += absf((points[i + 1] - points[i]).cross(points[i + 2] - points[i])) / 2.0
	var drawn: int = 0
	var picture: Image = PixelArt.image(PixelArt.THINGS).get_region(cell)
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			if picture.get_pixel(x, y).a > 0.5:
				drawn += 1
	assert_gt(drawn, 10)
	assert_almost_eq(area, drawn * PixelArt.ART * PixelArt.ART, 0.01)
