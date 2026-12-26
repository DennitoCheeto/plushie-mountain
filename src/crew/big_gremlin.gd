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

## Spec 08c §8: its own spot among the bears of its level (`Foreman.space_bears`), or -1 before it has
## one. Not saved: unlike `spread`, it follows who else is there.
var apart: float = -1.0


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(new_mountain, new_rules, new_gear, PURPLE)
	size = rules.big_scale


## Too heavy for a ladder: it goes to level `to` by lift (spec 06 §5). With no lift between the two levels
## it stays where it is. True once it stands on that level.
func _travel(to: int, delta: float) -> bool:
	_see_lift()
	if pit == null or lifts == null or (level == to and not _on_lift):
		_stop_waiting()
		return true
	if not _on_lift and not (lifts.reaches(level) and lifts.reaches(to)):
		_stop_waiting()
		goal = level
		return true
	return _ride(to, delta)


## It fills a platform alone, in its middle.
func _is_small_rider() -> bool:
	return false


func _ride_at() -> float:
	return 0.0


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


func _aside() -> float:
	return spread if apart < 0.0 else apart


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
