class_name Gremlin
extends Node2D
## A worker, drawn in pixel art (spec 05): its picture comes from its `_sheet` (the raccoons, the
## bear or the golem), picked by what it is doing. What it does comes from its job (a subclass that
## overrides `_act`). Its position is where it touches the ground. Any worker can be bonked: it
## flies, bounces, sees stars and gets up again. Far away it is a square dot in its colour.

## What a bonk is doing to it right now.
enum Bonk { NONE, FLYING, DAZED }
## How much is drawn: its picture, or only a dot.
enum Look { NEAR, FAR }

## How high above its feet the middle of the head is.
const HEAD_HEIGHT: float = 46.0
## A bonked worker is thrown with this speed, and pulled down this fast.
const THROWN: Vector2 = Vector2(-230.0, -620.0)
const FALL: float = 2000.0
## It stops bouncing below this landing speed, and never flies further left than this.
const BOUNCE_MIN: float = 240.0
const LEFT_EDGE: float = 50.0

## The dots of the whole crew are drawn together, before the crew, so that they cost one draw call.
const DOT_Z: int = -1
## A cheer: how high and how fast it jumps for joy.
const CHEER_JUMP: float = 34.0
const CHEER_SPEED: float = 9.0
## The walk (spec 06 §10). A raccoon's stride (each foot steps once) is this long: as far as a foot
## on the ground moves back in the walk's 8 pictures (2 art pixels each), so its feet never slide.
## The walk plays as fast as it goes, up to `MAX_STRIDES` a second; faster than that it bounds: a
## foot is on the ground for the same short way, then it leaps to the next footfall.
const STRIDE: float = 8.0 * 2.0 * PixelArt.ART
const MAX_STRIDES: float = 3.5
## A leap rises this much for each world unit it is long, and at most `LEAP`.
const LEAP_RISE: float = 0.2
const LEAP: float = 28.0
## How far it goes on its first steps showing the push-off picture, and how long it shows its
## braking picture after stopping and its turning picture (it stands while it turns round).
const START_WAY: float = 2.0 * 2.0 * PixelArt.ART
const STOP_SECONDS: float = 0.1
const TURN_SECONDS: float = 0.1
## Climbing, its four pictures play once for every two rungs of the ladder.
const CLIMB_CYCLE: float = 2.0 * PixelArt.LADDER_TILE.y * PixelArt.ART
## On a lift it bumps now and then (`Anim.RIDE`'s second picture), every this many seconds.
const RIDE_BUMP: float = 1.6
const RIDE_BUMP_SECONDS: float = 0.15
## Pictures per second of the animations that just take turns (stars, waving, dancing, flying).
const ANIM_FPS: float = 8.0
## How long a raccoon shows its squashed landing, and its getting up after a bonk, in seconds.
const LANDED_SECONDS: float = 0.15
const GETTING_UP_SECONDS: float = 0.3
## How big a raccoon's dot is far away, in screen pixels of a 1920x1080 view.
const DOT_PIXELS: float = 4.0

## How much of every worker is drawn; set from how far the view is zoomed out.
static var look: Look = Look.NEAR
## How wide a raccoon's dot is far away, in world units; set from the zoom.
static var dot_size: float = 30.0
static var _square: ImageTexture
## The quarry's levels and the ladders in the shaft (spec 06 §4); set by `Main`. Without it every
## worker stays on the ground.
static var pit: Pit
## The lifts in the shaft (spec 06 §5); set by `Main`. Bears ride them, haulers below load them.
static var lifts: Lifts
## The conveyor belts (spec 06 §5); set by `Main`. Haulers leave their loads at a belt's end.
static var belts: Belts
## Where the road home runs on the ground (world x from, to; spec 08b §7): once it is paved, raccoons walk
## faster on it (`Upgrades.factor(&"road")`). Set by `Main`; nothing while from is past to.
static var road: Vector2 = Vector2(INF, -INF)

