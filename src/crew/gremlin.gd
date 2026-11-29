class_name Gremlin
extends Node2D
## A tiny glowing squishy blob: how it looks, squashes, wobbles and blinks. What it does comes from
## its job (a subclass that overrides `_act`). Its position is where it touches the ground.

enum Mood { HAPPY, ANGRY, SHOUT }

const BLOB: Shader = preload("res://src/crew/blob.gdshader")
const SIZE: float = 92.0
const INK: Color = Color("#14102b")
## How far the tool is swung back when nothing is going on, in radians.
const TOOL_AT_EASE: float = -0.7

## The colour shows the job.
var tint: Color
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

var _time: float = 0.0
var _blink: float = 1.0
var _halo: Sprite2D
var _pool: Sprite2D
var _rig: Node2D
var _face: Node2D
var _tool: Node2D
var _skin: ShaderMaterial
var _drawn_face: int = -1


func _init(new_tint: Color) -> void:
	tint = new_tint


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
	_tool = Node2D.new()
	_tool.position = Vector2(33, -17)
	_tool.draw.connect(_draw_tool)
	_rig.add_child(_tool)


func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < -randf_range(1.5, 5.0):
		_blink = 0.12
	_act(delta)
	_animate(delta)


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
	_rig.position = Vector2(0, -hop)
	_tool.rotation = tool_angle
	_skin.set_shader_parameter("wobble", wobble)
	_skin.set_shader_parameter("flash", flash)
	# The pool of light stays on the ground under a leaping gremlin.
	var height: float = maxf(0.0, floor_y - position.y + hop)
	_pool.position = Vector2(0, floor_y - position.y + 2.0)
	_pool.modulate.a = 0.42 * clampf(1.0 - height / 420.0, 0.15, 1.0)
	_halo.position = Vector2(0, -hop - 36.0)
	_halo.modulate.a = 0.27 + 0.04 * sin(_time * 4.0) + flash * 0.35
	# The face is redrawn only when it changes, which keeps a big crew cheap.
	var face: int = mood * 2 + int(_blink > 0.0)
	if face != _drawn_face:
		_drawn_face = face
		_face.queue_redraw()


func _draw_face() -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = Vector2(9.0 + side * 13.0, -38.0)
		if _blink > 0.0:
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
	if mood == Mood.SHOUT:
		_oval(_face, mouth + Vector2(0, 2), 6, 7, INK)
		_oval(_face, mouth + Vector2(0, 5), 3.5, 2.5, Color("#ff7fa6"))
	else:
		_face.draw_arc(mouth + Vector2(0, -3), 7, 0.3, PI - 0.3, 12, INK, 3.5, true)
		_face.draw_rect(Rect2(mouth.x + 1, mouth.y + 2, 4, 4), Color.WHITE)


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
