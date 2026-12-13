class_name HintBox
extends Control
## The hint when the crew is blocked (spec 06 §7): a box in the top right corner, under the menu
## buttons, saying what the fix is, and a gold pixel arrow bobbing above it that points up at the
## button of the menu where the fix is bought. Clicking the box opens that menu.

## The box was clicked.
signal clicked

## The box's width, and how far it sits from the screen's right edge and below the arrow.
const WIDTH: float = 560.0
const MARGIN: float = 30.0
const GAP: float = 6.0
## One pixel of the arrow, in screen pixels, and how far it bobs, in its pixels.
const PIXEL: float = MenuStyle.ARROW_PIXEL
const BOB: float = 2.0
const BOBS: float = 3.0

var label: Label
var panel: PanelContainer
## Where the arrow's tip points, on the screen; the arrow shows only while `pointing`.
var tip: Vector2 = Vector2.ZERO
var pointing: bool = false

var _time: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label = MenuStyle.label("")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH, 0)
	panel = MenuStyle.panel(label, &"card", Vector2(18, 12))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.gui_input.connect(_on_input)
	add_child(panel)
	visible = false


## Shows `text` under the point `at` (the bottom middle of a menu button), with the arrow pointing
## up at it unless `with_arrow` is false (its menu is open: the card or node shows it instead).
func show_hint(text: String, at: Vector2, with_arrow: bool) -> void:
	if label.text != text:
		label.text = text
		panel.reset_size()
	tip = at
	pointing = with_arrow
	var arrow: float = MenuStyle.ARROW_ROWS.size() * PIXEL + BOB * PIXEL
	panel.position = Vector2(Main.SCREEN.x - MARGIN - panel.size.x, at.y + arrow + GAP)
	visible = true
	queue_redraw()


func hide_hint() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible and pointing:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if not pointing:
		return
	var bob: float = roundf((sin(_time * TAU * BOBS / 2.0) * 0.5 + 0.5) * BOB) * PIXEL
	MenuStyle.draw_arrow(self, Vector2(roundf(tip.x / PIXEL) * PIXEL, tip.y + bob))


func _on_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()
