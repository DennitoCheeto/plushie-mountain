extends GutTest
## Spec 05: every sheet the drawing tool wrote uses only the 32 palette colours, has the layout the
## game expects, and turns into meshes of whole art pixels.


func test_every_sheet_uses_only_the_palette_and_no_see_through_pixels() -> void:
	for sheet: String in PixelArt.SHEETS:
		var picture: Image = PixelArt.image(sheet)
		var strangers: Dictionary[String, int] = {}
		var half_seen: int = 0
		# Each colour is looked at once: the sky's pictures have hundreds of thousands of pixels.
		var counts: Dictionary[Color, int] = {}
		for y: int in picture.get_height():
			for x: int in picture.get_width():
				var colour: Color = picture.get_pixel(x, y)
				counts[colour] = counts.get(colour, 0) + 1
		for colour: Color in counts:
			if colour.a8 == 0:
				continue
			if colour.a8 != 255:
				half_seen += counts[colour]
			var code: String = colour.to_html(false)
			if not code in PixelArt.PALETTE:
				strangers[code] = strangers.get(code, 0) + counts[colour]
		assert_eq(strangers.size(), 0, "%s: colours outside Endesga 32: %s" % [sheet, strangers])
		assert_eq(half_seen, 0, "%s: a pixel is either there or not" % sheet)


func test_the_palette_has_32_different_colours() -> void:
	var seen: Dictionary[String, bool] = {}
	for code: String in PixelArt.PALETTE:
		seen[code] = true
	assert_eq(seen.size(), 32)


func test_the_raccoon_sheet_has_every_frame_of_every_kind_and_nothing_more() -> void:
	var picture: Image = PixelArt.image(PixelArt.RACCOONS)
	var cell: Vector2i = PixelArt.RACCOON_CELL
	assert_eq(picture.get_width(), PixelArt.RACCOON_COLUMNS * cell.x)
	assert_eq(picture.get_height(), PixelArt.Kind.size() * PixelArt.Anim.size() * cell.y)
	assert_eq(PixelArt.FRAMES.size(), PixelArt.Anim.size(), "a frame count for every animation")
	for kind: int in PixelArt.Kind.size():
		for anim: int in PixelArt.Anim.size():
			for column: int in PixelArt.RACCOON_COLUMNS:
				var row: int = kind * PixelArt.Anim.size() + anim
				var used: bool = (
					picture
					. get_region(Rect2i(Vector2i(column, row) * cell, cell))
					. get_used_rect()
					. has_area()
				)
				var wanted: bool = column < PixelArt.FRAMES[anim]
				assert_eq(used, wanted, "kind %d, animation %d, frame %d" % [kind, anim, column])


func test_the_foreman_has_every_frame_stands_on_his_feet_and_wears_a_white_hard_hat() -> void:
	var picture: Image = PixelArt.image(PixelArt.FOREMAN)
	var cell: Vector2i = PixelArt.FOREMAN_CELL
	assert_eq(picture.get_width(), PixelArt.FOREMAN_COLUMNS * cell.x)
	assert_eq(picture.get_height(), Mascot.Anim.size() * cell.y)
	assert_eq(PixelArt.FOREMAN_FRAMES.size(), Mascot.Anim.size(), "a frame count for each")
	for anim: int in Mascot.Anim.size():
		for column: int in PixelArt.FOREMAN_COLUMNS:
			var region: Image = picture.get_region(Rect2i(Vector2i(column, anim) * cell, cell))
			var used: Rect2i = region.get_used_rect()
			var wanted: bool = column < PixelArt.FOREMAN_FRAMES[anim]
			assert_eq(used.has_area(), wanted, "animation %d, frame %d" % [anim, column])
			if not wanted:
				continue
			assert_almost_eq(
				used.end.y, PixelArt.FOREMAN_FOOT.y + 1, 1, "feet %d %d" % [anim, column]
			)
			# The top of his head is the hard hat: white, unlike the smashers' yellow helmets.
			var top: int = used.position.y + 2
			var white: int = 0
			for x: int in cell.x:
				white += int(region.get_pixel(x, top).to_html(false) in ["ffffff", "c0cbdc"])
			assert_gt(white, 0, "hard hat %d %d" % [anim, column])


