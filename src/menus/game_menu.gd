class_name GameMenu
extends Control
## The game menu (spec 09 §6) and its options (§7): a panel of scrap metal buttons over the dimmed
## game, which keeps running behind it. It only shows and reports; `AppMenu` does what is asked.

## Quit the game.
signal quit_asked
## Back to the title screen.
signal title_asked
## Start over, asked twice already.
signal start_over_asked
## The player changed something in Options; it is in `options`.
signal changed
## The sound slider moved: a sound to hear how loud it is now.
signal previewed

enum Page { CLOSED, MAIN, OPTIONS, ASKING }

const QUESTION: String = (
	"Start over from the very beginning?\n"
	+ "The mountain, the diamonds and the crew are lost for good."
)
const BUTTON_SIZE: Vector2 = Vector2(460, 76)
const DIM: Color = Color(0.09, 0.08, 0.15, 0.7)
const SLIDER_STEP: float = 0.25
const SLIDER_WIDTH: float = 220.0
const SLIDER_HEIGHT: float = 12.0
const HANDLE_SIZE: int = 24
const LABEL_WIDTH: float = 80.0

var page: Page = Page.CLOSED
## Opened from the title screen: leaving a page goes back there, not to the game menu.
var from_title: bool = false
var options: Options
var continue_button: Button
var options_button: Button
var title_button: Button
var quit_button: Button
var yes_button: Button
var no_button: Button
var back_button: Button
var question_label: Label
var music_slider: HSlider
var sound_slider: HSlider
var music_label: Label
var sound_label: Label
var shake_slider: HSlider
var shake_label: Label
var mute_button: Button
var screen_button: Button
var foreman_button: Button
var keys_button: Button

var _pages: Dictionary[Page, VBoxContainer] = {}
var _panel: PanelContainer


func _init(new_options: Options) -> void:
	options = new_options
	set_anchors_preset(Control.PRESET_FULL_RECT)
	MenuStyle.dress(self)
	# Nothing behind it can be clicked or zoomed.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var stack: VBoxContainer = VBoxContainer.new()
	_panel = MenuStyle.panel(stack, &"window", Vector2(36, 28))
	add_child(_panel)
	_make_main(_page(stack, Page.MAIN, "Menu"))
	_make_options(_page(stack, Page.OPTIONS, "Options"))
	_make_question(_page(stack, Page.ASKING, "Start over"))
	show_options()
	go(Page.CLOSED)


func is_open() -> bool:
	return page != Page.CLOSED


## Esc: a page goes back to the menu (or the title screen), the menu closes.
func back() -> void:
	go(Page.CLOSED if page == Page.MAIN or from_title else Page.MAIN)


func go(next: Page) -> void:
	page = next
	visible = page != Page.CLOSED
	for each: Page in _pages:
		_pages[each].visible = each == page
	_panel.reset_size()
	_panel.position = ((Main.SCREEN - _panel.size) / 2.0).round()


## Shows what `options` says without telling anyone it changed.
func show_options() -> void:
	music_slider.set_value_no_signal(options.music_volume)
	music_label.text = slider_words(options.music_volume)
	sound_slider.set_value_no_signal(options.sound_volume)
	sound_label.text = slider_words(options.sound_volume)
	shake_slider.set_value_no_signal(options.shake)
	shake_label.text = slider_words(options.shake)
	mute_button.text = "Mute in background: %s" % _on_off(options.mute_in_background)
	screen_button.text = "Screen: %s" % ("fullscreen" if options.fullscreen else "window")
	foreman_button.text = "Foreman: %s" % _on_off(options.foreman)
	keys_button.text = "Keys line: %s" % _on_off(options.keys_line)


## How a slider's value reads next to it.
static func slider_words(value: float) -> String:
	if value <= 0.0:
		return "Off"
	if value >= 1.0:
		return "Full"
	return "%d%%" % roundi(value * 100.0)


static func _on_off(value: bool) -> String:
	return "on" if value else "off"


