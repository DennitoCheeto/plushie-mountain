class_name Gremlin
extends Node2D
## A worker: how it looks, squashes, wobbles and blinks. What it does comes from its job (a subclass
## that overrides `_act`). Its position is where it touches the ground. Any gremlin can be bonked:
## it flies, bounces, sees stars and gets up again. A job with a `_pixel_kind` is pixel art
## (spec 05): its picture comes from its `_sheet` (the raccoons, the bear or the golem), picked by
## what it is doing. Other jobs are still a glowing blob.

enum Mood { HAPPY, ANGRY, SHOUT, DIZZY }
## What a bonk is doing to it right now.
enum Bonk { NONE, FLYING, DAZED }
## How much is drawn: everything; the body and helmet only (a face and a tool are a few pixels
## then); or only a dot of light.
enum Look { NEAR, MIDDLE, FAR }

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

## The lights of all gremlins are drawn together, before the gremlins, so that they cost one draw
## call instead of two per gremlin.
const LIGHT_Z: int = -1
## How big a gremlin's dot of light is when the view is zoomed far out.
const DOT_SIZE: float = 190.0

const HELMET: Color = Color("#ffd23f")
const HELMET_RIM: Color = Color("#c98a12")
## A cheer: how high and how fast it jumps for joy.
const CHEER_JUMP: float = 34.0
const CHEER_SPEED: float = 9.0
## How many frames of the walk play per stride (`_steps` grows by TAU per stride).
const WALK_FRAMES_PER_STRIDE: float = 4.0
## Pictures per second of the animations that just take turns (stars, waving, dancing, flying).
const ANIM_FPS: float = 8.0
## How long a raccoon shows its squashed landing, and its getting up after a bonk, in seconds.
const LANDED_SECONDS: float = 0.15
const GETTING_UP_SECONDS: float = 0.3
## How high a walking raccoon hops (a blob hops twice as high).
const PIXEL_HOP: float = 8.0
## How big a raccoon's dot is far away, in screen pixels of a 1920x1080 view.
const DOT_PIXELS: float = 4.0

## How much of every gremlin is drawn; set from how far the view is zoomed out.
static var look: Look = Look.NEAR
## How wide a raccoon's dot is far away, in world units; set from the zoom.
static var dot_size: float = 30.0
static var _square: ImageTexture
## The meshes of faces, helmets and tools, shared by every gremlin that looks the same.
static var _meshes: Dictionary[String, ArrayMesh] = {}

## The colour shows the job.
var tint: Color
## False for a job that draws its own head, face and helmet (`_dress`).
var has_face: bool = true
## What the player bought; the helmet and the tools come from here.
var gear: Upgrades
## 1 for a small crew; lower in a big one, so that many lights together do not burn to white.
var brightness: float = 1.0
## How many times as big as a raccoon it counts for its head (bonks) and where it turns when it
## tumbles. A blob is scaled by it; a picture is drawn at its own size.
var size: float = 1.0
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
var _face: MeshInstance2D
var _tool: MeshInstance2D
var _skin: ShaderMaterial
var _drawn_face: int = -1
var _helmet: MeshInstance2D
var _dot: Sprite2D
var _drawn_look: Look = Look.NEAR
## The shader numbers last sent, so that they are only sent again when they change.
var _sent_wobble: float = -1.0
var _sent_flash: float = -1.0
var _drawn_helmet: int = 0
## Seconds of cheering left; it stops working meanwhile.
var _cheer_left: float = 0.0
## The pixel-art picture (raccoons only) and what it shows.
var _sprite: Sprite2D
var _anim: PixelArt.Anim = PixelArt.Anim.IDLE
## The blob's own drawings: body, face, helmet and tool (hidden for a raccoon).
var _shapes: Node2D
## True while it walked this frame, and which way it last went (1: right).
var _walked: bool = false
var _facing: float = 1.0
## Seconds left of the squashed landing and of getting up after a bonk (raccoons).
var _landed_left: float = 0.0
var _up_left: float = 0.0


func _init(new_tint: Color, new_gear: Upgrades) -> void:
	tint = new_tint
	gear = new_gear


