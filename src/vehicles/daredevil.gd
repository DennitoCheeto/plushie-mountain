class_name Daredevil
extends Gremlin
## The red gremlin that comes with a catapult: it sits in the cup, is flung high up the mountain,
## blasts a crater where it lands, tumbles back down to the foot, shakes off the stars and walks back
## into the cup. Things never bonk it, and it is not hired.

## It landed on the mountain at `at`.
signal landed(at: Vector2)

enum State { RIDE, UP, DOWN, DAZED, BACK }

const RED: Color = Color("#ff5a5a")
## How high the flight up arcs above the straight line, at least and per pixel of the way.
const ARC: float = 380.0
const ARC_PER_PIXEL: float = 0.35
## The tumble down arcs this high.
const TUMBLE_ARC: float = 160.0
## It lands this far in front of its catapult after the tumble, give or take `LAND_SPREAD`.
const LAND_AHEAD: float = 140.0
const LAND_SPREAD: float = 60.0

var rules: CrewRules
var state: State = State.RIDE
## Where the cup is, in the world, while it rides; set by its catapult every frame.
var cup: Vector2
## Where its catapult stands: it walks back to there.
var home_x: float

var _from: Vector2
var _to: Vector2
var _clock: float = 0.0
var _length: float = 1.0


func _init(new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(RED, new_gear)
	rules = new_rules


## Things never bonk it.
func can_be_bonked() -> bool:
	return false


## It cheers only on the ground; in the air it is busy.
func cheer(seconds: float) -> void:
	if state == State.RIDE or state == State.BACK:
		super(seconds)


func _pixel_kind() -> int:
	return PixelArt.Kind.DAREDEVIL


## Sitting in the cup, flying with its arms out, tumbling down, seeing stars; running back is a walk.
func _job_frame() -> Vector2i:
	match state:
		State.RIDE:
			return Vector2i(PixelArt.Anim.SIT, int(_blink > 0.0))
		State.UP:
			return Vector2i(PixelArt.Anim.FLY, _beat(2))
		State.DOWN:
			return Vector2i(PixelArt.Anim.BONK, PixelArt.BONK_FLYING)
		State.DAZED:
			if _clock < LANDED_SECONDS:
				return Vector2i(PixelArt.Anim.BONK, PixelArt.BONK_LANDED)
			return Vector2i(PixelArt.Anim.BONK, PixelArt.BONK_STARS + _beat(2))
	return Vector2i(-1, 0)


## True while it sits in the cup, ready to be flung.
func is_ready() -> bool:
	return state == State.RIDE


## Off it goes, from the cup to `target` on the mountain.
func fling(target: Vector2) -> void:
	_start(State.UP, cup, target, rules.fling_seconds)
	mood = Mood.SHOUT
	tool_target = -2.4
	flash = 0.8
	kick(10.0)


func _act(delta: float) -> void:
	_clock += delta
	match state:
		State.RIDE:
			position = cup
			hop = 0.0
			tumble = 0.0
			mood = Mood.HAPPY
			# In the cup it looks at the mountain.
			_facing = 1.0
		State.UP, State.DOWN:
			_flight()
		State.DAZED:
			mood = Mood.DIZZY
			if _clock >= rules.catapult_daze_seconds:
				state = State.BACK
				mood = Mood.HAPPY
				kick(6.0)
		State.BACK:
			position.y = move_toward(position.y, floor_y, 600.0 * delta)
			if _step_towards(home_x, rules.walk_speed, delta):
				state = State.RIDE
				kick(8.0)


func _flight() -> void:
	var share: float = minf(1.0, _clock / _length)
	var high: float = TUMBLE_ARC
	if state == State.UP:
		high = ARC + _from.distance_to(_to) * ARC_PER_PIXEL
	position = _from.lerp(_to, share) + Vector2(0, -high * 4.0 * share * (1.0 - share))
	tumble = share * TAU * (2.0 if state == State.UP else -1.5)
	if share < 1.0:
		return
	tumble = 0.0
	if state == State.UP:
		landed.emit(_to)
		var ground: Vector2 = Vector2(
			home_x + LAND_AHEAD + randf_range(-LAND_SPREAD, LAND_SPREAD), floor_y
		)
		_start(State.DOWN, _to, ground, rules.tumble_seconds)
		mood = Mood.DIZZY
		kick(-12.0)
	else:
		state = State.DAZED
		_clock = 0.0
		kick(-8.0)


func _start(next: State, from: Vector2, to: Vector2, seconds: float) -> void:
	state = next
	_from = from
	_to = to
	_clock = 0.0
	_length = maxf(seconds, 0.05)


## A sparkler in its hand: a daredevil.
func _draw_tool_shape(pen: Pen) -> void:
	pen.line(Vector2(-4, 4), Vector2(14, -14), INK, 5.0)
	pen.circle(Vector2(16, -16), 7.0, INK)
	pen.circle(Vector2(16, -16), 4.5, Color("#fff3b8"))