func test_a_raccoon_stands_on_its_feet_in_every_frame() -> void:
	var picture: Image = PixelArt.image(PixelArt.RACCOONS)
	var cell: Vector2i = PixelArt.RACCOON_CELL
	for frame: int in PixelArt.RACCOON_COLUMNS * PixelArt.Kind.size() * PixelArt.Anim.size():
		var at: Vector2i = Vector2i(
			frame % PixelArt.RACCOON_COLUMNS, frame / PixelArt.RACCOON_COLUMNS
		)
		var used: Rect2i = picture.get_region(Rect2i(at * cell, cell)).get_used_rect()
		if not used.has_area():
			continue
		assert_almost_eq(used.end.y, PixelArt.RACCOON_FOOT.y + 1, 1, "frame %d" % frame)


func test_each_kind_wears_its_own_gear_colour() -> void:
	# The middle colour of each kind's vest, shirt or suit, at the belly.
	var gear: Dictionary[PixelArt.Kind, String] = {
		PixelArt.Kind.HAULER: "f77622",
		PixelArt.Kind.SMASHER: "0099db",
		PixelArt.Kind.BUILDER: "ff0044",
		PixelArt.Kind.DAREDEVIL: "a22633",
	}
	var picture: Image = PixelArt.image(PixelArt.RACCOONS)
	var belly: Vector2i = PixelArt.RACCOON_FOOT + Vector2i(0, -3)
	for kind: PixelArt.Kind in gear:
		var frame: int = PixelArt.raccoon_frame(kind, PixelArt.Anim.IDLE, 0)
		var at: Vector2i = _cell_of(frame).position + belly
		assert_eq(picture.get_pixel(at.x, at.y).to_html(false), gear[kind], "kind %d" % kind)


func test_each_smasher_tool_has_its_own_pictures() -> void:
	var seen: Dictionary[PackedByteArray, int] = {}
	for kind: int in range(PixelArt.Kind.SMASHER, PixelArt.Kind.SMASHER_DRILL + 1):
		for anim: PixelArt.Anim in [PixelArt.Anim.WALK, PixelArt.Anim.WORK]:
			var frame: int = PixelArt.raccoon_frame(kind, anim, PixelArt.WORK_HIT)
			var picture: Image = PixelArt.image(PixelArt.RACCOONS).get_region(_cell_of(frame))
			assert_false(
				seen.has(picture.get_data()),
				"kind %d looks like kind %d" % [kind, seen.get(picture.get_data(), -1)]
			)
			seen[picture.get_data()] = kind


func _cell_of(frame: int) -> Rect2i:
	var at: Vector2i = Vector2i(frame % PixelArt.RACCOON_COLUMNS, frame / PixelArt.RACCOON_COLUMNS)
	return Rect2i(at * PixelArt.RACCOON_CELL, PixelArt.RACCOON_CELL)


func test_frames_count_on_and_wrap_around_within_their_animation() -> void:
	var walk: int = PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, PixelArt.Anim.WALK, 0)
	assert_eq(walk, (PixelArt.Kind.SMASHER * PixelArt.Anim.size()) * PixelArt.RACCOON_COLUMNS)
	assert_eq(PixelArt.raccoon_frame(PixelArt.Kind.SMASHER, PixelArt.Anim.WALK, 9), walk + 1)
	var idle: int = PixelArt.raccoon_frame(PixelArt.Kind.HAULER, PixelArt.Anim.IDLE, 0)
	assert_eq(PixelArt.raccoon_frame(PixelArt.Kind.HAULER, PixelArt.Anim.IDLE, 2), idle)


