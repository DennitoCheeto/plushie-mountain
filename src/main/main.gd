class_name Main
extends Node2D
## The digging toy: one pile of lost things.

const TITLE: String = "Lost & Found Mountain"
const RULES: PileRules = preload("res://data/pile_rules.tres")

var pile: Pile
var title_label: Label
var help_label: Label
var fps_label: Label
## Set before adding to the tree to get a repeatable pile.
var fixed_seed: int = -1

var _ui: CanvasLayer = CanvasLayer.new()


func _ready() -> void:
	add_child(Backdrop.new())
	pile = Pile.new(RULES)
	add_child(pile)
	add_child(_ui)
	title_label = _label(TITLE, Vector2(30, 20), 34)
	help_label = _label(
		"R  new pile\nF11  fullscreen\nF3  speed readout\nEsc  quit", Vector2(30, 930), 22
	)
	fps_label = _label("", Vector2(1780, 20), 24)
	fps_label.visible = false
	new_pile()


func new_pile() -> void:
	pile.build(fixed_seed if fixed_seed >= 0 else randi())


func _process(_delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_R:
			new_pile()
		KEY_F3:
			fps_label.visible = not fps_label.visible
		KEY_F11:
			_toggle_fullscreen()


func _toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func _label(text: String, at: Vector2, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	_ui.add_child(label)
	return label
