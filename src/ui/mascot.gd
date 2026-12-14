class_name Mascot
extends Control
## The Foreman on the screen (spec 07 §9): an old raccoon with a hard hat and a clipboard. When
## something big happens for the first time (`ForemanTalk`) he walks in at the bottom left, above
## the keys, and explains it in a speech bubble, a line at a time. Clicking the bubble shows the
## next line; "Close" sends him off at once; a line he is left alone with goes on by itself. Then he
## waves and walks off. The game keeps running, and he hides while a menu is open, so he never
## covers a button. (The class `Foreman` is something else: it spreads the crew over the levels.)

## His pictures, a row each on `PixelArt.FOREMAN`.
enum Anim { WALK, TALK, POINT, WAVE }
enum State { AWAY, COMING, TALKING, WAVING, GOING }

## Screen pixels per art pixel.
const SCALE: int = 5
## Where his feet stand while he talks, in screen pixels: left, above the keys.
const STAND: Vector2 = Vector2(140.0, Main.SCREEN.y - 92.0)
## How fast he walks in and off, in screen pixels a second.
const WALK_SPEED: float = 320.0
## A foot on the ground moves back this many art pixels a picture (as the crew's walk).
const STRIDE_STEP: float = 2.0
## Talking, pointing and waving pictures change this often a second.
const TALK_FPS: float = 6.0
const WAVE_FPS: float = 4.0
## A new line: he points at the bubble first (the first line) and moves his mouth a while.
const POINT_SECONDS: float = 1.2
const SPEAK_SECONDS: float = 1.8
## He blinks every few seconds while he listens.
const BLINK_EVERY: float = 3.0
const BLINK_SECONDS: float = 0.15
const WAVE_SECONDS: float = 1.0
## The bubble: its left edge and its bottom, from his feet, and how wide its text runs.
const BUBBLE_FROM_FEET: Vector2 = Vector2(27.0 * SCALE, -20.0 * SCALE)
const TEXT_WIDTH: float = 640.0
## The tail of the bubble: square steps down towards his mouth.
const TAIL_STEP: float = 9.0
const TAIL_STEPS: int = 3
## The tail's edge: as wide as one art pixel of the frame, in the frame's lit edge colour.
const TAIL_EDGE: float = PixelArt.UI_SCALE
const TAIL_EDGE_COLOUR: Color = Color("#3a4466")
const MORE: String = "%d / %d  ·  click for more"
const LAST: String = "%d / %d  ·  click to close"
const NAME: String = "The Foreman"

var talk: ForemanTalk = ForemanTalk.new()
## The tree, for naming eras and what they open.
var tree: SkillTree
## Seconds a line shows when nobody clicks it.
var line_seconds: float = 9.0
## While this says true (a menu is open) he hides and waits.
var blocked: Callable = func() -> bool: return false

var state: State = State.AWAY
## The moment he explains now (&"": none).
var moment: StringName = &""
var lines: PackedStringArray = []
## The line showing.
var line: int = 0
var picture: Sprite2D
var bubble: PanelContainer
var line_label: Label
var more_label: Label
var close_button: Button
## Where his feet are on the screen.
var feet: Vector2 = Vector2(-STAND.x, STAND.y)

var _anim: Anim = Anim.WALK
var _frame: int = 0
var _walked: float = 0.0
var _for: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture = PixelArt.part(
		PixelArt.FOREMAN,
		PixelArt.FOREMAN_CELL,
		PixelArt.FOREMAN_FOOT,
		PixelArt.FOREMAN_COLUMNS,
		PixelArt.FOREMAN_FRAMES.size()
	)
	picture.scale = Vector2.ONE * SCALE
	add_child(picture)
	bubble = PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", MenuStyle.frame(&"window", Vector2(22, 14)))
	bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bubble.gui_input.connect(_on_bubble_input)
	var inside: VBoxContainer = VBoxContainer.new()
	inside.add_theme_constant_override("separation", 10)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(inside)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label: Label = MenuStyle.label(NAME, MenuStyle.TEXT_SIZE, MenuStyle.GOLD)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	close_button = MenuStyle.button("Close")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	top.add_child(close_button)
	inside.add_child(top)
	line_label = MenuStyle.label("")
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.custom_minimum_size = Vector2(TEXT_WIDTH, 0.0)
	inside.add_child(line_label)
	more_label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	inside.add_child(more_label)
	add_child(bubble)
	_hide_all()


## `happened`: every big moment so far, in order. When he is away and there is one he has not
## explained, he comes and explains it.
func look(happened: Array[StringName]) -> void:
	var next: StringName = talk.next(happened)
	if state == State.AWAY and next != &"" and not blocked.call():
		_come(next)


## He comes and explains this now, also when he did before; when he is already talking, from the start.
func explain(what: StringName) -> void:
	if state == State.TALKING:
		moment = what
		lines = ForemanTalk.lines(what, tree)
		line = 0
		_show_line()
	else:
		_come(what)


## The settings switch: off, he leaves at once and stays away.
func set_on(value: bool) -> void:
	talk.on = value
	if not value and state != State.AWAY:
		if moment != &"":
			talk.say(moment)
		moment = &""
		state = State.AWAY
		_hide_all()


## Shows the next line, or sends him off after the last one.
func next_line() -> void:
	if state != State.TALKING:
		return
	line += 1
	if line >= lines.size():
		close()
		return
	_show_line()