func test_the_bear_and_golem_sheets_have_every_frame_and_nothing_more() -> void:
	for sheet: PixelArt.Sheet in [PixelArt.bear_sheet, PixelArt.golem_sheet]:
		var picture: Image = PixelArt.image(sheet.path)
		assert_eq(picture.get_width(), sheet.columns * sheet.cell.x, sheet.path)
		assert_eq(picture.get_height(), sheet.rows() * sheet.cell.y, sheet.path)
		for row: int in sheet.anims.size():
			var anim: int = sheet.anims[row]
			for column: int in sheet.columns:
				var cell: Rect2i = Rect2i(Vector2i(column, row) * sheet.cell, sheet.cell)
				var used: Rect2i = picture.get_region(cell).get_used_rect()
				var wanted: bool = column < sheet.count(anim)
				assert_eq(used.has_area(), wanted, "%s %d %d" % [sheet.path, anim, column])
				if wanted:
					assert_eq(used.end.y, sheet.foot.y + 1, "stands on its feet: %d" % column)
	for anim: PixelArt.Anim in [PixelArt.Anim.WORK, PixelArt.Anim.CHEER]:
		assert_true(PixelArt.bear_sheet.has(anim))
		assert_true(PixelArt.golem_sheet.has(anim))
	assert_true(PixelArt.bear_sheet.has(PixelArt.Anim.BONK), "a bear can be bonked")
	assert_true(PixelArt.bear_sheet.has(PixelArt.Anim.RIDE), "a bear rides lifts")
	assert_false(PixelArt.golem_sheet.has(PixelArt.Anim.BONK), "a golem never is")


func test_the_golem_has_four_different_puffs_of_smoke_and_shut_eyes() -> void:
	var sheet: PixelArt.Sheet = PixelArt.golem_sheet
	var picture: Image = PixelArt.image(sheet.path)
	var seen: Dictionary[PackedByteArray, bool] = {}
	for index: int in PixelArt.GOLEM_SMOKE_FRAMES + 1:
		var frame: int = sheet.extra(index)
		var at: Vector2i = Vector2i(frame % sheet.columns, frame / sheet.columns)
		var cell: Image = picture.get_region(Rect2i(at * sheet.cell, sheet.cell))
		assert_true(cell.get_used_rect().has_area(), "picture %d is drawn" % index)
		seen[cell.get_data()] = true
	assert_eq(seen.size(), PixelArt.GOLEM_SMOKE_FRAMES + 1, "no two the same")


func test_the_bear_wears_purple_overalls() -> void:
	var sheet: PixelArt.Sheet = PixelArt.bear_sheet
	var frame: int = sheet.frame(0, PixelArt.Anim.IDLE, 0)
	var at: Vector2i = Vector2i(frame % sheet.columns, frame / sheet.columns)
	var picture: Image = PixelArt.image(sheet.path).get_region(Rect2i(at * sheet.cell, sheet.cell))
	var purple: int = 0
	for y: int in sheet.cell.y:
		for x: int in sheet.cell.x:
			purple += int(picture.get_pixel(x, y).to_html(false) in ["68386c", "b55088"])
	assert_gt(purple, 100, "overalls")