func _ready() -> void:
	_time = randf() * 9.0
	_pool = Glow.light(Color(tint, 0.42), Vector2(250, 62))
	add_child(_pool)
	_pool.z_index = LIGHT_Z
	_halo = Glow.light(Color(tint, 0.3), Vector2(270, 250))
	_halo.z_index = LIGHT_Z
	add_child(_halo)
	if is_pixel():
		# Far away it is a square dot in its gear colour, not a light.
		_dot = Sprite2D.new()
		_dot.texture = square_texture()
		_dot.modulate = Color(_sheet().colours[_pixel_kind()])
	else:
		_dot = Glow.light(tint.lightened(0.35), Vector2(DOT_SIZE, DOT_SIZE))
	_dot.position = Vector2(0, -HEAD_HEIGHT * size)
	_dot.z_index = LIGHT_Z
	_dot.visible = false
	add_child(_dot)
	_rig = Node2D.new()
	add_child(_rig)
	_shapes = Node2D.new()
	_rig.add_child(_shapes)
	_skin = ShaderMaterial.new()
	_skin.shader = BLOB
	_skin.set_shader_parameter("tint", tint)
	_skin.set_shader_parameter("phase", randf() * TAU)
	var body: ColorRect = ColorRect.new()
	body.material = _skin
	body.size = Vector2(SIZE, SIZE)
	body.position = Vector2(-SIZE / 2.0, -SIZE * 0.84)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shapes.add_child(body)
	_face = MeshInstance2D.new()
	_shapes.add_child(_face)
	_helmet = MeshInstance2D.new()
	_shapes.add_child(_helmet)
	_tool = MeshInstance2D.new()
	_tool.position = Vector2(33, -17)
	_shapes.add_child(_tool)
	_redraw_tool()
	_stars = Node2D.new()
	_stars.visible = false
	_stars.draw.connect(_draw_stars)
	add_child(_stars)
	_dress(_rig)
	if is_pixel():
		_shapes.visible = false
		_halo.visible = false
		_sprite = picture_of(_sheet())
		_sprite.frame = _sheet().frame(_pixel_kind(), _anim, 0)
		_rig.add_child(_sprite)
		_dress_picture(_rig)


## A sprite showing frames of `sheet`, its feet on its position, an art pixel `PixelArt.ART` wide.
static func picture_of(sheet: PixelArt.Sheet) -> Sprite2D:
	var picture: Sprite2D = Sprite2D.new()
	picture.texture = PixelArt.texture(sheet.path)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.hframes = PixelArt.RACCOON_COLUMNS
	picture.vframes = sheet.rows()
	picture.centered = false
	picture.offset = -Vector2(sheet.foot)
	picture.scale = Vector2.ONE * PixelArt.ART
	return picture


func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	_landed_left = maxf(0.0, _landed_left - delta)
	_up_left = maxf(0.0, _up_left - delta)
	if _blink < -randf_range(1.5, 5.0):
		_blink = 0.12
	match bonk_state:
		Bonk.NONE:
			_grace_left = maxf(0.0, _grace_left - delta)
			if _cheer_left > 0.0:
				_cheer(delta)
			else:
				_act(delta)
		Bonk.FLYING:
			_fly(delta)
		Bonk.DAZED:
			_see_stars(delta)
	_animate(delta)


## It drops what it is doing and jumps for joy for `seconds`, then goes back to work.
func cheer(seconds: float) -> void:
	_cheer_left = maxf(_cheer_left, seconds)
	flash = 0.8
	kick(8.0)


func is_cheering() -> bool:
	return _cheer_left > 0.0


## The middle of its head, in the world (the bear's is `size` times as high).
func head() -> Vector2:
	return position + Vector2(0, -HEAD_HEIGHT * size - hop * scale.y)


## The helmet level it wears right now.
func helmet() -> int:
	return _drawn_helmet


## True when its face is drawn (up close; a raccoon's face is part of its picture).
func shows_face() -> bool:
	if is_pixel():
		return _rig.visible
	return _rig.visible and _face.visible


