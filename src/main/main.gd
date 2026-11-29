class_name Main
extends Node2D
## The digging toy: one pile of lost things, three of them wanted by Pip.

signal thing_found(id: StringName)
signal hint_shown(at: Vector2)

const TITLE: String = "Lost & Found Mountain"
const RULES: PileRules = preload("res://data/pile_rules.tres")
const TOOL_RULES: ToolRules = preload("res://data/tool_rules.tres")
const QUEST_RULES: QuestRules = preload("res://data/quest_rules.tres")
## While a hint is needed, it twinkles this often (seconds).
const HINT_REPEAT: float = 6.0
const FLY_SECONDS: float = 0.6

var pile: Pile
var digger: Digger
var tool_bar: ToolBar
var board: QuestBoard
var quest: Quest
var treasures: Array[Thing] = []
var done_panel: Control
var sounds: Sounds
var title_label: Label
var help_label: Label
var fps_label: Label
## Set before adding to the tree to get a repeatable pile.
var fixed_seed: int = -1

var _ui: CanvasLayer = CanvasLayer.new()
var _effects: Node2D = Node2D.new()
var _hint_wait: float = 0.0


func _ready() -> void:
	add_child(Backdrop.new())
	pile = Pile.new(RULES)
	pile.settled.connect(_on_pile_settled)
	add_child(pile)
	digger = Digger.new(pile, TOOL_RULES)
	add_child(digger)
	sounds = Sounds.new()
	add_child(sounds)
	pile.bumped.connect(sounds.bump)
	digger.touched.connect(sounds.bump.bind(0.6))
	add_child(_ui)
	board = QuestBoard.new()
	_ui.add_child(board)
	_ui.add_child(_effects)
	title_label = _label(TITLE, Vector2(30, 20), 34)
	tool_bar = ToolBar.new()
	tool_bar.position = Vector2(800, 24)
	tool_bar.picked.connect(digger.select)
	digger.tool_changed.connect(tool_bar.show_active)
	_ui.add_child(tool_bar)
	help_label = _label(
		"Hold left mouse to dig   ·   1-4 tools\nR new pile  ·  F11 fullscreen  ·  Esc quit",
		Vector2(24, 970),
		19
	)
	fps_label = _label("", Vector2(1780, 20), 24)
	fps_label.visible = false
	done_panel = _done_panel()
	new_pile()


func new_pile() -> void:
	digger.release()
	quest = null
	treasures.clear()
	done_panel.visible = false
	board.wait_for_pile()
	pile.build(fixed_seed if fixed_seed >= 0 else randi())


## Collects the wanted thing seen at `point`. False when nothing wanted is visible there.
func try_collect(point: Vector2) -> bool:
	if quest == null:
		return false
	var thing: Thing = pile.topmost_at(point)
	if thing == null or not quest.is_missing(thing.kind.id):
		return false
	var kind: ThingKind = thing.kind
	quest.find(kind.id)
	treasures.erase(thing)
	var from: Vector2 = thing.position
	pile.take_out(thing)
	_fly(kind, from, board.celebrate(kind.id))
	_effects.add_child(Sparkle.confetti(from))
	thing_found.emit(kind.id)
	sounds.cheer(Sounds.FOUND)
	if quest.is_complete():
		sounds.cheer(Sounds.DONE)
		board.finish()
		done_panel.visible = true
	return true


func _on_pile_settled() -> void:
	var kinds: Array[ThingKind] = TreasureBook.all()
	var wanted: Array[ThingKind] = []
	for i: int in QUEST_RULES.wanted_count:
		wanted.append(kinds.pop_at(pile.rng.randi_range(0, kinds.size() - 1)))
	treasures = Hider.hide(pile, wanted, QUEST_RULES)
	quest = Quest.new(wanted, QUEST_RULES.hint_seconds)
	board.ask(wanted)


func _process(delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	if quest == null:
		return
	quest.tick(delta)
	_hint_wait = maxf(_hint_wait - delta, 0.0)
	if quest.needs_hint() and _hint_wait <= 0.0 and not treasures.is_empty():
		_hint_wait = HINT_REPEAT
		var at: Vector2 = treasures[0].position
		_effects.add_child(Sparkle.twinkle(at))
		hint_shown.emit(at)


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if not click.pressed:
			digger.release()
		elif not try_collect(click.position):
			digger.press(click.position)
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		digger.move(motion.position)
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_1, KEY_2, KEY_3, KEY_4:
			digger.select(key.keycode - KEY_1 as Digger.Tool)
		KEY_R:
			new_pile()
		KEY_F3:
			fps_label.visible = not fps_label.visible
		KEY_F11:
			_toggle_fullscreen()


## The found thing jumps out of the pile and flies to its picture.
func _fly(kind: ThingKind, from: Vector2, to: Vector2) -> void:
	var flyer: MeshInstance2D = MeshInstance2D.new()
	flyer.mesh = ThingMesh.of(kind, RULES.thing_scale)
	flyer.position = from
	_effects.add_child(flyer)
	var tween: Tween = flyer.create_tween()
	tween.tween_property(flyer, "scale", Vector2.ONE * 2.2, FLY_SECONDS * 0.5)
	tween.tween_property(flyer, "position", to, FLY_SECONDS).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(flyer, "scale", Vector2.ONE, FLY_SECONDS)
	tween.tween_callback(flyer.queue_free)


func _done_panel() -> Control:
	var button: Button = Button.new()
	button.text = "All found!   New pile"
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2(910, 180)
	button.size = Vector2(520, 110)
	button.add_theme_font_size_override("font_size", 40)
	button.pressed.connect(new_pile)
	button.visible = false
	_ui.add_child(button)
	return button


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