func test_every_vehicle_part_has_a_picture_in_every_cell() -> void:
	var digger_rows: int = ceili(float(PixelArt.DIGGER_ANGLE_COUNT) / PixelArt.ARM_COLUMNS)
	var parts: Array[Array] = [
		[PixelArt.CART, PixelArt.CART_CELL, Vector2i(2, PixelArt.CART_ROWS)],
		[PixelArt.PUFF, PixelArt.PUFF_CELL, Vector2i(PixelArt.PUFF_FRAMES, 2)],
		[PixelArt.TRUCK, PixelArt.TRUCK_CELL, Vector2i(PixelArt.TRUCK_COLUMNS, 6)],
		[
			PixelArt.TRUCK_BED,
			PixelArt.BED_CELL,
			Vector2i(PixelArt.HEAP_STEPS + 1 + 2 * PixelArt.TIP_PICTURES, 3)
		],
		[PixelArt.DIGGER, PixelArt.DIGGER_CELL, Vector2i(PixelArt.DIGGER_COLUMNS, 1)],
		[PixelArt.DIGGER_ARM, PixelArt.ARM_CELL, Vector2i(PixelArt.ARM_COLUMNS, digger_rows)],
		[PixelArt.BUCKET, PixelArt.BUCKET_CELL, Vector2i(Digger.Scoop.size(), 3)],
		[PixelArt.CATAPULT, PixelArt.CATAPULT_CELL, Vector2i(2, 2)],
		[
			PixelArt.CATAPULT_ARM,
			PixelArt.THROW_CELL,
			Vector2i(PixelArt.CATAPULT_ANGLE_COUNT, PixelArt.CATAPULT_ARMS.size())
		],
	]
	assert_eq(PixelArt.TRUCK_BEDS.size(), 3)
	for part: Array in parts:
		var picture: Image = PixelArt.image(part[0])
		var cell: Vector2i = part[1]
		var grid: Vector2i = part[2]
		assert_eq(picture.get_size(), cell * grid, part[0])
		for row: int in grid.y:
			for column: int in grid.x:
				if (
					part[0] == PixelArt.DIGGER_ARM
					and row * grid.x + column >= PixelArt.DIGGER_ANGLE_COUNT
				):
					continue
				var region: Rect2i = Rect2i(Vector2i(column, row) * cell, cell)
				var used: bool = picture.get_region(region).get_used_rect().has_area()
				assert_true(used, "%s %d %d" % [part[0], column, row])


func test_vehicles_and_the_cart_stand_on_their_wheels() -> void:
	var standing: Array[Array] = [
		[PixelArt.CART, PixelArt.CART_CELL, PixelArt.CART_FOOT],
		[PixelArt.TRUCK, PixelArt.TRUCK_CELL, PixelArt.TRUCK_FOOT],
		[PixelArt.DIGGER, PixelArt.DIGGER_CELL, PixelArt.DIGGER_FOOT],
		[PixelArt.CATAPULT, PixelArt.CATAPULT_CELL, PixelArt.CATAPULT_FOOT],
	]
	for part: Array in standing:
		var picture: Image = PixelArt.image(part[0])
		var cell: Vector2i = part[1]
		var foot: Vector2i = part[2]
		for row: int in picture.get_height() / cell.y:
			for column: int in picture.get_width() / cell.x:
				var region: Rect2i = Rect2i(Vector2i(column, row) * cell, cell)
				var used: Rect2i = picture.get_region(region).get_used_rect()
				assert_eq(used.end.y, foot.y + 1, "%s %d %d" % [part[0], column, row])


## Each picture of an arm points where its angle says: the middle of its pixels lies that way
## from the pivot.
func test_the_arms_are_drawn_at_their_angles() -> void:
	var arms: Array[Array] = [
		[
			PixelArt.DIGGER_ARM,
			PixelArt.ARM_CELL,
			PixelArt.ARM_PIVOT,
			PixelArt.ARM_COLUMNS,
			PixelArt.DIGGER_ANGLES,
			PixelArt.DIGGER_ANGLE_COUNT
		],
		[
			PixelArt.CATAPULT_ARM,
			PixelArt.THROW_CELL,
			PixelArt.THROW_PIVOT,
			PixelArt.CATAPULT_ANGLE_COUNT,
			PixelArt.CATAPULT_ANGLES,
			PixelArt.CATAPULT_ANGLE_COUNT
		],
	]
	for arm: Array in arms:
		var picture: Image = PixelArt.image(arm[0])
		var cell: Vector2i = arm[1]
		var pivot: Vector2i = arm[2]
		var columns: int = arm[3]
		for index: int in arm[5]:
			var at: Vector2i = Vector2i(index % columns, index / columns) * cell
			var middle: Vector2 = Vector2.ZERO
			var count: int = 0
			for y: int in cell.y:
				for x: int in cell.x:
					if picture.get_pixel(at.x + x, at.y + y).a > 0.5:
						middle += Vector2(x, y) - Vector2(pivot)
						count += 1
			var angle: float = PixelArt.picture_angle(index, arm[4], arm[5])
			var off: float = absf(angle_difference(middle.angle(), angle))
			assert_lt(off, 0.25, "%s picture %d points at %.2f" % [arm[0], index, middle.angle()])


