class_name Builder
extends Gremlin
## A pink builder gremlin. It comes with the base and is never hired. When something is being
## built it runs over with a plank and hammers away at it; otherwise it has a little life at the
## base: it sits by the fire, waves, carries planks from the woodpile or strolls around. Once
## statues stand in the shrine garden, it often goes there to bow, dance and lay down a flower.

## The hammer came down on the building, at this point in the world.
signal hammered(at: Vector2)
## It laid a flower at the statue near this world x.
signal offered(at_x: float)

## What it does when there is nothing to build.
enum Life { STROLL, SIT, WAVE, CARRY, WORSHIP }

const PINK: Color = Color("#ff7fd0")
const WOOD: Color = Color("#7a5236")
const PLANK: Color = Color("#c9a273")
const STEEL: Color = Color("#c8c4e8")
## Builders run this many times as fast as a gremlin walks.
const RUN: float = 1.4
## Hammer blows per second, before quicker builders.
const BLOWS: float = 2.6
## In a hammer blow (0..1): it strikes at `STRIKE` (sparks fly until `STRIKE_END`), then rests.
const STRIKE: float = 0.6
const STRIKE_END: float = 0.8
## How long one thing of its little life lasts, at least and at most.
const LIFE_SECONDS: Vector2 = Vector2(3.0, 8.0)

## Where it should hammer (world x); NAN: nothing to build, it lives its little life.
var site_x: float = NAN
## Where the base is: the doorstep, the fire, the woodpile, and how far it strolls each way.
var home_x: float = 0.0
var fire_x: float = 0.0
var woodpile_x: float = 0.0
var stroll: Vector2 = Vector2(-600.0, 600.0)
## The world x of every statue in the shrine garden.
var shrine: Array[float] = []
var rules: CrewRules

var _life: Life = Life.STROLL
var _life_left: float = 0.0
var _goal_x: float = 0.0
## 0: a hammer in the hand, 1: a plank.
var _holding: int = 0
var _drawn_holding: int = 0
var _blow: float = 0.0
var _offered: bool = false


