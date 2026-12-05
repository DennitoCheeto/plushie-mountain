class_name PixelFont
extends RefCounted
## The game's pixel font (spec 05 §9), made from `font.png` of the drawing tool, so no font licence
## is needed. Each letter is white with a dark outline baked in: a font colour tints the white and
## keeps the outline dark. It is only ever drawn at whole multiples of its pixels (`size`).

## The font's own height in pixels; a font size of `size(n)` draws each of its pixels n x n.
const HEIGHT: int = PixelArt.FONT_CELL.y

static var _font: FontFile


static func font() -> FontFile:
	if _font == null:
		_font = _make()
	return _font


## The font size that draws each font pixel `times` x `times` screen pixels.
static func size(times: int) -> int:
	return HEIGHT * times


## How wide the letter in cell `index` is drawn, outline included (0 for the space).
static func width_of(index: int) -> int:
	var sheet: Image = PixelArt.image(PixelArt.FONT)
	var left: int = index * PixelArt.FONT_CELL.x
	var width: int = 0
	for x: int in PixelArt.FONT_CELL.x:
		for y: int in PixelArt.FONT_CELL.y:
			if sheet.get_pixel(left + x, y).a8 > 0:
				width = x + 1
				break
	return width


## True when every character of `text` is in the font (line breaks are no letters).
static func can_write(text: String) -> bool:
	for i: int in text.length():
		var letter: String = text[i]
		if letter != "\n" and not PixelArt.FONT_CHARS.contains(letter):
			return false
	return true


## A bitmap font: one glyph per letter, cut from the sheet. The outline of a letter overlaps the
## next one's, so letters stand one pixel apart.
static func _make() -> FontFile:
	var made: FontFile = FontFile.new()
	made.fixed_size = HEIGHT
	made.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	made.allow_system_fallback = false
	made.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	made.hinting = TextServer.HINTING_NONE
	made.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var cache: Vector2i = Vector2i(HEIGHT, 0)
	made.set_cache_ascent(0, HEIGHT, PixelArt.FONT_ASCENT)
	made.set_cache_descent(0, HEIGHT, HEIGHT - PixelArt.FONT_ASCENT)
	made.set_texture_image(0, cache, 0, PixelArt.image(PixelArt.FONT))
	for i: int in PixelArt.FONT_CHARS.length():
		var letter: int = PixelArt.FONT_CHARS.unicode_at(i)
		var width: int = width_of(i)
		var advance: int = PixelArt.SPACE_WIDTH + 1 if width == 0 else width - 1
		made.set_glyph_advance(0, HEIGHT, letter, Vector2(advance, 0))
		made.set_glyph_offset(0, cache, letter, Vector2(-1, -PixelArt.FONT_ASCENT))
		made.set_glyph_size(0, cache, letter, Vector2(width, HEIGHT))
		made.set_glyph_uv_rect(
			0, cache, letter, Rect2(i * PixelArt.FONT_CELL.x, 0, width, HEIGHT)
		)
		made.set_glyph_texture_idx(0, cache, letter, 0)
	return made
