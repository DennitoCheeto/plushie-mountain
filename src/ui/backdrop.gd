class_name Backdrop
extends Node2D
## The dusk junkyard (spec 05 §8): a dithered sky with stars and a low sun, far junk heaps, a crane
## and power lines behind the world, and the dirt ground with the road from home to the mountain in
## it. All pixel art from `tools/art/scenery.js`.
## The sky sits behind the world, its horizon always on the ground line, and slides a little when the
## view moves (it is far away). Its art pixels are as big as the world's, on whole screen pixels, but
## never smaller than one screen pixel. The ground belongs to the world.

const SCREEN: Vector2 = Vector2(1920, 1080)
## How far the ground reaches to both sides and downwards, in world units.
const GROUND_REACH: float = 150000.0
const GROUND_DEPTH: float = 60000.0
## The ground line, where the dirt starts and the sky's horizon sits: this far above `ground_y`.
const GROUND_LINE_ABOVE: float = 16.0
## The road's top lies this far below the ground line.
const ROAD_BELOW: float = 8.0
## The sky moves this much of what the world moves on screen.
const PARALLAX: float = 0.2
## Below the dirt picture: the darkest colour.
const DEEP: Color = Color("#181425")

var ground_y: float
## Where the road starts (home) and ends (the foot of the mountain).
var road_from: float
var road_to: float
## Screen units (of the 1920x1080 view) per art pixel of the sky.
var sky_pixel: float = PixelArt.ART

var _sky: Sprite2D
var _stars: Sprite2D
var _screen_scale: float = 1.0


func _init(new_ground_y: float, new_road_from: float, new_road_to: float) -> void:
	ground_y = new_ground_y
	road_from = new_road_from
	road_to = new_road_to


func _ready() -> void:
	# Behind the world, so that it does not zoom with the view.
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_stars = _strip(PixelArt.STARS)
	layer.add_child(_stars)
	_sky = _strip(PixelArt.SKY)
	layer.add_child(_sky)
	var ground: Sprite2D = _strip(PixelArt.GROUND)
	var ground_size: Vector2 = Vector2(PixelArt.texture(PixelArt.GROUND).get_size())
	ground.region_rect = Rect2(0, 0, 2.0 * GROUND_REACH / PixelArt.ART, ground_size.y)
	ground.scale = Vector2.ONE * PixelArt.ART
	ground.position = Vector2(-GROUND_REACH, ground_line())
	add_child(ground)
	var road: Sprite2D = _strip(PixelArt.ROAD)
	var road_size: Vector2 = Vector2(PixelArt.texture(PixelArt.ROAD).get_size())
	var from: float = snappedf(road_from, PixelArt.ART)
	road.region_rect = Rect2(
		0, 0, roundf((snappedf(road_to, PixelArt.ART) - from) / PixelArt.ART), road_size.y
	)
	road.scale = Vector2.ONE * PixelArt.ART
	road.position = Vector2(from, ground_line() + ROAD_BELOW)
	add_child(road)
	_place_sky()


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


## Puts the sky's horizon on the ground line wherever the view is, on whole screen pixels.
func _place_sky() -> void:
	var view: Transform2D = get_viewport().get_canvas_transform()
	var pixels: float = maxf(1.0, roundf(view.x.x * PixelArt.ART * _screen_scale))
	if not is_equal_approx(pixels / _screen_scale, sky_pixel) or _sky.scale.x != sky_pixel:
		_size_sky(pixels / _screen_scale)
	var line: float = (view * Vector2(0, ground_line())).y
	var top: float = line - _sky.region_rect.size.y * sky_pixel
	_sky.position = Vector2(0, roundf(top * _screen_scale) / _screen_scale)
	var slide: float = roundf(-view.origin.x * PARALLAX / sky_pixel)
	_sky.region_rect.position.x = slide
	_stars.region_rect.position.x = slide


func _size_sky(pixel: float) -> void:
	sky_pixel = pixel
	for strip: Sprite2D in [_sky, _stars]:
		strip.scale = Vector2.ONE * sky_pixel
	_sky.region_rect.size = Vector2(ceilf(SCREEN.x / sky_pixel) + 1.0, _sky.texture.get_size().y)
	_stars.region_rect.size = (SCREEN / sky_pixel).ceil() + Vector2.ONE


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


## The dark under the dirt picture, as deep as the world goes.
func _draw() -> void:
	var size: float = PixelArt.texture(PixelArt.GROUND).get_size().y * PixelArt.ART
	var top: float = ground_line() + size
	draw_rect(Rect2(-GROUND_REACH, top, 2.0 * GROUND_REACH, GROUND_DEPTH), DEEP)