## True for a pixel-art raccoon.
func is_pixel() -> bool:
	return _pixel_kind() >= 0


## The animation its picture plays right now (raccoons only).
func anim() -> PixelArt.Anim:
	return _anim


## The frame of the raccoon sheet it shows, or -1 for a blob.
func frame() -> int:
	return _sprite.frame if _sprite != null else -1


## True when it is drawn as a dot of light only (zoomed far out).
func shows_as_dot() -> bool:
	return _dot.visible and not _rig.visible


## The colour of its dot far away.
func dot_colour() -> Color:
	return _dot.modulate


## A single white pixel, shared by every raccoon's and vehicle's dot.
static func square_texture() -> ImageTexture:
	if _square == null:
		var pixel: Image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
		pixel.fill(Color.WHITE)
		_square = ImageTexture.create_from_image(pixel)
	return _square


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
func _draw_tool_shape(_pen: Pen) -> void:
	pass


## Which of its tools the job holds; each one is drawn once and shared.
func _tool_look() -> int:
	return 0


## Which kind of its `_sheet` the job is drawn as (for raccoons a `PixelArt.Kind`), or -1 for a
## glowing blob.
func _pixel_kind() -> int:
	return -1


## The sheet its pictures come from.
func _sheet() -> PixelArt.Sheet:
	return PixelArt.raccoon_sheet


## How high it hops with each step, in world units.
func _walk_hop() -> float:
	return PIXEL_HOP if is_pixel() else 16.0


## A foot came down while walking.
func _footfall() -> void:
	pass


## True while it carries something in front of it (the walk then shows the carry pictures).
func _carrying() -> bool:
	return false


## The picture the job wants right now (x: `PixelArt.Anim`, y: its frame), or x = -1 to leave it to
## what every raccoon does: walking, carrying or standing and blinking.
func _job_frame() -> Vector2i:
	return Vector2i(-1, 0)


## The walk's frame, from how far it has walked.
func walk_step() -> int:
	return floori(_steps / TAU * WALK_FRAMES_PER_STRIDE)


## Which of `count` pictures that take turns `fps` times a second shows now.
func _beat(count: int, fps: float = ANIM_FPS) -> int:
	return floori(_time * fps) % count


## Lets the job add its own drawings to the body (`rig`), once, when it is made.
func _dress(_rig_node: Node2D) -> void:
	pass


## Lets a pixel-art job lay its own pictures over its picture (`rig`), once, when it is made.
func _dress_picture(_rig_node: Node2D) -> void:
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
	var key: String = "%s %s tool %d" % [get_script().resource_path, tint.to_html(), _tool_look()]
	_tool.mesh = shared_mesh(key, _draw_tool)


