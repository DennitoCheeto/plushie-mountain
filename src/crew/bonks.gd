class_name Bonks
extends Node
## Slapstick: a thing that comes down on a gremlin's head may bonk it. Each thing gets one try.
## Helmets make a bonk rarer and the stars shorter.

## A gremlin was hit; `at` is its head.
signal bonked(gremlin: Gremlin, at: Vector2)

## How close a thing's middle must come to the middle of a head, in pixels.
const REACH: float = 56.0
## Set on a drawing that has had its try.
const SPENT: StringName = &"bonk_spent"

var rules: CrewRules
var gear: Upgrades
var gremlins: Array[Gremlin] = []

var _mountain: Mountain
var _debris: Debris


func _init(
	new_mountain: Mountain, new_debris: Debris, new_rules: CrewRules, new_gear: Upgrades
) -> void:
	_mountain = new_mountain
	_debris = new_debris
	rules = new_rules
	gear = new_gear


## The chance that a thing coming down on a head bonks it, with the helmets bought so far.
func chance() -> float:
	return rules.bonk_chance * gear.bonk_factor()


## How long a bonked gremlin sees stars, with the helmets bought so far.
func daze_seconds() -> float:
	return rules.daze_seconds * gear.daze_factor()


func _process(_delta: float) -> void:
	for gremlin: Gremlin in gremlins:
		if gremlin.can_be_bonked():
			_check(gremlin)


func _check(gremlin: Gremlin) -> void:
	var head: Vector2 = gremlin.head()
	var thing: MeshInstance2D = _debris.falling_at(head, REACH, rules.bonk_fall_speed)
	if thing == null:
		thing = _mountain.falling_at(head, REACH, rules.bonk_fall_speed)
	if thing == null:
		return
	thing.set_meta(SPENT, true)
	if randf() >= chance():
		return
	_debris.bounce_off(thing)
	gremlin.bonk(daze_seconds(), rules.bonk_grace_seconds)
	bonked.emit(gremlin, head)
