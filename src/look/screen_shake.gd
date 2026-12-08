class_name ScreenShake
extends RefCounted
## How much the world shakes on the screen (spec 07 choice 4A): the crew's hits barely shake it, your
## fist, the golems, the catapults and big slides do. The player's slider (`strength`, off to full)
## scales all of it. Each kick adds to the shake, up to `MOST`, and it fades away quickly.

## The most it shakes (world units to each side, at full strength), and how fast it calms down.
const MOST: float = 9.0
const FADE: float = 30.0
## Your own hand: a pull, and the ring of a shockwave.
const FIST: float = 1.5
const SHOCKWAVE: float = 2.5
## A smasher's hit and mega hit, and a bear's hit, each less in a big crew (divided by the square
## root of how many there are): barely.
const CREW_HIT: float = 0.4
const MEGA_HIT: float = 1.5
const BEAR_HIT: float = 0.8
## A bear's or a golem's heavy step (less in a crowd of them), and a raccoon bonked by a thing.
const STEP: float = 0.3
const BONK: float = 0.6
## A golem's stomp (less in a crowd of them), a heavy thing breaking loose, and a big slide in view.
const STOMP: float = 6.0
const HEAVY: float = 3.0
const SLIDE: float = 2.0

## The slider in the settings: 0 never shakes, 1 shakes fully. Saved.
var strength: float = 1.0
## How much it shakes now, before `strength`.
var amount: float = 0.0


## Shakes `size` more, up to `MOST`.
func kick(size: float) -> void:
	amount = minf(MOST, amount + size)


## A kick shared by a crowd of `count`: the bigger the crowd, the less each one shakes.
func kick_crowd(size: float, count: int) -> void:
	kick(size / sqrt(maxf(1.0, count)))


## Shakes as much as it ever does (the clock coming down, a daredevil's blast).
func full() -> void:
	amount = MOST


## Calms down by `delta` seconds and says where the world is pushed to this frame.
func tick(delta: float) -> Vector2:
	amount = move_toward(amount, 0.0, delta * FADE)
	return Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amount * strength


func to_save() -> Dictionary:
	return {"strength": strength}


## Old saves have no settings: full strength.
func load_save(saved: Dictionary) -> void:
	strength = clampf(float(saved.get("strength", 1.0)), 0.0, 1.0)