## The player is done with him: the moment counts as explained and he waves and walks off.
func close() -> void:
	if state != State.TALKING:
		return
	talk.say(moment)
	bubble.visible = false
	queue_redraw()
	state = State.WAVING
	_for = 0.0


## Where on the screen he and his bubble are (for keeping buttons free).
func covered() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if not picture.visible:
		return rects
	# His cell down to the row his feet stand on (nothing is drawn below it).
	var cell: Vector2 = Vector2(PixelArt.FOREMAN_CELL.x, PixelArt.FOREMAN_FOOT.y + 1) * SCALE
	rects.append(Rect2(feet - Vector2(PixelArt.FOREMAN_FOOT * SCALE), cell))
	if bubble.visible:
		rects.append(bubble.get_global_rect())
	return rects


func _process(delta: float) -> void:
	if state == State.AWAY:
		return
	var hidden: bool = blocked.call()
	picture.visible = not hidden
	bubble.visible = not hidden and state == State.TALKING
	if hidden:
		return
	match state:
		State.COMING:
			_walk(delta, 1.0)
			if feet.x >= STAND.x:
				feet.x = STAND.x
				state = State.TALKING
				_show_line()
		State.TALKING:
			_for += delta
			if _for >= line_seconds:
				next_line()
			else:
				_talk_frame()
		State.WAVING:
			_for += delta
			_set_frame(Anim.WAVE, int(_for * WAVE_FPS))
			if _for >= WAVE_SECONDS:
				state = State.GOING
		State.GOING:
			_walk(delta, -1.0)
			if feet.x <= _offstage():
				state = State.AWAY
				moment = &""
				_hide_all()
	_place()


func _come(next: StringName) -> void:
	moment = next
	lines = ForemanTalk.lines(next, tree)
	line = 0
	state = State.COMING
	feet = Vector2(_offstage(), STAND.y)
	_walked = 0.0
	picture.visible = true
	_place()


## Far enough left that none of him shows.
func _offstage() -> float:
	return -float(PixelArt.FOREMAN_CELL.x - PixelArt.FOREMAN_FOOT.x) * SCALE


func _walk(delta: float, way: float) -> void:
	var step: float = WALK_SPEED * delta
	feet.x += step * way
	_walked += step / SCALE
	picture.flip_h = way < 0.0
	_set_frame(Anim.WALK, int(_walked / STRIDE_STEP))


func _show_line() -> void:
	_for = 0.0
	line_label.text = lines[line]
	var last: bool = line == lines.size() - 1
	more_label.text = (LAST if last else MORE) % [line + 1, lines.size()]
	bubble.visible = true
	bubble.reset_size()
	_place()


## Points at the bubble with the first line, moves his mouth a while, then listens and blinks.
func _talk_frame() -> void:
	var picture_at: int = int(_for * TALK_FPS)
	if line == 0 and _for < POINT_SECONDS:
		_set_frame(Anim.POINT, picture_at)
	elif _for < SPEAK_SECONDS:
		_set_frame(Anim.TALK, picture_at % 2)
	else:
		var blinking: bool = fmod(_for, BLINK_EVERY) < BLINK_SECONDS
		_set_frame(Anim.TALK, 2 if blinking else 1)


func _set_frame(anim: Anim, step: int) -> void:
	_anim = anim
	_frame = step % PixelArt.FOREMAN_FRAMES[anim]
	picture.frame = anim * PixelArt.FOREMAN_COLUMNS + _frame
	if anim != Anim.WALK:
		picture.flip_h = false


## His feet on whole art pixels, the bubble beside his head, the tail between.
func _place() -> void:
	var foot: Vector2 = Vector2(PixelArt.FOREMAN_FOOT)
	if picture.flip_h:
		# Mirrored inside the cell: the feet move to the other side of it.
		foot.x = PixelArt.FOREMAN_CELL.x - foot.x
	picture.offset = -foot
	picture.position = (feet / SCALE).round() * SCALE
	if bubble.visible:
		var corner: Vector2 = STAND + BUBBLE_FROM_FEET
		bubble.position = Vector2(corner.x, corner.y - bubble.size.y).round()
	queue_redraw()


func _draw() -> void:
	if not bubble.visible or not picture.visible:
		return
	# Smaller and smaller squares from the bubble's lower left corner towards his mouth, dark with
	# the bubble's lighter edge around them (all edges first, so the squares join).
	var squares: Array[Rect2] = []
	var bottom: float = bubble.get_rect().end.y - TAIL_STEP * 2.0
	for i: int in TAIL_STEPS:
		var side: float = TAIL_STEP * (TAIL_STEPS - i)
		var spot: Vector2 = Vector2(bubble.position.x - (i + 1) * TAIL_STEP * 1.5, bottom - side)
		squares.append(Rect2(spot + Vector2(0.0, i * TAIL_STEP * 0.5), Vector2.ONE * side))
	for square: Rect2 in squares:
		draw_rect(square.grow(TAIL_EDGE), TAIL_EDGE_COLOUR)
	for square: Rect2 in squares:
		draw_rect(square, MenuStyle.DARK)


func _hide_all() -> void:
	picture.visible = false
	bubble.visible = false
	queue_redraw()


func _on_bubble_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		next_line()
		bubble.accept_event()
