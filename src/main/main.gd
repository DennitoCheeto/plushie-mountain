class_name Main
extends Node2D
## The first bite: a massive wall of lost things that you remove by hand.

const TITLE: String = "Lost & Found Mountain"
const RULES: MountainRules = preload("res://data/mountain_rules.tres")
const SCREEN: Vector2 = Vector2(1920, 1080)
const PIP_AT: Vector2 = Vector2(230, 1000)
const PIP_UNIT: float = 34.0
## Removed things fly here (the bag comes later).
const DROP_AT: Vector2 = Vector2(350, 965)
const FLY_SECONDS: float = 0.45
const PEEK_SECONDS: float = 1.2
const NOTE_SECONDS: float = 1.6
const BURIED_NOTE: String = "Buried! Dig to it first."
const HELP: String = (
	"Hold left mouse on a thing to pull it out\n"
	+ "Z look further  ·  F3 speed  ·  F11 fullscreen  ·  Esc quit"
)

var mountain: Mountain
var hands: Hands
var sounds: Sounds
var title_label: Label
var percent_label: Label
var note_label: Label
var fps_label: Label
var peeking: bool = false
## 1 is normal; smaller pulls the camera back.
var zoom: float = 1.0:
	set = _set_zoom

var _world: Node2D = Node2D.new()
var _flyers: Node2D = Node2D.new()
var _ui: CanvasLayer = CanvasLayer.new()
var _note_left: float = 0.0
var _zoom_tween: Tween


func _ready() -> void:
	add_child(Backdrop.new(RULES.ground_y))
	add_child(_world)
	mountain = Mountain.new(RULES)
	_world.add_child(mountain)
	var pip: Pip = Pip.new()
	pip.unit = PIP_UNIT
	pip.position = PIP_AT
	_world.add_child(pip)
	hands = Hands.new(mountain)
	_world.add_child(hands)
	_world.add_child(_flyers)
	sounds = Sounds.new()
	add_child(sounds)
	hands.grabbed.connect(func(kind: ThingKind) -> void: sounds.bump(kind.stuff, 0.3))
	hands.pulled.connect(_on_pulled)
	hands.buried.connect(_on_buried)
	add_child(_ui)
	title_label = _label(TITLE, Vector2(30, 20), 34)
	percent_label = _label("", Vector2(1270, 16), 40)
	percent_label.custom_minimum_size = Vector2(630, 66)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	percent_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	percent_label.add_theme_stylebox_override("normal", _panel())
	_label(HELP, Vector2(24, 1010), 19)
	note_label = _label("", Vector2.ZERO, 30)
	note_label.visible = false
	fps_label = _label("", Vector2(30, 70), 24)
	fps_label.visible = false
	_show_percent()


func _process(delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	_note_left = maxf(_note_left - delta, 0.0)
	note_label.visible = _note_left > 0.0


## The world point under a point of the screen.
func to_world(screen: Vector2) -> Vector2:
	return _world.transform.affine_inverse() * screen


## The point of the screen where a world point is drawn.
func to_screen(world: Vector2) -> Vector2:
	return _world.transform * world


## Looks further: pulls the camera back, or returns.
func peek() -> void:
	peeking = not peeking
	if _zoom_tween != null:
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	var goal: float = RULES.peek_zoom if peeking else 1.0
	_zoom_tween.tween_property(self, "zoom", goal, PEEK_SECONDS).set_trans(Tween.TRANS_SINE)


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			hands.press(to_world(click.position))
		else:
			hands.release()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		hands.move(to_world(motion.position))
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_Z:
			peek()
		KEY_F3:
			fps_label.visible = not fps_label.visible
		KEY_F11:
			_toggle_fullscreen()


## Zooms around the left end of the ground line, so the ground stays where it is.
func _set_zoom(value: float) -> void:
	zoom = value
	_world.scale = Vector2.ONE * value
	_world.position = Vector2(0.0, RULES.ground_y * (1.0 - value))
	mountain.zoom = value
	mountain.view = Rect2(to_world(Vector2.ZERO), SCREEN / value)


func _on_pulled(kind: ThingKind, flyer: MeshInstance2D) -> void:
	sounds.bump(kind.stuff, 1.0)
	_show_percent()
	_flyers.add_child(flyer)
	var tween: Tween = flyer.create_tween()
	tween.tween_property(flyer, "position", DROP_AT, FLY_SECONDS).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(flyer, "scale", Vector2.ONE * 0.4, FLY_SECONDS)
	tween.parallel().tween_property(flyer, "rotation", flyer.rotation + TAU, FLY_SECONDS)
	tween.tween_callback(flyer.queue_free)


func _on_buried(at: Vector2) -> void:
	note_label.text = BURIED_NOTE
	note_label.position = to_screen(at) + Vector2(24, -50)
	note_label.visible = true
	_note_left = NOTE_SECONDS


func _show_percent() -> void:
	var share: String = Percent.text(mountain.grid.removed_count, RULES.total_things)
	percent_label.text = "Mountain removed: " + share


func _toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


## A dark plate, so that text stays readable over the things.
func _panel() -> StyleBoxFlat:
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = Color(0.11, 0.09, 0.13, 0.85)
	panel.set_corner_radius_all(14)
	return panel


func _label(text: String, at: Vector2, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color("#221b25"))
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(label)
	return label
