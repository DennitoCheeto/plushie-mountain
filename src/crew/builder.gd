class_name Builder
extends Gremlin
## A builder raccoon (pink). It comes with the base and is never hired. When something is being
## built it runs over with a plank and hammers away at it; otherwise it has a little life at the
## base: it sits by the fire, waves, carries planks from the woodpile or strolls around. Once
## statues stand in the shrine garden, it often goes there to bow, dance and lay down a flower.
## Upper levels of the stacked buildings (spec 06 §10) it reaches by their ladder or the small lift:
## it puts them up there and sometimes goes up to sit on one.

## The hammer came down on the building, at this point in the world.
signal hammered(at: Vector2)
## It laid a flower at the statue near this world x.
signal offered(at_x: float)

## What it does when there is nothing to build.
enum Life { STROLL, SIT, WAVE, CARRY, WORSHIP, UPSTAIRS }

const PINK: Color = Color("#ff7fd0")
## Builders run this many times as fast as a gremlin walks.
const RUN: float = 1.4
## Hammer blows per second, before quicker builders.
const BLOWS: float = 2.6
## In a hammer blow (0..1): it strikes at `STRIKE` (sparks fly until `STRIKE_END`), then rests.
const STRIKE: float = 0.6
const STRIKE_END: float = 0.8
## How long one thing of its little life lasts, at least and at most.
const LIFE_SECONDS: Vector2 = Vector2(3.0, 8.0)
## At a statue it bows for this long, then dances as long; how fast it goes down and up.
const BOW_SECONDS: float = 1.2
const BOW_SPEED: float = 2.6

## Where it should hammer (world x); NAN: nothing to build, it lives its little life. And how high
## over the ground that is (an upper level of a stack at the base).
var site_x: float = NAN
var site_height: float = 0.0
## The base, whose stacks it climbs, and its floor on the ground (world y).
var base: Camp
var ground_y: float = 0.0
## How high over the ground it stands now (world units).
var height: float = 0.0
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
var _blow: float = 0.0
var _offered: bool = false
## How high the level it goes to in its little life is.
var _goal_height: float = 0.0
## The way up the stack it is on or climbs (null on the ground), whether it is on that way now
## (climbing or riding), riding the lift, and the height it gets off at.
var _climb: BaseClimbs.Climb = null
var _on_way: bool = false
var _riding: bool = false
var _way_goal: float = 0.0


