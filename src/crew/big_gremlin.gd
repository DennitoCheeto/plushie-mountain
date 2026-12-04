class_name BigGremlin
extends Smasher
## A purple gremlin three times the size of a smasher: slow, but one hit of its huge tool tears a
## whole chunk out of the front of the mountain, from several rows at once, so that what lay on it
## comes sliding down. It swings the same tool as the smashers, only much bigger.

const PURPLE: Color = Color("#b27cff")


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(new_mountain, new_rules, new_gear, PURPLE)
	scale = Vector2.ONE * rules.big_scale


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


## Still a glowing blob until spec 05 step 4 makes it a bear.
func _pixel_kind() -> int:
	return -1


## Its huge tool breaks heavy things, whatever tool it holds.
func is_strong() -> bool:
	return true