## The mesh drawn by `draw` (called with a Pen), made only the first time this key is asked for.
static func shared_mesh(key: String, draw: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var pen: Pen = Pen.new()
		draw.call(pen)
		_meshes[key] = pen.mesh()
	return _meshes[key]


## Hops along the ground towards `x`. True once it is there.
func _step_towards(x: float, speed: float, delta: float) -> bool:
	if absf(position.x - x) <= 2.0:
		return true
	_facing = signf(x - position.x)
	_walked = true
	position.x = move_toward(position.x, x, speed * delta)
	var before: float = sin(_steps)
	_steps += delta * 11.0
	hop = absf(sin(_steps)) * _walk_hop()
	if signf(before) != signf(sin(_steps)):
		kick(-1.3)
		wobble = 0.35
		_footfall()
	return false


func _cheer(delta: float) -> void:
	_cheer_left -= delta
	mood = Mood.SHOUT
	tool_target = -2.4
	hop = absf(sin(_time * CHEER_SPEED)) * CHEER_JUMP
	if _cheer_left <= 0.0:
		_cheer_left = 0.0
		hop = 0.0
		mood = Mood.HAPPY
		tool_target = TOOL_AT_EASE


func _fly(delta: float) -> void:
	_thrown.y += FALL * delta
	position += _thrown * delta
	position.x = maxf(position.x, LEFT_EDGE)
	tumble += _spin * delta
	if position.y < floor_y or _thrown.y <= 0.0:
		return
	position.y = floor_y
	kick(-6.0)
	_landed_left = LANDED_SECONDS
	if _thrown.y > BOUNCE_MIN:
		_thrown = Vector2(_thrown.x * 0.5, -_thrown.y * 0.45)
		_spin *= 0.6
		return
	bonk_state = Bonk.DAZED
	tumble = wrapf(tumble, -PI, PI)
	# A raccoon's stars are part of its picture.
	_stars.visible = not is_pixel()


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
	_up_left = GETTING_UP_SECONDS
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
	# A raccoon is never stretched and turns only by quarter turns, so its pixels stay square;
	# its squash and stretch are drawn into its pictures.
	var stretch: float = squash + 0.025 * sin(_time * 3.2)
	var turn: float = tumble
	if is_pixel():
		_rig.scale = Vector2.ONE
		turn = snappedf(tumble, PI / 2.0)
	else:
		_rig.scale = Vector2(1.0 / (1.0 + stretch * 0.85), 1.0 + stretch)
	# A tumbling body turns around its middle, not around its feet (a blob's rig is already
	# scaled by `size`, a picture's is not).
	var middle: Vector2 = Vector2(0, -HEAD_HEIGHT * 0.75 * size / scale.y)
	_rig.rotation = turn
	_rig.position = middle - middle.rotated(turn) + Vector2(0, -hop)
	_tool.rotation = tool_angle
	if look != _drawn_look:
		_drawn_look = look
		_rig.visible = look != Look.FAR
		_pool.visible = look != Look.FAR and not is_pixel()
		_face.visible = look == Look.NEAR and has_face
		_tool.visible = look == Look.NEAR
		_dot.visible = look == Look.FAR
	if look == Look.FAR:
		if is_pixel():
			_dot.scale = Vector2.ONE * dot_size * _sheet().dot_scale
		else:
			_dot.modulate.a = brightness
		_walked = false
		_check_gear()
		return
	if is_pixel():
		_show_frame()
		# Bought helmets do not show on a raccoon yet; the smasher always wears its own.
		if has_face:
			_drawn_helmet = gear.helmet_level()
		_check_gear()
		return
	if wobble != _sent_wobble:
		_sent_wobble = wobble
		_skin.set_shader_parameter("wobble", wobble)
	if flash != _sent_flash:
		_sent_flash = flash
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
		_face.mesh = shared_mesh("face %d" % face, _draw_face.bind(mood, _blink > 0.0))
	if has_face and gear.helmet_level() != _drawn_helmet:
		_drawn_helmet = gear.helmet_level()
		_helmet.mesh = shared_mesh("helmet %d" % _drawn_helmet, _draw_helmet.bind(_drawn_helmet))
	_check_gear()


## Picks the picture from what it does: a bonk (flying, landing, stars, getting up), a cheer, what
## its job shows (`_job_frame`), a walk (carrying or not), or standing and blinking. What its sheet
## has no pictures for shows it standing.
func _show_frame() -> void:
	var sheet: PixelArt.Sheet = _sheet()
	var pick: Vector2i = _bonk_frame()
	if pick.x < 0 and _cheer_left > 0.0:
		pick = Vector2i(PixelArt.Anim.CHEER, int(hop > CHEER_JUMP * 0.4))
	if pick.x < 0:
		pick = _job_frame()
	if pick.x < 0 and _walked:
		pick = Vector2i(PixelArt.Anim.CARRY if _carrying() else PixelArt.Anim.WALK, walk_step())
	if pick.x < 0 or not sheet.has(pick.x as PixelArt.Anim):
		pick = Vector2i(PixelArt.Anim.IDLE, int(_blink > 0.0))
	_walked = false
	_anim = pick.x as PixelArt.Anim
	_sprite.frame = sheet.frame(_pixel_kind(), _anim, pick.y)
	# A flipped picture is mirrored inside its cell: the feet move with it.
	var flipped: bool = _facing < 0.0 and sheet.flips
	_sprite.flip_h = flipped
	var foot: int = sheet.foot.x
	_sprite.offset.x = -(sheet.cell.x - 1 - foot if flipped else foot)


## The picture of a bonk, or x = -1 when it is not bonked.
func _bonk_frame() -> Vector2i:
	var at: int = -1
	match bonk_state:
		Bonk.FLYING:
			at = PixelArt.BONK_LANDED if _landed_left > 0.0 else PixelArt.BONK_FLYING
		Bonk.DAZED:
			at = PixelArt.BONK_LANDED if _landed_left > 0.0 else PixelArt.BONK_STARS + _beat(2)
		_:
			if _up_left > 0.0:
				at = PixelArt.BONK_GETTING_UP
	return Vector2i(PixelArt.Anim.BONK if at >= 0 else -1, maxi(at, 0))


static func _draw_face(pen: Pen, face_mood: Mood, blinking: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = Vector2(9.0 + side * 13.0, -38.0)
		if face_mood == Mood.DIZZY:
			# Crossed-out eyes.
			for slant: float in [-1.0, 1.0]:
				var arm: Vector2 = Vector2(7, 7 * slant)
				pen.line(at - arm, at + arm, INK, 4.0)
		elif blinking:
			pen.arc(at + Vector2(0, -2), 7, 0.25, PI - 0.25, 10, INK, 3.5)
		else:
			pen.oval(at, 9.5, 11.0, INK)
			pen.oval(at, 7.8, 9.3, Color.WHITE)
			pen.circle(at + Vector2(2.5, 1), 4.6, INK)
			pen.circle(at + Vector2(4, -1.5), 1.8, Color.WHITE)
			if face_mood != Mood.HAPPY:
				var brow_from: Vector2 = at + Vector2(-9, -13 - side * 4)
				pen.line(brow_from, at + Vector2(9, -13 + side * 4), INK, 4.0)
		pen.oval(Vector2(9.0 + side * 25.0, -25), 6, 3.5, Color(1.0, 0.45, 0.7, 0.55))
	var mouth: Vector2 = Vector2(10, -23)
	if face_mood == Mood.SHOUT or face_mood == Mood.DIZZY:
		pen.oval(mouth + Vector2(0, 2), 6, 7, INK)
		pen.oval(mouth + Vector2(0, 5), 3.5, 2.5, Color("#ff7fa6"))
	else:
		pen.arc(mouth + Vector2(0, -3), 7, 0.3, PI - 0.3, 12, INK, 3.5)
		pen.rect(Rect2(mouth.x + 1, mouth.y + 2, 4, 4), Color.WHITE)


## A yellow hard hat that grows with each level; from the second one it has a lamp.
static func _draw_helmet(pen: Pen, level: int) -> void:
	if level <= 0:
		return
	var width: float = 25.0 + 5.0 * level
	var height: float = 13.0 + 5.0 * level
	var base: Vector2 = Vector2(6, -60)
	var dome: PackedVector2Array = []
	for i: int in 17:
		var angle: float = PI + i * PI / 16.0
		dome.append(base + Vector2(cos(angle) * width, sin(angle) * height))
	pen.polygon(dome, HELMET)
	dome.append(dome[0])
	pen.polyline(dome, HELMET_RIM, 3.0)
	pen.line(base + Vector2(0, -height), base + Vector2(0, -2), HELMET_RIM, 4.0)
	var brim: Rect2 = Rect2(base.x - width - 8.0, base.y - 3.0, width * 2.0 + 16.0, 6.0)
	pen.rect(brim, HELMET_RIM)
	if level >= 2:
		var lamp: Vector2 = base + Vector2(width * 0.62, -height * 0.55)
		pen.circle(lamp, 4.0 + 2.0 * level, INK)
		pen.circle(lamp, 2.5 + 2.0 * level, Color("#fff6c2"))


## The tool and the little hand around it.
func _draw_tool(pen: Pen) -> void:
	_draw_tool_shape(pen)
	pen.oval(Vector2.ZERO, 8, 7.5, INK)
	pen.oval(Vector2.ZERO, 6, 5.5, tint.lightened(0.25))