## The colour of its job (its hit sparks).
var tint: Color
## False for a job that never wears a bought helmet (the golem).
var wears_helmet: bool = true
## What the player bought; the helmet and the tools come from here.
var gear: Upgrades
## How many times as big as a raccoon it counts for its head (bonks) and where it turns when it
## tumbles. The picture is drawn at its own size.
var size: float = 1.0
var floor_y: float = 0.0
## How far the body is lifted while walking.
var hop: float = 0.0
var bonk_state: Bonk = Bonk.NONE
## How far the body is turned, in radians (shown by quarter turns).
var tumble: float = 0.0
## The level of the pit it stands on (0: the ground), and the one its job is on: it walks to the
## shaft and climbs a ladder to get there (`_travel`).
var level: int = 0
var goal: int = 0
## Sent away (spec 07 §10): it waves, goes up to the ground and walks off to `_leave_x`, then is
## gone. It works no more meanwhile.
var leaving: bool = false
## How far below a level's floor line it walks (its lane).
var walk_depth: float = 0.0

var _thrown: Vector2
var _spin: float = 0.0
var _daze_left: float = 0.0
var _grace_seconds: float = 0.0
var _grace_left: float = 0.0
var _time: float = 0.0
## Strides walked (the walk's pictures follow it), and how long its stride is now (longer when it
## bounds).
var _strides: float = 0.0
var _reach: float = STRIDE
## How much further it shows its push-off, and how long its braking or turning picture.
var _start_left: float = 0.0
var _stop_left: float = 0.0
var _turn_left: float = 0.0
## True while it walked last frame, and while it climbs a ladder this frame; how far it climbed.
var _was_walking: bool = false
var _climbed: bool = false
var _climb_way: float = 0.0
var _blink: float = 1.0
var _rig: Node2D
var _dot: Sprite2D
## True from stepping onto a lift until stepping off it, and while it called one and waits.
var _on_lift: bool = false
var _called: bool = false
var _drawn_look: Look = Look.NEAR
var _drawn_helmet: int = 0
## Seconds of cheering left; it stops working meanwhile.
var _cheer_left: float = 0.0
## The picture and what it shows.
var _sprite: Sprite2D
var _anim: PixelArt.Anim = PixelArt.Anim.IDLE
## True while it walked this frame, and which way it last went (1: right).
var _walked: bool = false
var _facing: float = 1.0
## Seconds left of the squashed landing and of getting up after a bonk.
var _landed_left: float = 0.0
var _up_left: float = 0.0
## The x of the ladder it is on (or walking to), NAN when it is on none.
var _ladder_x: float = NAN
## Sent away: seconds of waving left, and where it walks off to.
var _wave_left: float = 0.0
var _leave_x: float = 0.0


func _init(new_tint: Color, new_gear: Upgrades) -> void:
	tint = new_tint
	gear = new_gear


func _ready() -> void:
	_time = randf() * 9.0
	_dot = Sprite2D.new()
	_dot.texture = square_texture()
	_dot.modulate = Color(_sheet().colours[_pixel_kind()])
	_dot.position = Vector2(0, -HEAD_HEIGHT * size)
	_dot.z_index = DOT_Z
	_dot.visible = false
	add_child(_dot)
	_rig = Node2D.new()
	add_child(_rig)
	_sprite = picture_of(_sheet())
	_sprite.frame = _sheet().frame(_pixel_kind(), _anim, 0)
	_rig.add_child(_sprite)
	_dress_picture(_rig)


## A sprite showing frames of `sheet`, its feet on its position, an art pixel `PixelArt.ART` wide.
static func picture_of(sheet: PixelArt.Sheet) -> Sprite2D:
	var picture: Sprite2D = Sprite2D.new()
	picture.texture = PixelArt.texture(sheet.path)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.hframes = sheet.columns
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
	_stop_left = maxf(0.0, _stop_left - delta)
	_turn_left = maxf(0.0, _turn_left - delta)
	if _blink < -randf_range(1.5, 5.0):
		_blink = 0.12
	match bonk_state:
		Bonk.NONE:
			_grace_left = maxf(0.0, _grace_left - delta)
			if leaving:
				_leave(delta)
			elif _cheer_left > 0.0:
				_cheer(delta)
			else:
				_act(delta)
		Bonk.FLYING:
			_fly(delta)
		Bonk.DAZED:
			_see_stars(delta)
	_animate()