func test_an_angle_picks_the_closest_picture() -> void:
	var angles: Vector2 = Vector2(-1.0, 2.0)
	assert_eq(PixelArt.angle_picture(-1.0, angles, 4), 0)
	assert_eq(PixelArt.angle_picture(0.1, angles, 4), 1)
	assert_eq(PixelArt.angle_picture(1.6, angles, 4), 3)
	assert_eq(PixelArt.angle_picture(-3.0, angles, 4), 0, "never past the first")
	assert_eq(PixelArt.angle_picture(5.0, angles, 4), 3, "or the last")
	assert_almost_eq(PixelArt.picture_angle(1, angles, 4), 0.0, 0.001)


## The heap grows with each step; tipping lifts the front of the bed.
func test_the_truck_bed_fills_up_and_tips() -> void:
	var picture: Image = PixelArt.image(PixelArt.TRUCK_BED)
	var cell: Vector2i = PixelArt.BED_CELL
	for row: int in PixelArt.TRUCK_BEDS.size():
		var tops: Array[int] = []
		var pixels: Array[int] = []
		for column: int in PixelArt.HEAP_STEPS + 1 + 2 * PixelArt.TIP_PICTURES:
			var region: Image = picture.get_region(Rect2i(Vector2i(column, row) * cell, cell))
			tops.append(region.get_used_rect().position.y)
			var drawn: int = 0
			for y: int in cell.y:
				for x: int in cell.x:
					drawn += int(region.get_pixel(x, y).a > 0.5)
			pixels.append(drawn)
		for step: int in PixelArt.HEAP_STEPS:
			assert_gt(pixels[step + 1], pixels[step], "bed %d: step %d adds things" % [row, step])
		var empty_tip: int = PixelArt.HEAP_STEPS + PixelArt.TIP_PICTURES
		for step: int in range(1, PixelArt.TIP_PICTURES):
			assert_lt(tops[empty_tip + step + 1], tops[empty_tip + step], "higher and higher")
		assert_lt(tops[empty_tip + 1], tops[0], "the tipped front is higher than the bed")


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


func test_every_building_has_its_frames_standing_and_four_build_steps() -> void:
	for kind: StringName in PixelArt.BUILDINGS:
		var info: Array = PixelArt.BUILDINGS[kind]
		var cell: Vector2i = info[1]
		var frames: int = info[2]
		var columns: int = PixelArt.building_columns(kind)
		var picture: Image = PixelArt.image(info[0])
		assert_eq(picture.get_size(), cell * Vector2i(columns, 2), kind)
		var seen: Dictionary[PackedByteArray, bool] = {}
		for row: int in 2:
			for column: int in columns:
				var used: Rect2i = (
					picture.get_region(Rect2i(Vector2i(column, row) * cell, cell)).get_used_rect()
				)
				var wanted: bool = column < (frames if row == 0 else PixelArt.BUILD_STEPS)
				assert_eq(used.has_area(), wanted, "%s %d %d" % [kind, row, column])
				if wanted:
					assert_eq(
						used.end.y, cell.y, "%s stands on its foot: %d %d" % [kind, row, column]
					)
					seen[picture.get_region(Rect2i(Vector2i(column, row) * cell, cell)).get_data()] = true
		assert_eq(seen.size(), frames + PixelArt.BUILD_STEPS, "%s: every picture moves on" % kind)


func test_each_build_step_shows_more_of_the_building_in_scaffolding() -> void:
	for kind: StringName in PixelArt.BUILDINGS:
		var info: Array = PixelArt.BUILDINGS[kind]
		var cell: Vector2i = info[1]
		var picture: Image = PixelArt.image(info[0])
		var standing: Image = picture.get_region(Rect2i(Vector2i.ZERO, cell))
		var columns: int = PixelArt.building_columns(kind)
		var before: int = -1
		for step: int in PixelArt.BUILD_STEPS:
			var built: Image = picture.get_region(Rect2i(Vector2i(step, 1) * cell, cell))
			var same: int = 0
			var scaffold: int = 0
			for y: int in cell.y:
				for x: int in cell.x:
					var colour: Color = built.get_pixel(x, y)
					same += int(colour.a8 > 0 and colour == standing.get_pixel(x, y))
					scaffold += int(colour.to_html(false) == "b86f50")
			assert_gt(same, before, "%s: step %d shows more of it" % [kind, step])
			assert_gt(scaffold, 20, "%s: step %d stands in scaffolding" % [kind, step])
			before = same
		assert_eq(columns, maxi(info[2], PixelArt.BUILD_STEPS))


