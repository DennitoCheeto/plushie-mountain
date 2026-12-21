class_name Backdrop
extends Node2D
## The dusk junkyard (spec 05 §8): a dithered sky with stars and a low sun, far junk heaps, cranes
## and power lines behind the world, and the packed earth with the road from home to the mountain in
## it. All pixel art from `tools/art/scenery.js`.
## The sky sits behind the world, its horizon always on the ground line. Sky, stars and the one sun
## (spec 08 §7) stand still when the view moves; the heaps slide a little (they are far away). Its
## art pixels are as big as the world's, on whole screen pixels, but never smaller than one screen
## pixel. The ground and the road belong to the world; the road shows its level (`show_road`).
## Both follow the digging (spec 08b §6): the road leads to the face until the shaft is dug, then to the
## shaft's edge. Over the dug pit there is no ground any more: its back wall of darker earth starts under
## the walkway and goes down to the pit's bottom.

const SCREEN: Vector2 = Vector2(1920, 1080)
## The strip of earth (`PixelArt.GROUND`) that starts this many strips below the surface: the first has
## the surface, the last goes on for ever.
const EARTH_FROM: PackedInt32Array = [0, 1, 2, 12, 36]
## Every strip starts somewhere else in its picture, by this many pixels more than the one above, so that
## no stone stands under itself (a multiple of the dither).
const EARTH_SHIFT: int = 172
## The ground line, where the dirt starts and the sky's horizon sits: this far above `ground_y`.
const GROUND_LINE_ABOVE: float = 16.0
## The road's top lies this far below the ground line.
const ROAD_BELOW: float = 8.0
## The heaps move this much of what the world moves on screen.
const PARALLAX: float = 0.2
## The middle of the sun stands this far across the screen.
const SUN_ACROSS: float = 0.2
## Above the sky's bands: their top colour.
const TOP: Color = Color("#262b44")
## The earth from so far away that its stones would only flicker.
const FAR_EARTH: Color = Color("#3e2731")
## Between the horizon and the walkway over the dug pit: the near heaps' colour goes on.
const OVER_PIT: Color = Color("#181425")

var ground_y: float
## Where the road starts (home).
var road_from: float
## The quarry and the mountain, for what was dug away.
var pit: Pit
var grid: MountainGrid
## The road; `Main` puts it into the world in front of the mountain, as it leads over what is dug flat.
var road: Sprite2D
## The road's next level while the builders lay it (spec 08b §7): from home as far as they got.
var laying: Sprite2D
## Screen units (of the 1920x1080 view) per art pixel of the sky.
var sky_pixel: float = PixelArt.ART

var _sky: Sprite2D
var _stars: Sprite2D
var _sun: Sprite2D
var _heaps: Sprite2D
var _screen_scale: float = 1.0


func _init(new_ground_y: float, new_road_from: float, new_pit: Pit, new_grid: MountainGrid) -> void:
	ground_y = new_ground_y
	road_from = new_road_from
	pit = new_pit
	grid = new_grid
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	road = _strip(PixelArt.ROAD)
	road.region_rect.size.y = PixelArt.ROAD_TALL
	road.scale = Vector2.ONE * PixelArt.ART
	road.position = Vector2(snappedf(road_from, PixelArt.ART), ground_line() + ROAD_BELOW)
	laying = _strip(PixelArt.ROAD)
	laying.visible = false
	road.add_child(laying)
	_lay_road()


func _ready() -> void:
	# Behind the world, so that it does not zoom with the view.
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var above: ColorRect = ColorRect.new()
	above.color = TOP
	above.size = SCREEN
	above.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(above)
	_sky = _strip(PixelArt.SKY)
	layer.add_child(_sky)
	_stars = _strip(PixelArt.STARS)
	layer.add_child(_stars)
	_sun = _strip(PixelArt.SUN)
	layer.add_child(_sun)
	_heaps = _strip(PixelArt.HEAPS)
	layer.add_child(_heaps)
	_place_sky()


## The road looks like its level in the tree: 0 dirt, 1 gravel, 2 paved.
func show_road(level: int) -> void:
	var strip: int = clampi(level, 0, PixelArt.ROAD_LEVELS - 1)
	road.region_rect.position.y = strip * PixelArt.ROAD_TALL