func _init(new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(PINK, new_gear)
	rules = new_rules


## What it does right now when nothing is being built.
func life() -> Life:
	return _life


func is_building() -> bool:
	return not is_nan(site_x)


## Hammering at its spot right now.
func is_hammering() -> bool:
	return is_building() and absf(position.x - site_x) <= 2.0


## A plank in the hand (instead of the hammer).
func holds_plank() -> bool:
	return _holding == 1


## Goes to the statue at this world x to worship it now, unless it has building to do.
func worship(x: float) -> void:
	_begin(Life.WORSHIP)
	_goal_x = x + randf_range(-50.0, 50.0)


## Bowing and dancing at a statue right now (it has laid down its flower there).
func is_worshipping() -> bool:
	return not is_building() and _life == Life.WORSHIP and _offered


func _pixel_kind() -> int:
	return PixelArt.Kind.BUILDER


## A plank is carried in both paws.
func _carrying() -> bool:
	return holds_plank()


## Hammering (sparks), sitting by the fire, waving, bowing and dancing at a statue.
func _job_frame() -> Vector2i:
	if is_hammering():
		var work: int = PixelArt.WORK_WIND_UP
		if _blow >= STRIKE_END:
			work = PixelArt.WORK_REST
		elif _blow >= STRIKE:
			work = PixelArt.WORK_HIT + _beat(2)
		return Vector2i(PixelArt.Anim.WORK, work)
	if is_building() or _walked:
		return Vector2i(-1, 0)
	return _life_frame()


## Sitting, waving, or bowing and dancing at a statue (once its flower lies there).
func _life_frame() -> Vector2i:
	var pick: Vector2i = Vector2i(-1, 0)
	match _life:
		Life.SIT:
			pick = Vector2i(PixelArt.Anim.SIT, int(_blink > 0.0))
		Life.WAVE:
			pick = Vector2i(PixelArt.Anim.WAVE, _beat(2))
		Life.WORSHIP when _offered and squash_held:
			pick = Vector2i(PixelArt.Anim.BOW, int(squash < -0.15))
		Life.WORSHIP when _offered:
			pick = Vector2i(PixelArt.Anim.DANCE, _beat(2))
	return pick


func speed() -> float:
	return rules.walk_speed * RUN / gear.tree.factor(&"build")


func _act(delta: float) -> void:
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if is_building():
		_build(delta)
	else:
		_live(delta)
	if _holding != _drawn_holding:
		_drawn_holding = _holding
		_redraw_tool()


## Runs over with a plank, then hammers.
func _build(delta: float) -> void:
	squash_held = false
	if not _step_towards(site_x, speed(), delta):
		_holding = 1
		mood = Mood.HAPPY
		tool_target = TOOL_AT_EASE
		return
	_holding = 0
	hop = 0.0
	mood = Mood.SHOUT
	var before: float = _blow
	_blow = fmod(_blow + delta * BLOWS / gear.tree.factor(&"build"), 1.0)
	tool_target = -2.3 if _blow < STRIKE else 0.5
	if before < STRIKE and _blow >= STRIKE:
		kick(-2.5)
		hammered.emit(position + Vector2(50, -40))
	# Something new is built next time: the life starts over.
	_life_left = 0.0


func _live(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		_start_life()
	match _life:
		Life.STROLL:
			mood = Mood.HAPPY
			tool_target = TOOL_AT_EASE
			squash_held = false
			_step_towards(_goal_x, speed() * 0.4, delta)
		Life.SIT:
			if _step_towards(_goal_x, speed() * 0.5, delta):
				hop = 0.0
				squash_held = true
				squash = move_toward(squash, -0.2, delta)
				mood = Mood.HAPPY
				tool_target = TOOL_AT_EASE
		Life.WAVE:
			hop = 0.0
			squash_held = false
			mood = Mood.SHOUT
			tool_target = -2.2 + 0.7 * sin(_life_left * 12.0)
		Life.CARRY:
			squash_held = false
			tool_target = TOOL_AT_EASE
			if _holding == 0 and _step_towards(woodpile_x, speed() * 0.5, delta):
				_holding = 1
				kick(-3.0)
			elif _holding == 1 and _step_towards(_goal_x, speed() * 0.5, delta):
				_holding = 0
				kick(-3.0)
				_life_left = minf(_life_left, 0.5)
		Life.WORSHIP:
			_worship(delta)


## Walks to the statue, lays down a flower, then bows and dances in turns.
func _worship(delta: float) -> void:
	tool_target = TOOL_AT_EASE
	if not _step_towards(_goal_x, speed() * 0.6, delta):
		squash_held = false
		mood = Mood.HAPPY
		# The walk there does not count against the time spent at the statue.
		_life_left += delta
		return
	hop = 0.0
	if not _offered:
		_offered = true
		kick(-3.0)
		offered.emit(_goal_x)
	if fmod(_life_left, 2.4) < 1.2:
		# A deep bow.
		squash_held = true
		squash = -0.3 * absf(sin(_life_left * 2.6))
		mood = Mood.HAPPY
		tool_target = 1.0
	else:
		squash_held = false
		hop = absf(sin(_life_left * 9.0)) * 18.0
		mood = Mood.SHOUT
		tool_target = -2.2


func _start_life() -> void:
	var lives: Array[Life] = [Life.STROLL, Life.SIT, Life.WAVE, Life.CARRY]
	if not shrine.is_empty():
		lives.append_array([Life.WORSHIP, Life.WORSHIP])
	var next: Life = lives.pick_random()
	_begin(next)
	match _life:
		Life.WORSHIP:
			var statue: float = shrine.pick_random()
			_goal_x = statue + randf_range(-50.0, 50.0)
		Life.SIT:
			_goal_x = fire_x + randf_range(-90.0, 90.0)
		Life.CARRY:
			_goal_x = home_x + randf_range(stroll.x, stroll.y)
			_life_left += 6.0
		_:
			_goal_x = home_x + randf_range(stroll.x, stroll.y)


func _begin(next: Life) -> void:
	squash_held = false
	_holding = 0
	_offered = false
	_life = next
	_life_left = randf_range(LIFE_SECONDS.x, LIFE_SECONDS.y)


func _got_up() -> void:
	_life_left = 0.0


func _tool_look() -> int:
	return _drawn_holding


## A hammer, or a plank carried across.
func _draw_tool_shape(pen: Pen) -> void:
	if _drawn_holding == 1:
		pen.round_box(Rect2(-40, -10, 92, 16), 3, INK)
		pen.round_box(Rect2(-37, -7, 86, 10), 2, PLANK)
		return
	pen.round_box(Rect2(-6, -4, 40, 8), 4, WOOD)
	pen.round_box(Rect2(28, -15, 16, 30), 4, INK)
	pen.round_box(Rect2(31, -12, 10, 24), 3, STEEL)