func test_the_press_grows_into_ever_bigger_car_crushers() -> void:
	var picture: Image = PixelArt.image(PixelArt.PRESS)
	var cell: Vector2i = PixelArt.PRESS_CELL
	var widths: Array[int] = []
	for level: int in PixelArt.PRESS_WIDTHS.size():
		var seen: Dictionary[PackedByteArray, bool] = {}
		for frame: int in PixelArt.PRESS_FRAMES:
			var one: Image = picture.get_region(Rect2i(Vector2i(frame, level) * cell, cell))
			assert_eq(one.get_used_rect().end.y, cell.y, "stands on its foot")
			seen[one.get_data()] = true
		assert_eq(seen.size(), PixelArt.PRESS_FRAMES, "level %d: four pictures of pressing" % level)
		widths.append(
			picture.get_region(Rect2i(Vector2i(0, level) * cell, cell)).get_used_rect().size.x
		)
	for level: int in range(1, widths.size()):
		assert_gt(widths[level], widths[level - 1], "level %d is bigger" % level)


func test_the_string_lights_reach_the_next_pole() -> void:
	var picture: Image = PixelArt.image(PixelArt.LIGHTS)
	var cell: Vector2i = PixelArt.LIGHTS_CELL
	for row: int in PixelArt.LIGHT_SPANS.size():
		var used: Rect2i = picture.get_region(Rect2i(Vector2i(0, row) * cell, cell)).get_used_rect()
		var reach: int = used.end.x - PixelArt.LIGHTS_FOOT.x
		assert_almost_eq(reach, PixelArt.LIGHT_SPANS[row], 2, "row %d" % row)
		assert_almost_eq(
			PixelArt.LIGHT_SPANS[row] * PixelArt.ART, Camp.LANTERNS_APART / (row + 1), 0.1
		)


func test_the_font_has_a_letter_for_every_character_and_each_is_outlined() -> void:
	var sheet: Image = PixelArt.image(PixelArt.FONT)
	var count: int = PixelArt.FONT_CHARS.length()
	assert_eq(sheet.get_size(), PixelArt.FONT_CELL * Vector2i(count, 1))
	for i: int in count:
		var width: int = PixelFont.width_of(i)
		if PixelArt.FONT_CHARS[i] == " ":
			assert_eq(width, 0, "the space is empty")
			continue
		assert_between(width, 3, PixelArt.FONT_CELL.x, PixelArt.FONT_CHARS[i])
		# The first column is outline only: white never touches the cell's edge.
		for y: int in PixelArt.FONT_CELL.y:
			var colour: Color = sheet.get_pixel(i * PixelArt.FONT_CELL.x, y)
			assert_ne(colour.to_html(false), "ffffff", PixelArt.FONT_CHARS[i])


