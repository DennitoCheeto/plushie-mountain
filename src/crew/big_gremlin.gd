class_name BigGremlin
extends Smasher
## The bear in purple overalls, about three times as tall as a raccoon: slow, but one two-handed
## overhead smash tears a whole chunk out of the front of the mountain, from several rows at once,
## so that what lay on it comes sliding down. It walks heavily: each step shakes the ground.

## A foot came down while walking, here.
signal stepped(at: Vector2)

const PURPLE: Color = Color("#b27cff")
## Its heavy stride: one step of each foot.
const BEAR_STRIDE: float = 72.0

## True from stepping onto a lift until stepping off it.
var _riding: bool = false


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(new_mountain, new_rules, new_gear, PURPLE)
	size = rules.big_scale


## True while it rides a lift.
func is_riding() -> bool:
	return _riding


## Too heavy for a ladder: it goes to level `to` by lift (spec 06 §5). It walks to the lift stop on
## its level, waits there for a lift, rides it with the platform and steps off at `to`. With no lift
## between the two levels it stays where it is. True once it stands on that level.
func _travel(to: int, delta: float) -> bool:
	if pit == null or lifts == null or (level == to and not _riding):
		return true
	var me: int = get_instance_id()
	var off: int = lifts.got_off(me)
	if off >= 0:
		_riding = false
		level = off
		floor_y = floor_of(level)
		position.y = floor_y
		return level == to
	var lift: Lift = lifts.lift_of(me)
	if lift != null:
		_riding = true
		hop = 0.0
		position.x = move_toward(position.x, lifts.middle(lift.spot), _travel_speed() * delta)
		floor_y = lifts.floor_y(lift) + walk_depth
		position.y = floor_y
		return false
	if not (lifts.reaches(level) and lifts.reaches(to)):
		goal = level
		return true
	if _step_towards(lifts.drop_x(), _travel_speed(), delta):
		lifts.call_lift(me, level, to)
	return false


## A whole chunk: many things, from `big_chunk_rows` rows. Never a mega hit; every hit is big.
func _plan_hit() -> Vector2i:
	_mega = false
	return Vector2i(gear.big_things(rules.big_things_per_hit), rules.big_chunk_rows)


func _pace() -> float:
	return gear.tool_time_factor() * rules.big_swing_factor


func _walk_factor() -> float:
	return rules.big_walk_factor


## Its long arm reaches from further away.
func _hit_from() -> Vector2:
	return Vector2(HIT_FROM.x * rules.big_scale, HIT_FROM.y)


func _stand_back() -> float:
	return rules.stand_off * (rules.big_scale - 1.0) * 0.5


## The bear: one kind of its own sheet.
func _pixel_kind() -> int:
	return 0


func _sheet() -> PixelArt.Sheet:
	return PixelArt.bear_sheet


## Heavy steps: the bob is in its pictures, it does not hop.
func _walk_hop() -> float:
	return 0.0


func _stride() -> float:
	return BEAR_STRIDE


## Too heavy to bound.
func _can_leap() -> bool:
	return false


func _footfall() -> void:
	stepped.emit(position)


## Its smash cracks a heavy thing `big_cracks` times, whatever tool the smashers hold.
func crack_power() -> int:
	return rules.big_cracks