## It drops what it is doing and jumps for joy for `seconds`, then goes back to work.
func cheer(seconds: float) -> void:
	_cheer_left = maxf(_cheer_left, seconds)


func is_cheering() -> bool:
	return _cheer_left > 0.0


## Sent away (spec 07 §10): it lets go of what it carries (as a bonk makes it), waves for
## `wave_seconds`, goes up to the ground and walks off to `to_x`, where it is gone.
func send_away(to_x: float, wave_seconds: float) -> void:
	if leaving:
		return
	# It lets go of its load even if it lies bonked (a hauler keeps its load through a bonk).
	leaving = true
	_was_bonked()
	goal = 0
	_cheer_left = 0.0
	_wave_left = wave_seconds
	_leave_x = to_x


## True while it waves goodbye.
func is_waving() -> bool:
	return leaving and _wave_left > 0.0


func _leave(delta: float) -> void:
	if _wave_left > 0.0:
		_wave_left -= delta
		hop = 0.0
		return
	if _travel(0, delta) and _step_towards(_leave_x, _travel_speed(), delta):
		queue_free()


## The middle of its head, in the world (the bear's is `size` times as high).
func head() -> Vector2:
	return position + Vector2(0, -HEAD_HEIGHT * size - hop * scale.y)


## The helmet level it wears right now.
func helmet() -> int:
	return _drawn_helmet


## True when its picture is drawn (up close), not only its dot.
func shows_picture() -> bool:
	return _rig.visible


## The animation its picture plays right now.
func anim() -> PixelArt.Anim:
	return _anim


## The frame of its sheet it shows.
func frame() -> int:
	return _sprite.frame


## True when it is drawn as a dot only (zoomed far out).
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
	return bonk_state == Bonk.NONE and _grace_left <= 0.0 and not is_climbing() and not _on_lift


## True from getting onto a ladder in the shaft until stepping off it.
func is_climbing() -> bool:
	return not is_nan(_ladder_x)


## Where it walks on a level: the level's floor line, less its lane.
func floor_of(on: int) -> float:
	var line: float = floor_y - walk_depth if pit == null else pit.level_y(on)
	return line + walk_depth


## Stands it on a level at once (loading a game), its job there too.
func put_on(on: int) -> void:
	level = on
	goal = on
	floor_y = floor_of(on)
	position.y = floor_y


## Goes to level `to`: along its level to the shaft, onto a ladder (waiting while every ladder is
## full), up or down it, and off again; a long way it goes by lift (`_rides`). True once it stands on
## that level.
func _travel(to: int, delta: float) -> bool:
	_see_lift()
	if pit == null or (level == to and not is_climbing() and not _on_lift):
		_stop_waiting()
		return true
	if _rides(to):
		return _ride(to, delta)
	_stop_waiting()
	return _climb_to(to, delta)


func _climb_to(to: int, delta: float) -> bool:
	if not is_climbing():
		if not _step_towards((pit.shaft_left() + pit.shaft_right()) / 2.0, _travel_speed(), delta):
			return false
		_ladder_x = pit.enter(get_instance_id())
		return false
	if not _step_towards(_ladder_x, _travel_speed(), delta):
		return false
	# Climbing, hand over hand (spec 06 §10).
	var goal_y: float = floor_of(to)
	hop = 0.0
	_climbed = true
	var before: float = position.y
	position.y = move_toward(position.y, goal_y, pit.climb_speed() * delta)
	_climb_way += absf(position.y - before)
	floor_y = position.y
	if absf(position.y - goal_y) > 0.5:
		return false
	pit.leave(get_instance_id())
	_ladder_x = NAN
	level = to
	floor_y = goal_y
	return true


