class_name Hud
extends Control
## Everything on the screen above the world, in the pixel style (spec 05 §9, `MenuStyle`): the
## title, the money with diamonds per second and the statues top left, how much of the mountain is
## gone top middle, the keys bottom left, the message when a find comes home (`FindToast`). The
## menus and the settings are added on top.

## The player clicked the statue counter.
signal statues_clicked

const MARGIN: Vector2 = Vector2(30, 20)
const PERCENT_WIDTH: float = 560.0
## Room between a big message and what is above it, in screen pixels.
const BANNER_GAP: float = 8.0

var title_label: Label
var percent_label: Label
var diamonds_label: Label
## Diamonds per second lately ("+4/s").
var rate_label: Label
var statues_label: Label
## Hidden until the first statue.
var statues_panel: PanelContainer
var note_label: Label
## The lines of keys at the bottom left.
var help_label: Label
var fps_label: Label
var find_toast: FindToast = FindToast.new()
## The lines at the top that a big message stays under (the guide adds its own).
var lines_at_top: Array[Control] = [find_toast]

var _note_left: float = 0.0
## The note showing is a big message at the top (`show_banner`).
var _banner: bool = false


func _init(title: String, help: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyle.dress(self)
	var corner: VBoxContainer = VBoxContainer.new()
	_add_box(corner)
	corner.position = MARGIN
	corner.add_theme_constant_override("separation", 10)
	title_label = MenuStyle.label(title, MenuStyle.TEXT_SIZE, MenuStyle.GOLD)
	corner.add_child(title_label)
	var money: HBoxContainer = _row(&"diamond")
	diamonds_label = MenuStyle.label("", MenuStyle.HUGE_SIZE, MenuStyle.DIAMOND)
	diamonds_label.size_flags_vertical = Control.SIZE_SHRINK_END
	money.add_child(diamonds_label)
	rate_label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	# On the money's baseline: lifted by what hangs below the bigger letters' baseline.
	rate_label.size_flags_vertical = Control.SIZE_SHRINK_END
	var lift: StyleBoxEmpty = StyleBoxEmpty.new()
	lift.content_margin_bottom = (
		(MenuStyle.HUGE_SIZE - MenuStyle.TEXT_SIZE)
		* (PixelFont.HEIGHT - PixelArt.FONT_ASCENT)
		/ float(PixelFont.HEIGHT)
	)
	rate_label.add_theme_stylebox_override("normal", lift)
	money.add_child(rate_label)
	corner.add_child(_panel_of(money))
	var statues: HBoxContainer = _row(&"statue")
	statues_label = MenuStyle.label("", MenuStyle.BIG_SIZE, MenuStyle.GOLD)
	statues.add_child(statues_label)
	statues_panel = _panel_of(statues)
	statues_panel.visible = false
	statues_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	statues_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	statues_panel.gui_input.connect(_on_statues_input)
	corner.add_child(statues_panel)
	fps_label = MenuStyle.label("")
	fps_label.visible = false
	corner.add_child(fps_label)
	percent_label = MenuStyle.label("", MenuStyle.BIG_SIZE)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var percent: PanelContainer = MenuStyle.panel(percent_label)
	percent.custom_minimum_size = Vector2(PERCENT_WIDTH, 0)
	percent.position = Vector2((Main.SCREEN.x - PERCENT_WIDTH) / 2.0, MARGIN.y)
	add_child(percent)
	var bottom: VBoxContainer = VBoxContainer.new()
	_add_box(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = MARGIN.x
	bottom.offset_top = -MARGIN.y
	bottom.offset_bottom = -MARGIN.y
	help_label = MenuStyle.label(help)
	bottom.add_child(help_label)
	note_label = MenuStyle.label("", MenuStyle.BIG_SIZE)
	note_label.visible = false
	add_child(note_label)
	add_child(find_toast)


func _process(delta: float) -> void:
	_note_left = maxf(_note_left - delta, 0.0)
	note_label.visible = _note_left > 0.0
	if _banner:
		note_label.position = _banner_spot()


## A short note on the screen, at `at`, for `seconds`.
func show_note(text: String, at: Vector2, seconds: float) -> void:
	_banner = false
	note_label.text = text
	note_label.position = at
	note_label.visible = true
	_note_left = seconds


## A big message, centred at the top, under whatever else is there (#199).
func show_banner(text: String, seconds: float) -> void:
	show_note(text, Vector2.ZERO, seconds)
	_banner = true
	note_label.reset_size()
	note_label.position = _banner_spot()


## Where a big message goes now.
func _banner_spot() -> Vector2:
	var top: float = 0.0
	for above: Control in lines_at_top:
		if above.visible:
			top = maxf(top, above.get_global_rect().end.y)
	return Vector2(roundf((Main.SCREEN.x - note_label.size.x) / 2.0), roundf(top + BANNER_GAP))


## The money and the statues: what came in, and how many statues of how many.
func show_counts(diamonds: int, per_second: float, statues: int, finds: int) -> void:
	diamonds_label.text = Short.number(diamonds)
	rate_label.text = Income.rate_words(per_second)
	statues_label.text = "Statues %d / %d" % [statues, finds]
	statues_panel.visible = statues > 0


## A box of this screen that lets the mouse through to the world.
func _add_box(box: BoxContainer) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)


## A row with an icon in front.
func _row(icon: StringName) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(MenuStyle.icon_rect(icon))
	return row


## A panel only as wide as what is in it.
func _panel_of(inside: Control) -> PanelContainer:
	var made: PanelContainer = MenuStyle.panel(inside, &"panel", Vector2(16, 6))
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return made


func _on_statues_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		statues_clicked.emit()
		statues_panel.accept_event()