func _init(new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(PINK, new_gear)
	rules = new_rules


## Spreads the builders evenly over the sites ([x where each starts, how wide it is, how high it
## stands]), each at its own spot on its site; with no site they all live their little lives.
static func share_out(builders: Array[Builder], sites: Array[Vector3]) -> void:
	for i: int in builders.size():
		if sites.is_empty():
			builders[i].site_x = NAN
			builders[i].site_height = 0.0
			continue
		var site: Vector3 = sites[i % sites.size()]
		var per_site: int = ceili(float(builders.size()) / sites.size())
		var share: float = (floorf(float(i) / sites.size()) + 0.5) / per_site
		builders[i].site_x = site.x + site.y * share
		builders[i].site_height = site.z


## What it does right now when nothing is being built.
func life() -> Life:
	return _life


func is_building() -> bool:
	return not is_nan(site_x)


## Hammering at its spot right now.
func is_hammering() -> bool:
	return is_building() and absf(position.x - site_x) <= 2.0 and _stands_at(site_height)


## Riding the small lift at the base right now.
func is_riding() -> bool:
	return _riding


## On a ladder at the base right now, or riding the lift.
func is_on_way() -> bool:
	return _on_way


## Standing (not climbing or riding) on the level `at` high.
func _stands_at(at: float) -> bool:
	return not _on_way and absf(height - at) < 0.5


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
		Life.WORSHIP when _offered and _bowing():
			pick = Vector2i(PixelArt.Anim.BOW, int(absf(sin(_life_left * BOW_SPEED)) > 0.5))
		Life.WORSHIP when _offered:
			pick = Vector2i(PixelArt.Anim.DANCE, _beat(2))
		Life.UPSTAIRS when height > 0.0 and _stands_at(_goal_height) and not _walked:
			pick = Vector2i(PixelArt.Anim.SIT, int(_blink > 0.0))
	return pick


## How fast it runs: quicker builders run faster, up to the crew's top speed (spec 07 §7).
func speed() -> float:
	return rules.walk_speed * minf(RUN / gear.tree.factor(&"build"), gear.rules.walk_top)


func _act(delta: float) -> void:
	if base != null and not _on_way:
		floor_y = ground_y - height
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if is_building():
		_build(delta)
	else:
		_live(delta)


## Runs over with a plank, then hammers.
func _build(delta: float) -> void:
	if not _go(site_x, site_height, speed(), delta):
		_holding = 1
		return
	_holding = 0
	hop = 0.0
	var before: float = _blow
	_blow = fmod(_blow + delta * BLOWS / gear.tree.factor(&"build"), 1.0)
	if before < STRIKE and _blow >= STRIKE:
		hammered.emit(position + Vector2(50, -40))
	# Something new is built next time: the life starts over.
	_life_left = 0.0


func _live(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		_start_life()
	match _life:
		Life.STROLL:
			_go(_goal_x, 0.0, speed() * 0.4, delta)
		Life.SIT:
			if _go(_goal_x, 0.0, speed() * 0.5, delta):
				hop = 0.0
		Life.WAVE:
			if _go(position.x, 0.0, speed() * 0.5, delta):
				hop = 0.0
		Life.CARRY:
			if _holding == 0 and _go(woodpile_x, 0.0, speed() * 0.5, delta):
				_holding = 1
			elif _holding == 1 and _go(_goal_x, 0.0, speed() * 0.5, delta):
				_holding = 0
				_life_left = minf(_life_left, 0.5)
		Life.WORSHIP:
			_worship(delta)
		Life.UPSTAIRS:
			if _go(_goal_x, _goal_height, speed() * 0.5, delta):
				hop = 0.0
			else:
				# The way up does not count against the time it spends up there.
				_life_left += delta


## Walks to the statue, lays down a flower, then bows and dances in turns.
func _worship(delta: float) -> void:
	if not _go(_goal_x, 0.0, speed() * 0.6, delta):
		# The walk there does not count against the time spent at the statue.
		_life_left += delta
		return
	hop = 0.0
	if not _offered:
		_offered = true
		offered.emit(_goal_x)
	if not _bowing():
		hop = absf(sin(_life_left * 9.0)) * 18.0


## At a statue it bows (down and up again at `BOW_SPEED`) and dances, `BOW_SECONDS` each in turn.
func _bowing() -> bool:
	return fmod(_life_left, 2.0 * BOW_SECONDS) < BOW_SECONDS


func _start_life() -> void:
	var lives: Array[Life] = [Life.STROLL, Life.SIT, Life.WAVE, Life.CARRY]
	if not shrine.is_empty():
		lives.append_array([Life.WORSHIP, Life.WORSHIP])
	var upstairs: Array[BaseClimbs.Climb] = _lived_in()
	if not upstairs.is_empty():
		lives.append_array([Life.UPSTAIRS, Life.UPSTAIRS])
	var next: Life = lives.pick_random()
	_begin(next)
	match _life:
		Life.UPSTAIRS:
			var climb: BaseClimbs.Climb = upstairs.pick_random()
			var heights: PackedFloat32Array = climb.standing_floors()
			_goal_height = heights[randi() % heights.size()]
			var middle: float = (climb.left + climb.right) / 2.0
			var half: float = (climb.right - climb.left) * 0.3
			_goal_x = base.position.x + middle + randf_range(-half, half)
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
	_holding = 0
	_offered = false
	_life = next
	_life_left = randf_range(LIFE_SECONDS.x, LIFE_SECONDS.y)


func _got_up() -> void:
	_life_left = 0.0


## The stacks of the base with an upper level that stands: it may go up and sit there.
func _lived_in() -> Array[BaseClimbs.Climb]:
	var stacks: Array[BaseClimbs.Climb] = []
	if base == null:
		return stacks
	for climb: BaseClimbs.Climb in base.climbs.all:
		if not climb.standing_floors().is_empty():
			stacks.append(climb)
	return stacks


## Goes to `x` on the level `at` high (0: the ground): down the ladder or by the lift of the stack
## it is on first, if it is on another one, then up the one there. True once it stands there.
func _go(x: float, at: float, walk_speed: float, delta: float) -> bool:
	if base == null:
		return _step_towards(x, walk_speed, delta)
	if _on_way:
		_move_on_way(delta)
		return false
	var there: BaseClimbs.Climb = base.climb_at(x) if at > 0.0 else null
	if there == null:
		at = 0.0
	if _stands_at(at) and (at <= 0.0 or _same(_climb, there)):
		return _step_towards(x, walk_speed, delta)
	var way: BaseClimbs.Climb = _climb if height > 0.0 else there
	if way == null:
		# The stack it stood on is gone: it stands on the ground.
		height = 0.0
		return false
	if not _step_towards(base.position.x + way.board, walk_speed, delta):
		return false
	_climb = way
	_on_way = true
	_way_goal = at if _same(way, there) else 0.0
	return false


## Up or down the ladder, hand over hand, or riding the lift; off again at `_way_goal`.
func _move_on_way(delta: float) -> void:
	hop = 0.0
	if _climb.lift:
		if not _riding:
			# It waits for the lift to stop at its level, then steps on.
			if not base.climbs.lift_stops_at(height):
				return
			_riding = true
		height = base.climbs.lift_height
		# It steps off while the lift stops at its level.
		if base.climbs.lift_stops_at(_way_goal):
			_off_way()
	else:
		var before: float = height
		height = move_toward(height, _way_goal, BaseClimbs.CLIMB_SPEED * delta)
		_climbed = true
		_climb_way += absf(height - before)
		if height == _way_goal:
			_off_way()
	floor_y = ground_y - height
	position.y = floor_y


func _off_way() -> void:
	height = _way_goal
	_on_way = false
	_riding = false
	if height <= 0.0:
		height = 0.0
		_climb = null


static func _same(a: BaseClimbs.Climb, b: BaseClimbs.Climb) -> bool:
	return a != null and b != null and is_equal_approx(a.x, b.x)