## True when it takes the lift to level `to`: a long way, without a load, and a lift stops at both ends
## (`PitRules.ride_rows`). On a lift or a ladder it stays there until it steps off.
func _rides(to: int) -> bool:
	if lifts == null or is_climbing():
		return false
	if _on_lift:
		return true
	var way: int = absi(pit.level_row(to) - pit.level_row(level))
	var long: bool = way >= pit.rules.ride_rows and not _carrying()
	return long and lifts.reaches(level) and lifts.reaches(to)


## Goes to level `to` by lift (spec 06 §5): it walks to the lift stop on its level, waits there for a
## lift, rides it with the platform and steps off where it stops. True once it stands on that level.
func _ride(to: int, delta: float) -> bool:
	var me: int = get_instance_id()
	var off: int = lifts.got_off(me)
	if off >= 0:
		_on_lift = false
		_called = false
		level = off
		floor_y = floor_of(level)
		position.y = floor_y
		return level == to
	var lift: Lift = lifts.lift_of(me)
	if lift != null:
		_on_lift = true
		hop = 0.0
		var spot: float = lifts.middle(lift.spot) + _ride_at()
		position.x = move_toward(position.x, spot, _travel_speed() * delta)
		floor_y = lifts.floor_y(lift) + walk_depth
		position.y = floor_y
		return false
	if _step_towards(lifts.drop_x(), _travel_speed(), delta):
		lifts.call_lift(me, level, to, _is_small_rider())
		_called = true
	return false


## A lift it called may have taken it along meanwhile (while it lay bonked, or was sent elsewhere).
func _see_lift() -> void:
	if _called and lifts != null and lifts.took(get_instance_id()):
		_on_lift = true


## It waits for no lift any more.
func _stop_waiting() -> void:
	if _called and lifts != null:
		lifts.cancel(get_instance_id())
	_called = false


## Many raccoons fit on a platform in the place of one bear, side by side.
func _is_small_rider() -> bool:
	return true


## Where on the platform it stands, seen from the middle.
func _ride_at() -> float:
	return (get_instance_id() % 7 - 3) * 16.0


## How fast it walks to the shaft.
func _travel_speed() -> float:
	return 200.0 * gear.walk_factor()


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
	hop = 0.0
	_was_bonked()


## What the job does this frame.
func _act(_delta: float) -> void:
	pass


## Which kind of its `_sheet` the job is drawn as (for raccoons a `PixelArt.Kind`). Every job
## overrides it.
func _pixel_kind() -> int:
	return PixelArt.Kind.HAULER


## The sheet its pictures come from.
func _sheet() -> PixelArt.Sheet:
	return PixelArt.raccoon_sheet


## How high it hops with each step, in world units (a raccoon's bob is in its pictures).
func _walk_hop() -> float:
	return 0.0


## How long its stride is: as far as a foot on the ground moves back in its walk's pictures.
func _stride() -> float:
	return STRIDE


## False for a worker too heavy to bound: it only steps faster.
func _can_leap() -> bool:
	return true


## True when it shows the start, stop and turn pictures: a raccoon with nothing in its paws that
## would not fit them (a hauler overrides it).
func _eases() -> bool:
	return _sheet().has(PixelArt.Anim.TURN) and not _carrying()


## True while it rides a lift.
func is_riding() -> bool:
	return _on_lift


## True while it climbs a ladder (not only walks to it).
func climbs_now() -> bool:
	return is_climbing() and _climbed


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


## The walk's frame, from how far it has walked. Each half of the walk is one foot's step: its
## pictures play while that foot is on the ground; bounding, the last one stays while it leaps.
func walk_step() -> int:
	var half_frames: int = _sheet().count(PixelArt.Anim.WALK) / 2
	var halves: float = _strides * 2.0
	var half: int = floori(halves)
	var into: float = (halves - half) / _ground_share()
	return half * half_frames + mini(floori(into * half_frames), half_frames - 1)


