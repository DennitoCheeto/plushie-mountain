class_name Gremlin
extends Node2D
## A tiny glowing squishy blob: how it looks, squashes, wobbles and blinks. What it does comes from
## its job (a subclass that overrides `_act`). Its position is where it touches the ground. Any
## gremlin can be bonked: it flies, bounces, sees stars and gets up again.

enum Mood { HAPPY, ANGRY, SHOUT, DIZZY }
## What a bonk is doing to it right now.
enum Bonk { NONE, FLYING, DAZED }

const BLOB: Shader = preload("res://src/crew/blob.gdshader")
const SIZE: float = 92.0
const INK: Color = Color("#14102b")
## How far the tool is swung back when nothing is going on, in radians.
const TOOL_AT_EASE: float = -0.7
## How high above its feet the middle of the head is.
const HEAD_HEIGHT: float = 46.0
## A bonked gremlin is thrown with this speed, and pulled down this fast.
const THROWN: Vector2 = Vector2(-230.0, -620.0)
const FALL: float = 2000.0
## It stops bouncing below this landing speed, and never flies further left than this.
const BOUNCE_MIN: float = 240.0
const LEFT_EDGE: float = 50.0

const HELMET: Color = Color("#ffd23f")
const HELMET_RIM: Color = Color("#c98a12")

## The colour shows the job.
var tint: Color
## What the player bought; the helmet and the tools come from here.
var gear: Upgrades
## 1 for a small crew; lower in a big one, so that many lights together do not burn to white.
var brightness: float = 1.0
var floor_y: float = 0.0
var mood: Mood = Mood.HAPPY
var squash: float = 0.0
var squash_speed: float = 0.0
## While true the job sets `squash` itself, without the spring.
var squash_held: bool = false
var wobble: float = 0.0
var flash: float = 0.0
## How far the body is lifted while walking.
var hop: float = 0.0
var tool_angle: float = TOOL_AT_EASE
var tool_target: float = TOOL_AT_EASE
var bonk_state: Bonk = Bonk.NONE
## How far the body is turned, in radians.
var tumble: float = 0.0

var _thrown: Vector2
var _spin: float = 0.0
var _daze_left: float = 0.0
var _grace_seconds: float = 0.0
var _grace_left: float = 0.0
var _stars: Node2D
var _time: float = 0.0
var _steps: float = 0.0
var _blink: float = 1.0
var _halo: Sprite2D
var _pool: Sprite2D
var _rig: Node2D
var _face: Node2D
var _tool: Node2D
var _skin: ShaderMaterial
var _drawn_face: int = -1
var _helmet: Node2D
var _drawn_helmet: int = 0


func _init(new_tint: Color, new_gear: Upgrades) -> void:
	tint = new_tint
	gear = new_gear


func _ready() -> void:
	_time = randf() * 9.0
	_pool = Glow.light(Color(tint, 0.42), Vector2(250, 62))
	add_child(_pool)
	_halo = Glow.light(Color(tint, 0.3), Vector2(270, 250))
	add_child(_halo)
	_rig = Node2D.new()
	add_child(_rig)
	_skin = ShaderMaterial.new()
	_skin.shader = BLOB
	_skin.set_shader_parameter("tint", tint)
	_skin.set_shader_parameter("phase", randf() * TAU)
	var body: ColorRect = ColorRect.new()
	body.material = _skin
	body.size = Vector2(SIZE, SIZE)
	body.position = Vector2(-SIZE / 2.0, -SIZE * 0.84)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rig.add_child(body)
	_face = Node2D.new()
	_face.draw.connect(_draw_face)
	_rig.add_child(_face)
	_helmet = Node2D.new()
	_helmet.draw.connect(_draw_helmet)
	_rig.add_child(_helmet)
	_tool = Node2D.new()
	_tool.position = Vector2(33, -17)
	_tool.draw.connect(_draw_tool)
	_rig.add_child(_tool)
	_stars = Node2D.new()
	_stars.visible = false
	_stars.draw.connect(_draw_stars)
	add_child(_stars)


func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < -randf_range(1.5, 5.0):
		_blink = 0.12
	match bonk_state:
		Bonk.NONE:
			_grace_left = maxf(0.0, _grace_left - delta)
			_act(delta)
		Bonk.FLYING:
			_fly(delta)
		Bonk.DAZED:
			_see_stars(delta)
	_animate(delta)


## The middle of its head, in the world.
func head() -> Vector2:
	return position + Vector2(0, -HEAD_HEIGHT - hop)


## The helmet level it wears right now.
func helmet() -> int:
	return _drawn_helmet


func is_bonked() -> bool:
	return bonk_state != Bonk.NONE


func can_be_bonked() -> bool:
	return bonk_state == Bonk.NONE and _grace_left <= 0.0


