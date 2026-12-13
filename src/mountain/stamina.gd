class_name Stamina
extends RefCounted
## How long your fist can still punch at full strength (spec 08 §4). Punching spends it, a fist that
## does nothing gets it back; with too little left for a whole punch the fist is tired and punches
## weakly, but it always punches. The numbers are in `ShopRules`, the skill tree makes them better.

## Resting starts only after this many seconds without a punch on its way. Without it the single frames
## between two punches (the thing aimed at slid away) gave a fist held down all its stamina back.
const PAUSE: float = 0.3

var gear: Upgrades
## The share that is left, 0 to 1.
var share: float = 1.0

## Seconds since the last punch was on its way.
var _idle: float = 0.0


func _init(new_gear: Upgrades) -> void:
	gear = new_gear


## How many seconds of full punches a rested fist has.
func full_seconds() -> float:
	return gear.rules.stamina_seconds * gear.tree.factor(&"stamina")


## How many seconds an empty fist needs to be rested again.
func rest_seconds() -> float:
	return gear.rules.rest_seconds * gear.tree.factor(&"rest")


## The most things a tired fist's punch takes, on average.
func tired_most() -> float:
	return maxf(1.0, gear.fist_most() * gear.rules.tired_share)


## Seconds of full punches that are left.
func seconds() -> float:
	return share * full_seconds()


## There is enough left for a whole punch that takes `punch` seconds.
func is_enough(punch: float) -> bool:
	return seconds() >= punch


## A punch was on its way for `delta` seconds: a full one spends stamina, a weak one only keeps the
## fist from resting.
func punch(delta: float, full: bool) -> void:
	_idle = 0.0
	if not full:
		return
	share = maxf(share - delta / full_seconds(), 0.0)


## The fist did nothing for `delta` seconds.
func rest(delta: float) -> void:
	var before: float = maxf(_idle, PAUSE)
	_idle += delta
	if _idle > PAUSE:
		share = minf(share + (_idle - before) / rest_seconds(), 1.0)


func is_full() -> bool:
	return share >= 1.0


func to_save() -> Dictionary:
	return {"share": share}


## Takes over what `to_save` saved; older saves have none: rested.
func load_save(data: Dictionary) -> void:
	share = clampf(float(data.get("share", 1.0)), 0.0, 1.0)