## How much of each step a foot is on the ground: all of it walking, less bounding.
func _ground_share() -> float:
	return _stride() / _reach


## How many strides it has walked.
func strides() -> float:
	return _strides


## Which of `count` pictures that take turns `fps` times a second shows now.
func _beat(count: int, fps: float = ANIM_FPS) -> int:
	return floori(_time * fps) % count


## Lets a job lay its own pictures over its picture (`rig`), once, when it is made.
func _dress_picture(_rig_node: Node2D) -> void:
	pass


## The job starts over after a bonk.
func _got_up() -> void:
	pass


## What the job does the moment it is hit.
func _was_bonked() -> void:
	pass


## Lets the job show its own gear once a purchase changed it.
func _check_gear() -> void:
	pass


## Walks along the ground towards `x`, turning round first if it faces the other way. True once
## it is there.
func _step_towards(x: float, speed: float, delta: float) -> bool:
	if absf(position.x - x) <= 2.0:
		return true
	_walked = true
	var way: float = signf(x - position.x)
	if way != _facing:
		_facing = way
		if _eases():
			_turn_left = TURN_SECONDS
	if _turn_left > 0.0:
		hop = 0.0
		return false
	if not _was_walking and _eases():
		_start_left = START_WAY
	var before: float = position.x
	position.x = move_toward(position.x, x, speed * delta)
	_stride_on(absf(position.x - before), speed)
	return false


## Its feet carry it `moved` further at `speed`: the walk's pictures move on, a foot comes down
## each half stride, and bounding it leaps between footfalls.
func _stride_on(moved: float, speed: float) -> void:
	_start_left = maxf(0.0, _start_left - moved)
	_reach = maxf(_stride(), speed / MAX_STRIDES) if _can_leap() else _stride()
	var before: int = floori(_strides * 2.0)
	_strides += moved / _reach
	var halves: float = _strides * 2.0
	if floori(halves) != before:
		_footfall()
	hop = absf(sin(_strides * TAU)) * _walk_hop()
	var share: float = _ground_share()
	var into: float = halves - floori(halves)
	if into > share:
		var rise: float = minf(LEAP, (1.0 - share) * _reach * 0.5 * LEAP_RISE)
		hop += sin((into - share) / (1.0 - share) * PI) * rise


func _cheer(delta: float) -> void:
	_cheer_left -= delta
	hop = absf(sin(_time * CHEER_SPEED)) * CHEER_JUMP
	if _cheer_left <= 0.0:
		_cheer_left = 0.0
		hop = 0.0


func _fly(delta: float) -> void:
	_thrown.y += FALL * delta
	position += _thrown * delta
	position.x = maxf(
		position.x, LEFT_EDGE if pit == null else maxf(LEFT_EDGE, pit.left_edge(level))
	)
	tumble += _spin * delta
	if position.y < floor_y or _thrown.y <= 0.0:
		return
	position.y = floor_y
	_landed_left = LANDED_SECONDS
	if _thrown.y > BOUNCE_MIN:
		_thrown = Vector2(_thrown.x * 0.5, -_thrown.y * 0.45)
		_spin *= 0.6
		return
	bonk_state = Bonk.DAZED
	tumble = wrapf(tumble, -PI, PI)


func _see_stars(delta: float) -> void:
	tumble = lerp_angle(tumble, -0.3, minf(1.0, delta * 12.0))
	_daze_left -= delta
	if _daze_left > 0.0:
		return
	bonk_state = Bonk.NONE
	_grace_left = _grace_seconds
	tumble = 0.0
	_up_left = GETTING_UP_SECONDS
	_got_up()


