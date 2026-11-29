class_name DigMath
extends RefCounted
## The arithmetic of the tools, kept apart so it can be tested on its own.


## Velocity that carries a held thing from `from` towards `to`.
static func pull(from: Vector2, to: Vector2, stiffness: float, max_speed: float) -> Vector2:
	return ((to - from) * stiffness).limit_length(max_speed)


## Push of a gust at `mouse` on a thing at `at`: away from the mouse, fading towards the edge.
static func gust(mouse: Vector2, at: Vector2, radius: float, force: float) -> Vector2:
	var away: Vector2 = at - mouse
	var distance: float = away.length()
	if distance >= radius:
		return Vector2.ZERO
	var direction: Vector2 = away / distance if distance > 0.5 else Vector2.UP
	return direction * force * (1.0 - distance / radius)


## New velocity of a thing swept by a brush moving with `brush_velocity`.
static func sweep(
	velocity: Vector2, brush_velocity: Vector2, strength: float, min_speed: float
) -> Vector2:
	if brush_velocity.length() < min_speed:
		return velocity
	return velocity.lerp(brush_velocity * strength, 0.5)
