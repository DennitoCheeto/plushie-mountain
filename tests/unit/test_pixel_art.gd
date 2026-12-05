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


func test_the_things_sheet_has_a_picture_in_every_cell() -> void:
	var picture: Image = PixelArt.image(PixelArt.THINGS)
	assert_eq(picture.get_width(), PixelArt.THING_PICTURES.size() * PixelArt.THING_CELL)
	assert_eq(picture.get_height(), PixelArt.THING_CELL)
	for name: String in PixelArt.THING_PICTURES:
		var cell: Rect2i = PixelArt.thing_cell(name)
		assert_gt(PixelArt.coverage(PixelArt.THINGS, cell), 30, "%s is drawn" % name)


func test_the_mountain_shows_about_30_kinds_of_junk_two_per_kind_of_thing() -> void:
	var shown: Dictionary[String, bool] = {}
	for kind: ThingKind in ThingBook.junk():
		assert_true(PixelArt.JUNK_PICTURES.has(kind.id), "%s has pictures" % kind.id)
		var pictures: Array = PixelArt.JUNK_PICTURES[kind.id]
		assert_eq(pictures.size(), 2, String(kind.id))
		for name: String in pictures:
			assert_true(name in PixelArt.THING_PICTURES, name)
			assert_false(shown.has(name), "%s belongs to one kind only" % name)
			shown[name] = true
	assert_eq(shown.size(), 30)


func test_every_find_heavy_thing_and_the_clock_has_its_own_picture() -> void:
	for kind: ThingKind in FindBook.all():
		assert_true(("find_" + kind.id) in PixelArt.THING_PICTURES, String(kind.id))
	var heavy: Image = PixelArt.image(PixelArt.HEAVY)
	assert_eq(heavy.get_width(), PixelArt.HEAVY_PICTURES.size() * PixelArt.HEAVY_CELL)
	for kind: ThingKind in ThingBook.heavy():
		var cell: Rect2i = PixelArt.heavy_cell(kind.id)
		assert_true(String(kind.id) in PixelArt.HEAVY_PICTURES, String(kind.id))
		assert_gt(PixelArt.coverage(PixelArt.HEAVY, cell), 200, "%s is big" % kind.id)
		var used: Rect2i = heavy.get_region(cell).get_used_rect()
		assert_eq(used.end.y, PixelArt.HEAVY_CELL, "%s stands on the bottom" % kind.id)
	var clock: Image = PixelArt.image(PixelArt.CLOCK)
	assert_eq(clock.get_used_rect().end.y, clock.get_height(), "the clock stands on the bottom")
	assert_gte(clock.get_height(), 2 * PixelArt.THING_CELL, "the clock is tall")


func test_each_shade_step_is_darker_until_the_darkest() -> void:
	var shades: Image = PixelArt.image(PixelArt.SHADES)
	assert_eq(shades.get_width(), PixelArt.PALETTE.size())
	assert_eq(shades.get_height(), PixelArt.SHADE_STEPS)
	for column: int in PixelArt.PALETTE.size():
		var colour: Color = Color(PixelArt.PALETTE[column])
		assert_eq(shades.get_pixel(column, 0).to_html(false), PixelArt.PALETTE[column])
		for steps: int in range(1, PixelArt.SHADE_STEPS):
			var darker: Color = PixelArt.shade(colour, steps)
			var before: Color = PixelArt.shade(colour, steps - 1)
			assert_lte(darker.get_luminance(), before.get_luminance() + 0.001)
		assert_lt(
			PixelArt.shade(colour, PixelArt.SHADE_STEPS - 1).get_luminance(), 0.25, "ends dark"
		)


func test_a_mesh_is_made_of_whole_art_pixels_and_covers_exactly_the_drawn_ones() -> void:
	var cell: Rect2i = PixelArt.thing_cell("car")
	var mesh: ArrayMesh = PixelArt.mesh_of(PixelArt.THINGS, cell)
	var points: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var area: float = 0.0
	for i: int in range(0, points.size(), 3):
		for point: Vector2 in [points[i], points[i + 1], points[i + 2]]:
			assert_almost_eq(fposmod(point.x, PixelArt.ART), 0.0, 0.001)
			assert_almost_eq(fposmod(point.y, PixelArt.ART), 0.0, 0.001)
		area += absf((points[i + 1] - points[i]).cross(points[i + 2] - points[i])) / 2.0
	var drawn: int = PixelArt.coverage(PixelArt.THINGS, cell)
	assert_gt(drawn, 10)
	assert_almost_eq(area, drawn * PixelArt.ART * PixelArt.ART, 0.01)


func test_a_mesh_knows_each_pixels_palette_colour_and_the_edges_the_sun_lights() -> void:
	var cell: Rect2i = PixelArt.thing_cell("fridge")
	var picture: Image = PixelArt.image(PixelArt.THINGS).get_region(cell)
	var arrays: Array = PixelArt.mesh_of(PixelArt.THINGS, cell).surface_get_arrays(0)
	var points: PackedVector2Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var edges: Dictionary[int, int] = {}
	for i: int in range(0, points.size(), 6):
		var index: int = floori(uvs[i].x * PixelArt.PALETTE.size())
		assert_eq(PixelArt.PALETTE[index], colours[i].to_html(false), "UV.x is its colour")
		var edge: int = roundi(uvs[i].y * 2.0)
		edges[edge] = edges.get(edge, 0) + 1
		if edge == PixelArt.Edge.NONE:
			continue
		# A lit pixel is one art pixel wide; the one above it (top) or left of it is empty.
		var corner: Vector2 = points[i] / PixelArt.ART + Vector2(cell.size) / 2.0
		var pixel: Vector2i = Vector2i(roundi(corner.x), roundi(corner.y))
		assert_almost_eq(points[i + 1].x - points[i].x, PixelArt.ART, 0.001, "one pixel")
		var beside: Vector2i = pixel + (Vector2i.UP if edge == PixelArt.Edge.TOP else Vector2i.LEFT)
		var empty: bool = (
			not Rect2i(Vector2i.ZERO, cell.size).has_point(beside)
			or picture.get_pixelv(beside).a < 0.5
		)
		assert_true(empty, "pixel %s faces the sky" % pixel)
	assert_gt(edges.get(PixelArt.Edge.TOP, 0), 3, "the top edge can be lit")
	assert_gt(edges.get(PixelArt.Edge.LEFT, 0), 3, "the left edge too")
