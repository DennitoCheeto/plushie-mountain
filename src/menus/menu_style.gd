class_name MenuStyle
extends RefCounted
## The look of the screen and the menus (spec 05 §9): pixel frames and icons from the drawing tool
## (`frames.png`, `icons.png`), the pixel font, palette colours, a colour per skill tree branch.

const INK: Color = Color("#ffffff")
const GREY: Color = Color("#8b9bb4")
const DARK: Color = Color("#181425")
const DIAMOND: Color = Color("#2ce8f5")
const GOLD: Color = Color("#feae34")
## Font sizes: each font pixel 2, 3 or 4 screen pixels (on 1920 x 1080).
const TEXT_SIZE: int = PixelFont.HEIGHT * 2
const BIG_SIZE: int = PixelFont.HEIGHT * 3
const HUGE_SIZE: int = PixelFont.HEIGHT * 4
## Room between a frame's edge and what is in it, in screen pixels.
const ROOM: Vector2 = Vector2(18, 8)
## A hint's arrow, row by row from its tip: how many of its pixels wide each row is, and how many
## screen pixels one of them is.
const ARROW_ROWS: PackedInt32Array = [1, 3, 5, 7, 9, 3, 3, 3, 3]
const ARROW_PIXEL: float = 4.0
## The colour of each skill tree branch (spec 04 §6), from the palette.
const BRANCH_COLOURS: Dictionary[StringName, Color] = {
	&"start": Color("#ead4aa"),
	&"base": Color("#e4a672"),
	&"smash": Color("#2ce8f5"),
	&"haul": Color("#f77622"),
	&"crew": Color("#b55088"),
	&"you": Color("#fee761"),
}
## The frames a button shows: normal, under the mouse, pressed. Each look's disabled frame is
## `button_off`.
const LOOKS: Dictionary[StringName, Array] = {
	&"button": [&"button", &"button_hover", &"button_pressed"],
	&"go": [&"go", &"go_hover", &"button_pressed"],
	&"on": [&"on", &"on", &"button_pressed"],
	&"danger": [&"danger", &"danger_hover", &"button_pressed"],
}

static var _theme: Theme


## A frame of `frames.png` as a nine-patch: its corners and edges stay as drawn.
static func frame(name: StringName, room: Vector2 = ROOM) -> StyleBoxTexture:
	var index: int = PixelArt.FRAME_NAMES.find(name)
	assert(index >= 0, "no frame " + name)
	var side: int = PixelArt.FRAME * PixelArt.UI_SCALE
	var box: StyleBoxTexture = StyleBoxTexture.new()
	box.texture = PixelArt.texture(PixelArt.UI_FRAMES)
	box.region_rect = Rect2(index * side, 0, side, side)
	box.set_texture_margin_all(PixelArt.FRAME_MARGIN * PixelArt.UI_SCALE)
	box.content_margin_left = room.x
	box.content_margin_right = room.x
	box.content_margin_top = room.y
	box.content_margin_bottom = room.y
	return box


## An icon of `icons.png`.
static func icon(name: StringName) -> AtlasTexture:
	var index: int = PixelArt.ICON_NAMES.find(name)
	assert(index >= 0, "no icon " + name)
	var side: int = PixelArt.ICON * PixelArt.UI_SCALE
	var picture: AtlasTexture = AtlasTexture.new()
	picture.atlas = PixelArt.texture(PixelArt.ICONS)
	picture.region = Rect2(index * side, 0, side, side)
	return picture


## The theme of everything on the screen: the pixel font, light text, buttons in pixel frames.
## Give it to each top control, with nearest filtering so that no pixel is smoothed.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = PixelFont.font()
	_theme.default_font_size = TEXT_SIZE
	_theme.set_color(&"font_color", &"Label", INK)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_theme.set_color(state, &"Button", INK)
	_theme.set_color(&"font_disabled_color", &"Button", GREY)
	_theme.set_constant(&"h_separation", &"Button", 10)
	_theme.set_stylebox(&"focus", &"Button", StyleBoxEmpty.new())
	_theme.set_stylebox(&"normal", &"Button", frame(&"button"))
	_theme.set_stylebox(&"hover", &"Button", frame(&"button_hover"))
	_theme.set_stylebox(&"pressed", &"Button", frame(&"button_pressed"))
	_theme.set_stylebox(&"disabled", &"Button", frame(&"button_off"))
	_theme.set_stylebox(&"panel", &"PanelContainer", frame(&"panel"))
	return _theme


## Makes `control` the top of a part of the screen: the theme, and pixels that stay sharp.
static func dress(control: Control) -> void:
	control.theme = theme()
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func button(text: String, look: StringName = &"button") -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	tint(made, look)
	return made


## Gives a button another look (`LOOKS`).
static func tint(made: Button, look: StringName) -> void:
	var frames: Array = LOOKS[look]
	made.add_theme_stylebox_override("normal", frame(frames[0]))
	made.add_theme_stylebox_override("hover", frame(frames[1]))
	made.add_theme_stylebox_override("pressed", frame(frames[2]))
	made.set_meta(&"look", look)


## The look a button has now.
static func look_of(made: Button) -> StringName:
	return made.get_meta(&"look", &"button")


static func label(text: String, size: int = TEXT_SIZE, color: Color = INK) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## A pixel panel around `inside`.
static func panel(
	inside: Control, name: StringName = &"panel", room: Vector2 = ROOM
) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.add_theme_stylebox_override("panel", frame(name, room))
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(inside)
	return made


## An icon at its size in the sheet (`UI_SCALE` screen pixels per art pixel).
static func icon_rect(name: StringName) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = icon(name)
	made.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


## Draws a hint's gold arrow with a dark edge on `canvas`, its tip at `at`, pointing up or `down`.
static func draw_arrow(canvas: CanvasItem, at: Vector2, down: bool = false) -> void:
	var bars: Array[Rect2] = []
	for row: int in ARROW_ROWS.size():
		var width: float = ARROW_ROWS[row] * ARROW_PIXEL
		var top: float = (-(row + 1) if down else row) * ARROW_PIXEL
		bars.append(Rect2(at + Vector2(-width / 2.0, top), Vector2(width, ARROW_PIXEL)))
	for bar: Rect2 in bars:
		canvas.draw_rect(bar.grow(ARROW_PIXEL), DARK)
	for bar: Rect2 in bars:
		canvas.draw_rect(bar, GOLD)