func _page(stack: VBoxContainer, which: Page, title: String) -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.add_theme_constant_override("separation", 14)
	var head: Label = MenuStyle.label(title, MenuStyle.BIG_SIZE, MenuStyle.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_child(head)
	stack.add_child(made)
	_pages[which] = made
	return made


func _make_main(into: VBoxContainer) -> void:
	continue_button = _button("Continue", &"plate_go", into)
	continue_button.pressed.connect(go.bind(Page.CLOSED))
	options_button = _button("Options", &"plate", into)
	options_button.pressed.connect(go.bind(Page.OPTIONS))
	title_button = _button("Title screen", &"plate", into)
	title_button.pressed.connect(title_asked.emit)
	quit_button = _button("Quit", &"plate", into)
	quit_button.pressed.connect(quit_asked.emit)


func _make_options(into: VBoxContainer) -> void:
	music_slider = _slider(into, "Music")
	music_label = music_slider.get_meta(&"words")
	music_slider.value_changed.connect(
		func(value: float) -> void:
			options.music_volume = value
			_changed()
	)
	sound_slider = _slider(into, "Sounds")
	sound_label = sound_slider.get_meta(&"words")
	sound_slider.value_changed.connect(
		func(value: float) -> void:
			options.sound_volume = value
			_changed()
			previewed.emit()
	)
	mute_button = _button("", &"plate", into)
	mute_button.pressed.connect(
		func() -> void:
			options.mute_in_background = not options.mute_in_background
			_changed()
	)
	screen_button = _button("", &"plate", into)
	screen_button.pressed.connect(
		func() -> void:
			options.fullscreen = not options.fullscreen
			_changed()
	)
	shake_slider = _slider(into, "Screen shake")
	shake_label = shake_slider.get_meta(&"words")
	shake_slider.value_changed.connect(
		func(value: float) -> void:
			options.shake = value
			_changed()
	)
	foreman_button = _button("", &"plate", into)
	foreman_button.pressed.connect(
		func() -> void:
			options.foreman = not options.foreman
			_changed()
	)
	keys_button = _button("", &"plate", into)
	keys_button.pressed.connect(
		func() -> void:
			options.keys_line = not options.keys_line
			_changed()
	)
	back_button = _button("Back", &"plate_go", into)
	back_button.pressed.connect(back)


func _make_question(into: VBoxContainer) -> void:
	question_label = MenuStyle.label(QUESTION)
	question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	into.add_child(question_label)
	no_button = _button("No, go back", &"plate_go", into)
	no_button.pressed.connect(back)
	yes_button = _button("Yes, start over", &"danger", into)
	yes_button.pressed.connect(
		func() -> void:
			go(Page.CLOSED)
			start_over_asked.emit()
	)


func _changed() -> void:
	show_options()
	changed.emit()


func _button(text: String, look: StringName, into: Container) -> Button:
	var made: Button = MenuStyle.button(text, look)
	made.custom_minimum_size = BUTTON_SIZE
	into.add_child(made)
	return made


## A name, a slider in pixel squares (a dark groove, gold up to the handle) and its value in words;
## the label with the words is the slider's "words".
func _slider(into: Container, title: String) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label: Label = MenuStyle.label(title)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = SLIDER_STEP
	slider.value = 1.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(SLIDER_WIDTH, 0.0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider", _box(MenuStyle.DARK, Color("#3a4466")))
	var filled: StyleBoxFlat = _box(MenuStyle.GOLD, MenuStyle.DARK)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	var handle: ImageTexture = _handle()
	for look: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(look, handle)
	row.add_child(slider)
	var words: Label = MenuStyle.label("")
	words.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	row.add_child(words)
	slider.set_meta(&"words", words)
	into.add_child(row)
	return slider


## A flat box of square pixels: `fill` inside a 3-pixel `edge`, `SLIDER_HEIGHT` tall.
static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = fill
	made.border_color = edge
	made.set_border_width_all(3)
	made.anti_aliasing = false
	made.content_margin_top = SLIDER_HEIGHT / 2.0
	made.content_margin_bottom = SLIDER_HEIGHT / 2.0
	return made


## The slider's handle: a light square with a dark edge, on whole pixels.
static func _handle() -> ImageTexture:
	var side: int = HANDLE_SIZE
	var picture: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	picture.fill(MenuStyle.DARK)
	picture.fill_rect(Rect2i(3, 3, side - 6, side - 6), MenuStyle.INK)
	return ImageTexture.create_from_image(picture)