## Turns the picture (by quarter turns only, so its pixels stay square; its squash and stretch are
## in the pictures), lifts it by `hop`, and shows the picture or the dot.
func _animate() -> void:
	var turn: float = snappedf(tumble, PI / 2.0)
	# A tumbling body turns around its middle, not around its feet.
	var middle: Vector2 = Vector2(0, -HEAD_HEIGHT * 0.75 * size / scale.y)
	# Only what changed: every property set reaches the renderer, and most frames nothing does.
	if _rig.rotation != turn:
		_rig.rotation = turn
	var rig_at: Vector2 = middle - middle.rotated(turn) + Vector2(0, -hop)
	if _rig.position != rig_at:
		_rig.position = rig_at
	# It stopped: a moment braking.
	if _walked:
		_stop_left = 0.0
	elif _was_walking and _eases():
		_stop_left = STOP_SECONDS
	_was_walking = _walked
	if look != _drawn_look:
		_drawn_look = look
		_rig.visible = look == Look.NEAR
		_dot.visible = look == Look.FAR
	if look == Look.FAR:
		var dot_scale: Vector2 = Vector2.ONE * dot_size * _sheet().dot_scale
		if _dot.scale != dot_scale:
			_dot.scale = dot_scale
		_walked = false
		_climbed = false
		_check_gear()
		return
	_show_frame()
	# Bought helmets do not show on a raccoon yet; the smasher always wears its own.
	if wears_helmet:
		_drawn_helmet = gear.helmet_level()
	_check_gear()


## Picks the picture from what it does: a bonk (flying, landing, stars, getting up), a cheer, what
## its job shows (`_job_frame`), riding a lift, climbing, turning round, pushing off, a walk
## (carrying or not), braking, or standing and blinking. What its sheet has no pictures for shows
## it standing.
func _show_frame() -> void:
	var sheet: PixelArt.Sheet = _sheet()
	var pick: Vector2i = _bonk_frame()
	if pick.x < 0 and _cheer_left > 0.0:
		pick = Vector2i(PixelArt.Anim.CHEER, int(hop > CHEER_JUMP * 0.4))
	if pick.x < 0 and is_waving():
		pick = Vector2i(PixelArt.Anim.WAVE, _beat(2))
	if pick.x < 0 and not leaving:
		pick = _job_frame()
	if pick.x < 0 and is_riding():
		pick = Vector2i(PixelArt.Anim.RIDE, int(fmod(_time, RIDE_BUMP) < RIDE_BUMP_SECONDS))
	if pick.x < 0 and _climbed:
		pick = Vector2i(PixelArt.Anim.CLIMB, floori(_climb_way / CLIMB_CYCLE * 4.0))
	if pick.x < 0 and _turn_left > 0.0 and _eases():
		pick = Vector2i(PixelArt.Anim.TURN, 0)
	if pick.x < 0 and _walked and _start_left > 0.0:
		pick = Vector2i(PixelArt.Anim.START, 0)
	if pick.x < 0 and _walked:
		var carry: bool = _carrying() and sheet.has(PixelArt.Anim.CARRY)
		pick = Vector2i(PixelArt.Anim.CARRY if carry else PixelArt.Anim.WALK, walk_step())
	if pick.x < 0 and _stop_left > 0.0:
		pick = Vector2i(PixelArt.Anim.STOP, 0)
	if pick.x < 0 or not sheet.has(pick.x as PixelArt.Anim):
		pick = Vector2i(PixelArt.Anim.IDLE, int(_blink > 0.0))
	_walked = false
	_climbed = false
	_anim = pick.x as PixelArt.Anim
	var frame: int = sheet.frame(_pixel_kind(), _anim, pick.y)
	if _sprite.frame != frame:
		_sprite.frame = frame
	# A flipped picture is mirrored inside its cell: the feet move with it.
	var flipped: bool = _facing < 0.0 and sheet.flips
	if _sprite.flip_h != flipped:
		_sprite.flip_h = flipped
	var foot: int = sheet.foot.x
	var offset_x: float = -(sheet.cell.x - 1 - foot if flipped else foot)
	if _sprite.offset.x != offset_x:
		_sprite.offset.x = offset_x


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


## True while it walks on the road home on the ground (`road`).
func on_road() -> bool:
	return level == 0 and not is_climbing() and position.x >= road.x and position.x <= road.y
