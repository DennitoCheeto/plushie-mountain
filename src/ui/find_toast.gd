class_name FindToast
extends PanelContainer
## The message at the top of the screen when a find comes home (spec 07 §8): it slides down with
## the find's picture, its name and what its statue gives, stays a few seconds and slides back up.
## Finds that come home while one shows wait their turn. Clicking it opens the statue list.

## The player clicked the message.
signal clicked

## Where its top stands while it shows (under the "Next" line), in screen pixels.
const TOP: float = 224.0
## How long it slides, and how long it shows in all (sliding in and out included).
const SLIDE_SECONDS: float = 0.35
const SHOW_SECONDS: float = 6.0
## The find's picture, this many screen pixels per art pixel.
const PICTURE_SCALE: int = 5
const TITLE: String = "%s is home!"
const MORE: String = "A new statue at the museum. Click here or press M to see them all."

## The find showing now (empty: none).
var showing: StringName = &""
var picture: TextureRect = TextureRect.new()
var title_label: Label
var hint_label: Label

## The finds still to show: [kind, name, what it gives].
var _waiting: Array[Array] = []
var _shown_for: float = 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", MenuStyle.frame(&"window", Vector2(22, 12)))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	picture.custom_minimum_size = Vector2.ONE * PixelArt.THING_CELL * PICTURE_SCALE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lines)
	title_label = MenuStyle.label("", MenuStyle.BIG_SIZE, MenuStyle.GOLD)
	lines.add_child(title_label)
	hint_label = MenuStyle.label("")
	lines.add_child(hint_label)
	lines.add_child(MenuStyle.label(MORE, MenuStyle.TEXT_SIZE, MenuStyle.GREY))
	visible = false


## A find came home: its message shows next (right away when none shows).
func show_find(kind: StringName, title: String, gives: String) -> void:
	_waiting.append([kind, title, gives])
	if showing == &"":
		_next()


## How many finds wait to be shown after the one showing.
func waiting() -> int:
	return _waiting.size()


func _process(delta: float) -> void:
	if showing == &"":
		return
	_shown_for += delta
	if _shown_for >= SHOW_SECONDS:
		_next()
		return
	# Down from above the screen, then back up; whole screen pixels, so the frame stays crisp.
	var slid: float = minf(_shown_for, SHOW_SECONDS - _shown_for) / SLIDE_SECONDS
	var out: float = 1.0 - ease(clampf(slid, 0.0, 1.0), 0.4)
	position = Vector2(roundf((Main.SCREEN.x - size.x) / 2.0), roundf(TOP - out * (TOP + size.y)))


func _next() -> void:
	_shown_for = 0.0
	if _waiting.is_empty():
		showing = &""
		visible = false
		return
	var next: Array = _waiting.pop_front()
	showing = next[0]
	picture.texture = PixelArt.find_picture(showing)
	title_label.text = TITLE % next[1]
	hint_label.text = next[2]
	reset_size()
	position = Vector2(roundf((Main.SCREEN.x - size.x) / 2.0), -size.y)
	visible = true


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()