## Something landed on its head: it flies, bounces, lies seeing stars for `daze_seconds` and gets up.
## For `grace_seconds` after that nothing can bonk it again.
func bonk(daze_seconds: float, grace_seconds: float) -> void:
	if not can_be_bonked():
		return
	bonk_state = Bonk.FLYING
	_daze_left = daze_seconds
	_grace_seconds = grace_seconds
	_thrown = THROWN * Vector2(randf_range(0.8, 1.25), randf_range(0.85, 1.15))
	_spin = -randf_range(9.0, 13.0)
	mood = Mood.DIZZY
	hop = 0.0
	squash_held = false
	tool_target = 1.4
	flash = 0.8
	kick(-8.0)
	_was_bonked()


## A push on the jelly: positive stretches, negative flattens.
func kick(amount: float) -> void:
	squash_speed += amount
	wobble = 1.0


## What the job does this frame.
func _act(_delta: float) -> void:
	pass


## What the job holds, drawn from the hand towards the right.
func _draw_tool_shape(_on: Node2D) -> void:
	pass


## The job starts over after a bonk.
func _got_up() -> void:
	pass


## What the job does the moment it is hit.
func _was_bonked() -> void:
	pass


## Lets the job redraw its own gear once a purchase changed it.
func _check_gear() -> void:
	pass


## Redraws the tool in the hand.
func _redraw_tool() -> void:
	_tool.queue_redraw()


## Hops along the ground towards `x`. True once it is there.
func _step_towards(x: float, speed: float, delta: float) -> bool:
	if absf(position.x - x) <= 2.0:
		return true
	position.x = move_toward(position.x, x, speed * delta)
	var before: float = sin(_steps)
	_steps += delta * 11.0
	hop = absf(sin(_steps)) * 16.0
	if signf(before) != signf(sin(_steps)):
		kick(-1.3)
		wobble = 0.35
	return false


func _fly(delta: float) -> void:
	_thrown.y += FALL * delta
	position += _thrown * delta
	position.x = maxf(position.x, LEFT_EDGE)
	tumble += _spin * delta
	if position.y < floor_y or _thrown.y <= 0.0:
		return
	position.y = floor_y
	kick(-6.0)
	if _thrown.y > BOUNCE_MIN:
		_thrown = Vector2(_thrown.x * 0.5, -_thrown.y * 0.45)
		_spin *= 0.6
		return
	bonk_state = Bonk.DAZED
	tumble = wrapf(tumble, -PI, PI)
	_stars.visible = true


func _see_stars(delta: float) -> void:
	tumble = lerp_angle(tumble, -0.3, minf(1.0, delta * 12.0))
	squash = -0.22
	squash_speed = 0.0
	_stars.queue_redraw()
	_daze_left -= delta
	if _daze_left > 0.0:
		return
	bonk_state = Bonk.NONE
	_grace_left = _grace_seconds
	_stars.visible = false
	tumble = 0.0
	mood = Mood.HAPPY
	tool_target = TOOL_AT_EASE
	kick(7.0)
	_got_up()


## Little stars circling above the head.
func _draw_stars() -> void:
	for i: int in 3:
		var angle: float = _time * 5.0 + i * TAU / 3.0
		var at: Vector2 = Vector2(cos(angle) * 38.0, -82.0 + sin(angle) * 11.0)
		var points: PackedVector2Array = []
		for corner: int in 10:
			var radius: float = 11.0 if corner % 2 == 0 else 4.5
			points.append(at + Vector2.from_angle(corner * TAU / 10.0 + _time * 3.0) * radius)
		_stars.draw_colored_polygon(points, Color("#ffd977"))


func _animate(delta: float) -> void:
	if not squash_held:
		# A slow frame must not make the spring fly apart.
		var step: float = minf(delta, 1.0 / 30.0)
		squash_speed += (-squash * 210.0 - squash_speed * 11.0) * step
		squash = clampf(squash + squash_speed * step, -0.48, 0.48)
	wobble = move_toward(wobble, 0.0, delta * 1.8)
	flash = move_toward(flash, 0.0, delta * 3.5)
	tool_angle = lerp_angle(tool_angle, tool_target, minf(1.0, delta * 14.0))
	var stretch: float = squash + 0.025 * sin(_time * 3.2)
	_rig.scale = Vector2(1.0 / (1.0 + stretch * 0.85), 1.0 + stretch)
	# A tumbling body turns around its middle, not around its feet.
	var middle: Vector2 = Vector2(0, -HEAD_HEIGHT * 0.75)
	_rig.rotation = tumble
	_rig.position = middle - middle.rotated(tumble) + Vector2(0, -hop)
	_tool.rotation = tool_angle
	_skin.set_shader_parameter("wobble", wobble)
	_skin.set_shader_parameter("flash", flash)
	# The pool of light stays on the ground under a leaping gremlin.
	var height: float = maxf(0.0, floor_y - position.y + hop)
	_pool.position = Vector2(0, floor_y - position.y + 2.0)
	_pool.modulate.a = 0.42 * clampf(1.0 - height / 420.0, 0.15, 1.0) * brightness
	_halo.position = Vector2(0, -hop - 36.0)
	_halo.modulate.a = (0.27 + 0.04 * sin(_time * 4.0) + flash * 0.35) * brightness
	# The face and the gear are redrawn only when they change, which keeps a big crew cheap.
	var face: int = mood * 2 + int(_blink > 0.0)
	if face != _drawn_face:
		_drawn_face = face
		_face.queue_redraw()
	if gear.level(Upgrades.Item.HELMET) != _drawn_helmet:
		_drawn_helmet = gear.level(Upgrades.Item.HELMET)
		_helmet.queue_redraw()
	_check_gear()