## Spec 08b §7 (A9): the builders lay the road's next level from home towards the mountain; `share` (0..1)
## of it is laid. Below 0: nobody lays the road.
func lay_road(share: float) -> void:
	laying.visible = share >= 0.0
	if not laying.visible:
		return
	var strip: int = clampi(road_level() + 1, 0, PixelArt.ROAD_LEVELS - 1)
	laying.region_rect = Rect2(
		0.0, strip * PixelArt.ROAD_TALL, roundf(road.region_rect.size.x * share), PixelArt.ROAD_TALL
	)


## The world x the builders laying the road have got to (`lay_road`): `share` of the way to its end.
func laid_to(share: float) -> float:
	return lerpf(road.position.x, road_to(), clampf(share, 0.0, 1.0))


## The level the road shows now.
func road_level() -> int:
	return int(road.region_rect.position.y) / PixelArt.ROAD_TALL


## Where the road ends (world x): at the mountain's face, or at the edge of the shaft once there is one
## (the walkway goes on from there).
func road_to() -> float:
	return pit.face_x(grid, 0) if not pit.is_dug() else pit.shaft_left()


## From where to where (world x) there is no ground any more: from the shaft to the mountain's far end;
## an empty span while nothing is dug. The mountain stands in front of what is not dug yet.
func pit_span() -> Vector2:
	if not pit.is_dug():
		return Vector2.ZERO
	return Vector2(pit.shaft_left(), grid.rules.face_x + grid.rules.columns * grid.rules.cell)


## The strip of `PixelArt.GROUND` drawn `below` strips under the surface, in the back wall of the pit one
## darker.
static func earth_strip(below: int, in_pit: bool = false) -> int:
	var strip: int = EARTH_FROM.bsearch(below + 1) - 1
	return mini(strip + int(in_pit), PixelArt.GROUND_STRIPS - 1)


func _lay_road() -> void:
	road.region_rect.size.x = maxf(0.0, roundf((road_to() - road.position.x) / PixelArt.ART))


## Where the sun is drawn, on the screen of the 1920x1080 view.
func sun_rect() -> Rect2:
	return Rect2(_sun.position, _sun.region_rect.size * sky_pixel)


## How many screens (of now) the heaps are wide: 1 or more, and nothing in them shows twice.
func heaps_screens() -> float:
	return _heaps.texture.get_size().x * sky_pixel / SCREEN.x


## The window is `screen_scale` times the size of 1920x1080.
func fit(screen_scale: float) -> void:
	_screen_scale = screen_scale
	if _sky != null:
		_place_sky()


## Where the dirt starts (world y).
func ground_line() -> float:
	return snappedf(ground_y - GROUND_LINE_ABOVE, PixelArt.ART)


## The screen point (of the 1920x1080 view) where the sky's horizon is drawn.
func horizon() -> Vector2:
	return _sky.position + Vector2(0, _sky.region_rect.size.y * sky_pixel)


func _process(_delta: float) -> void:
	_place_sky()
	_lay_road()
	queue_redraw()


## Puts the sky's horizon on the ground line wherever the view is, on whole screen pixels.
func _place_sky() -> void:
	var view: Transform2D = get_viewport().get_canvas_transform()
	var pixels: float = maxf(1.0, roundf(view.x.x * PixelArt.ART * _screen_scale))
	if not is_equal_approx(pixels / _screen_scale, sky_pixel) or _sky.scale.x != sky_pixel:
		_size_sky(pixels / _screen_scale)
	var line: float = (view * Vector2(0, ground_line())).y
	var tall: float = _sky.region_rect.size.y
	var top: float = roundf((line - tall * sky_pixel) * _screen_scale) / _screen_scale
	_sky.position = Vector2(0, top)
	_heaps.position = Vector2(0, top + (tall - _heaps.region_rect.size.y) * sky_pixel)
	_heaps.region_rect.position.x = roundf(-view.origin.x * PARALLAX / sky_pixel)
	_sun.position.y = top + (tall - PixelArt.SUN_ABOVE - _sun.region_rect.size.y) * sky_pixel
	_stars.position.y = (
		top + (tall - PixelArt.STARS_ABOVE - _stars.region_rect.size.y) * sky_pixel
	)