func test_the_font_draws_at_whole_pixels_and_lays_letters_one_pixel_apart() -> void:
	var font: FontFile = PixelFont.font()
	assert_eq(font.fixed_size, PixelFont.HEIGHT)
	assert_eq(font.fixed_size_scale_mode, TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY)
	assert_false(font.allow_system_fallback, "no letter from another font")
	var size: int = PixelFont.size(2)
	assert_eq(font.get_height(size), PixelFont.HEIGHT * 2.0)
	# "il": i is 1 wide, l 2 wide, each followed by one empty pixel.
	assert_eq(font.get_string_size("il", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, (2 + 3) * 2.0)
	assert_true(PixelFont.can_write("Buy · 1.2K diamonds (level 3/3)!"))
	assert_false(PixelFont.can_write("Café"))


func test_frames_icons_and_tree_nodes_have_the_layout_the_game_expects() -> void:
	var frame: int = PixelArt.FRAME * PixelArt.UI_SCALE
	assert_eq(
		PixelArt.image(PixelArt.UI_FRAMES).get_size(),
		Vector2i(frame * PixelArt.FRAME_NAMES.size(), frame)
	)
	var icon: int = PixelArt.ICON * PixelArt.UI_SCALE
	assert_eq(
		PixelArt.image(PixelArt.ICONS).get_size(), Vector2i(icon * PixelArt.ICON_NAMES.size(), icon)
	)
	var node: int = PixelArt.NODE * PixelArt.UI_SCALE
	assert_eq(PixelArt.image(PixelArt.NODES).get_size(), Vector2i(node * 6, node))
	# Every icon and frame has something in it.
	for i: int in PixelArt.ICON_NAMES.size():
		var used: Rect2i = (
			PixelArt
			. image(PixelArt.ICONS)
			. get_region(Rect2i(i * icon, 0, icon, icon))
			. get_used_rect()
		)
		assert_gt(used.size.x * 2, icon, PixelArt.ICON_NAMES[i])
	for i: int in PixelArt.FRAME_NAMES.size():
		var corner: Color = PixelArt.image(PixelArt.UI_FRAMES).get_pixel(i * frame + frame - 18, 0)
		assert_eq(corner.to_html(false), "181425", "%s has a dark edge" % PixelArt.FRAME_NAMES[i])


## Spec 06 §8: an icon per tree node and a picture per milestone, each with its silhouette below;
## the big node's pictures and its gold frame.
func test_tree_icons_milestones_and_big_nodes_have_the_layout_the_game_expects() -> void:
	for sheet: Array in [
		[PixelArt.TREE_ICONS, PixelArt.TREE_ICON, PixelArt.TREE_ICON_NAMES],
		[PixelArt.MILESTONES, PixelArt.MILESTONE, PixelArt.MILESTONE_NAMES],
	]:
		var image: Image = PixelArt.image(sheet[0])
		var cell: int = sheet[1] * PixelArt.UI_SCALE
		var names: PackedStringArray = sheet[2]
		assert_eq(image.get_size(), Vector2i(cell * names.size(), cell * 2), sheet[0])
		for i: int in names.size():
			var lit: Image = image.get_region(Rect2i(i * cell, 0, cell, cell))
			var dark: Image = image.get_region(Rect2i(i * cell, cell, cell, cell))
			assert_gt(lit.get_used_rect().size.x * 2, cell, names[i] + " fills its cell")
			assert_eq(dark.get_used_rect(), lit.get_used_rect(), names[i] + ": same outline")
			var colours: Dictionary[String, bool] = {}
			for y: int in range(0, cell, PixelArt.UI_SCALE):
				for x: int in range(0, cell, PixelArt.UI_SCALE):
					if dark.get_pixel(x, y).a > 0.0:
						colours[dark.get_pixel(x, y).to_html(false)] = true
			assert_eq(colours.size(), 1, names[i] + ": the silhouette is one flat colour")
	var big: int = PixelArt.BIG_NODE * PixelArt.UI_SCALE
	var nodes: Image = PixelArt.image(PixelArt.BIG_NODES)
	assert_eq(nodes.get_size(), Vector2i(big * (PixelArt.BIG_FRAME + 1), big))
	# Twice the small node, and the gold frame round it is gold.
	assert_gte(PixelArt.BIG_RADIUS + PixelArt.BIG_FRAME_WIDTH, PixelArt.NODE_RADIUS * 2)
	var middle: int = big / 2
	var band: int = (PixelArt.BIG_RADIUS + 1) * PixelArt.UI_SCALE
	var gold: Color = nodes.get_pixel(PixelArt.BIG_FRAME * big + middle + 30, middle - band)
	assert_eq(gold.to_html(false), "feae34", "the frame is gold")
