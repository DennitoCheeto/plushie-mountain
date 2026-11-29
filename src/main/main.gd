class_name Main
extends Node2D
## A massive mountain of lost things at night. You knock things loose by hand, glowing gremlins
## smash along and carry it all home, and what rested on a removed thing falls.

const TITLE: String = "Lost & Found Mountain"
const RULES: MountainRules = preload("res://data/mountain_rules.tres")
const SCREEN: Vector2 = Vector2(1920, 1080)
const CREW: CrewRules = preload("res://data/crew_rules.tres")
## Where the first two gremlins start, and how far below the ground line they walk.
const SMASHER_AT: float = 300.0
const HAULER_AT: float = 220.0
const GREMLIN_DEPTH: float = 12.0
const MAX_SHAKE: float = 9.0
const SHAKE_FADE: float = 30.0
const INK: Color = Color("#eae4ff")
const OUTLINE: Color = Color("#0b0a1d")
const NOTE_SECONDS: float = 1.6
const BURIED_NOTE: String = "Buried! Dig to it first."
const HELP: String = (
	"Hold left mouse on a thing to knock it loose\n" + "F3 speed  ·  F11 fullscreen  ·  Esc quit"
)

var mountain: Mountain
var hands: Hands
var sounds: Sounds
var smasher: Smasher
var hauler: Hauler
var stock: Stock = Stock.new()
var effects: Effects
var debris: Debris
var bonks: Bonks
## Everything that shakes on a hit (all but the interface).
var world: Node2D = Node2D.new()
var title_label: Label
var percent_label: Label
var buttons_label: Label
var note_label: Label
var fps_label: Label

var _face_light: Sprite2D
var _ui: CanvasLayer = CanvasLayer.new()
var _note_left: float = 0.0
var _shake: float = 0.0
## 0..1: how much hitting is going on at the face.
var _heat: float = 0.0


func _ready() -> void:
	add_child(world)
	world.add_child(Backdrop.new(RULES.ground_y))
	mountain = Mountain.new(RULES)
	mountain.view = Rect2(Vector2.ZERO, SCREEN)
	world.add_child(mountain)
	_face_light = Glow.light(Color(Smasher.TEAL, 0.0), Vector2(620, 620))
	world.add_child(_face_light)
	var home: Home = Home.new()
	home.position = Vector2(CREW.home_x, RULES.ground_y)
	world.add_child(home)
	debris = Debris.new(RULES.ground_y, CREW.home_x + 90.0)
	world.add_child(debris)
	smasher = Smasher.new(mountain, CREW)
	smasher.floor_y = RULES.ground_y + GREMLIN_DEPTH
	smasher.position = Vector2(SMASHER_AT, smasher.floor_y)
	world.add_child(smasher)
	hauler = Hauler.new(debris, CREW)
	hauler.floor_y = RULES.ground_y + GREMLIN_DEPTH
	hauler.position = Vector2(HAULER_AT, hauler.floor_y)
	hauler.delivered.connect(_on_delivered)
	world.add_child(hauler)
	bonks = Bonks.new(mountain, debris, CREW)
	bonks.gremlins.append(smasher)
	bonks.gremlins.append(hauler)
	bonks.bonked.connect(_on_bonked)
	add_child(bonks)
	hands = Hands.new(mountain)
	world.add_child(hands)
	effects = Effects.new()
	world.add_child(effects)
	sounds = Sounds.new()
	add_child(sounds)
	hands.grabbed.connect(func(kind: ThingKind) -> void: sounds.bump(kind.stuff, 0.3))
	hands.pulled.connect(_on_pulled)
	hands.buried.connect(_on_buried)
	smasher.knocked.connect(_on_loose)
	smasher.hit.connect(_on_hit)
	add_child(_ui)
	title_label = _label(TITLE, Vector2(30, 20), 34)
	percent_label = _label("", Vector2(1270, 16), 40)
	percent_label.custom_minimum_size = Vector2(630, 66)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	percent_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	percent_label.add_theme_stylebox_override("normal", _panel())
	buttons_label = _label("", Vector2(1270, 92), 34)
	buttons_label.custom_minimum_size = Vector2(630, 0)
	buttons_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(HELP, Vector2(30, 76), 19)
	note_label = _label("", Vector2.ZERO, 30)
	note_label.visible = false
	fps_label = _label("", Vector2(30, 140), 24)
	fps_label.visible = false
	_show_counts()


func _process(delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	_note_left = maxf(_note_left - delta, 0.0)
	note_label.visible = _note_left > 0.0
	_shake = move_toward(_shake, 0.0, delta * SHAKE_FADE)
	world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	_heat = move_toward(_heat, 0.0, delta * 0.8)
	_face_light.position = mountain.grid.centre(Vector2i(mountain.grid.face(2), 2))
	_face_light.modulate.a = 0.08 + 0.2 * _heat


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			hands.press(click.position)
		else:
			hands.release()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		hands.move(motion.position)
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_F3:
			fps_label.visible = not fps_label.visible
		KEY_F11:
			_toggle_fullscreen()


## Your own hand pulled something out.
func _on_pulled(kind: ThingKind, flyer: MeshInstance2D) -> void:
	effects.impact(flyer.position, Smasher.TEAL, 46.0)
	_shake = minf(MAX_SHAKE, _shake + 1.5)
	_on_loose(kind, flyer)


## A thing came loose, by hand or by gremlin.
func _on_loose(kind: ThingKind, flyer: MeshInstance2D) -> void:
	sounds.bump(kind.stuff, 1.0)
	debris.throw(flyer)


## Only what arrives home counts.
func _on_delivered(things: int) -> void:
	stock.deliver(things, CREW.buttons_per_thing)
	effects.impact(Vector2(CREW.home_x, RULES.ground_y - 50.0), Home.WARM, 40.0)
	_show_counts()


func _on_hit(at: Vector2) -> void:
	effects.impact(at, smasher.tint, 70.0)
	_shake = minf(MAX_SHAKE, _shake + 3.5)
	_heat = minf(1.0, _heat + 0.4)


func _on_bonked(gremlin: Gremlin, at: Vector2) -> void:
	effects.impact(at, gremlin.tint, 56.0)
	_shake = minf(MAX_SHAKE, _shake + 3.0)


func _on_buried(at: Vector2) -> void:
	note_label.text = BURIED_NOTE
	note_label.position = at + Vector2(24, -50)
	note_label.visible = true
	_note_left = NOTE_SECONDS


func _show_counts() -> void:
	var share: String = Percent.text(stock.arrived, RULES.total_things)
	percent_label.text = "Mountain removed: " + share
	buttons_label.text = "Buttons: %d" % stock.buttons


func _toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


## A dark plate, so that text stays readable over the things.
func _panel() -> StyleBoxFlat:
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = Color(0.05, 0.04, 0.11, 0.85)
	panel.set_corner_radius_all(14)
	return panel


func _label(text: String, at: Vector2, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(label)
	return label