func _size_sky(pixel: float) -> void:
	sky_pixel = pixel
	var across: float = SCREEN.x / sky_pixel
	for strip: Sprite2D in [_sky, _stars, _sun, _heaps]:
		strip.scale = Vector2.ONE * sky_pixel
	for strip: Sprite2D in [_sky, _stars, _heaps]:
		strip.region_rect.size.x = ceilf(across) + 1.0
	# As many whole tiles of stars as reach from over the horizon past the top of the screen.
	var tile: float = _stars.texture.get_size().y
	_stars.region_rect.size.y = ceilf(SCREEN.y / sky_pixel / tile) * tile
	var left: float = across * SUN_ACROSS - _sun.region_rect.size.x / 2.0
	_sun.position.x = snappedf(left, PixelArt.SKY_DITHER) * sky_pixel


## A picture that repeats to the side, drawn with sharp pixels from its top left corner.
func _strip(sheet: String) -> Sprite2D:
	var strip: Sprite2D = Sprite2D.new()
	strip.texture = PixelArt.texture(sheet)
	strip.centered = false
	strip.region_enabled = true
	strip.region_rect = Rect2(Vector2.ZERO, Vector2(strip.texture.get_size()))
	strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return strip


## The earth in view: the ground on both sides of the pit and under it, and the pit's back wall.
func _draw() -> void:
	var view: Rect2 = (
		get_viewport().get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, SCREEN)
	)
	# The world may shake.
	view = view.grow(PixelArt.ART * 16.0)
	var line: float = ground_line()
	var span: Vector2 = pit_span()
	if span == Vector2.ZERO:
		_draw_earth(view, Rect2(view.position.x, line, view.size.x, view.end.y - line), false)
		return
	var bottom: float = ground_y + grid.rules.pit_rows * grid.rules.cell
	var wall: float = ground_y + Shaft.PLANK_BELOW
	_draw_earth(
		view, Rect2(view.position.x, line, span.x - view.position.x, view.end.y - line), false
	)
	_draw_earth(view, Rect2(span.y, line, view.end.x - span.y, view.end.y - line), false)
	_draw_earth(view, Rect2(span.x, bottom, span.y - span.x, view.end.y - bottom), false)
	_draw_earth(view, Rect2(span.x, wall, span.y - span.x, bottom - wall), true)
	var gap: Rect2 = Rect2(span.x, line, span.y - span.x, wall - line).intersection(view)
	if gap.has_area():
		draw_rect(gap, OVER_PIT)


## The part of `area` in view, strip by strip.
func _draw_earth(view: Rect2, area: Rect2, in_pit: bool) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var seen: Rect2 = area.intersection(view)
	if not seen.has_area():
		return
	if not _shows_stones():
		draw_rect(seen, FAR_EARTH)
		return
	# On whole art pixels.
	var from: Vector2 = (seen.position / PixelArt.ART).round()
	var to: Vector2 = (seen.end / PixelArt.ART).round()
	var line: float = ground_line() / PixelArt.ART
	var ground: Texture2D = PixelArt.texture(PixelArt.GROUND)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelArt.ART)
	var tall: int = PixelArt.GROUND_TALL
	for below: int in range(floori((from.y - line) / tall), ceili((to.y - line) / tall)):
		var top: float = maxf(from.y, line + below * tall)
		var end: float = minf(to.y, line + (below + 1) * tall)
		var picture_y: float = earth_strip(below, in_pit) * tall + top - line - below * tall
		var size: Vector2 = Vector2(to.x - from.x, end - top)
		draw_texture_rect_region(
			ground,
			Rect2(Vector2(from.x, top), size),
			Rect2(Vector2(from.x + below * EARTH_SHIFT, picture_y), size)
		)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## True while an art pixel of the world is at least a pixel of the screen.
func _shows_stones() -> bool:
	var zoom: float = get_viewport().get_canvas_transform().x.x
	return zoom * PixelArt.ART * _screen_scale > 0.99