func _draw_face() -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = Vector2(9.0 + side * 13.0, -38.0)
		if mood == Mood.DIZZY:
			# Crossed-out eyes.
			for slant: float in [-1.0, 1.0]:
				var arm: Vector2 = Vector2(7, 7 * slant)
				_face.draw_line(at - arm, at + arm, INK, 4.0, true)
		elif _blink > 0.0:
			_face.draw_arc(at + Vector2(0, -2), 7, 0.25, PI - 0.25, 10, INK, 3.5, true)
		else:
			_oval(_face, at, 9.5, 11.0, INK)
			_oval(_face, at, 7.8, 9.3, Color.WHITE)
			_face.draw_circle(at + Vector2(2.5, 1), 4.6, INK, true, -1.0, true)
			_face.draw_circle(at + Vector2(4, -1.5), 1.8, Color.WHITE, true, -1.0, true)
			if mood != Mood.HAPPY:
				var brow_from: Vector2 = at + Vector2(-9, -13 - side * 4)
				_face.draw_line(brow_from, at + Vector2(9, -13 + side * 4), INK, 4.0, true)
		_oval(_face, Vector2(9.0 + side * 25.0, -25), 6, 3.5, Color(1.0, 0.45, 0.7, 0.55))
	var mouth: Vector2 = Vector2(10, -23)
	if mood == Mood.SHOUT or mood == Mood.DIZZY:
		_oval(_face, mouth + Vector2(0, 2), 6, 7, INK)
		_oval(_face, mouth + Vector2(0, 5), 3.5, 2.5, Color("#ff7fa6"))
	else:
		_face.draw_arc(mouth + Vector2(0, -3), 7, 0.3, PI - 0.3, 12, INK, 3.5, true)
		_face.draw_rect(Rect2(mouth.x + 1, mouth.y + 2, 4, 4), Color.WHITE)


## A yellow hard hat that grows with each level; from the second one it has a lamp.
func _draw_helmet() -> void:
	var level: int = _drawn_helmet
	if level <= 0:
		return
	var width: float = 25.0 + 5.0 * level
	var height: float = 13.0 + 5.0 * level
	var base: Vector2 = Vector2(6, -60)
	var dome: PackedVector2Array = []
	for i: int in 17:
		var angle: float = PI + i * PI / 16.0
		dome.append(base + Vector2(cos(angle) * width, sin(angle) * height))
	_helmet.draw_colored_polygon(dome, HELMET)
	dome.append(dome[0])
	_helmet.draw_polyline(dome, HELMET_RIM, 3.0, true)
	_helmet.draw_line(base + Vector2(0, -height), base + Vector2(0, -2), HELMET_RIM, 4.0, true)
	var brim: Rect2 = Rect2(base.x - width - 8.0, base.y - 3.0, width * 2.0 + 16.0, 6.0)
	_helmet.draw_rect(brim, HELMET_RIM)
	if level >= 2:
		var lamp: Vector2 = base + Vector2(width * 0.62, -height * 0.55)
		_helmet.draw_circle(lamp, 4.0 + 2.0 * level, INK, true, -1.0, true)
		_helmet.draw_circle(lamp, 2.5 + 2.0 * level, Color("#fff6c2"), true, -1.0, true)


## The tool and the little hand around it.
func _draw_tool() -> void:
	_draw_tool_shape(_tool)
	_oval(_tool, Vector2.ZERO, 8, 7.5, INK)
	_oval(_tool, Vector2.ZERO, 6, 5.5, tint.lightened(0.25))


func _oval(on: CanvasItem, at: Vector2, rx: float, ry: float, color: Color) -> void:
	var points: PackedVector2Array = Shapes.ellipse(at, rx, ry, 24)
	on.draw_colored_polygon(points, color)
	points.append(points[0])
	on.draw_polyline(points, color, 1.0, true)
