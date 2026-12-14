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


## The gremlins in one strip of the ground and their heads, worked out once a frame: late in the game
## hundreds of things fall on a hundred raccoons at one face.
class Strip:
	var gremlins: Array[Gremlin] = []
	var heads: PackedVector2Array = []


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
	# Gremlins sorted into strips of the ground, so that each falling thing only looks at the few
	# heads below it. Checking every head against every thing was too slow for a big crew.
	var strips: Dictionary[int, Strip] = {}
	# Only things between the highest head (less the reach) and the lowest one can bonk anyone.
	var top: float = INF
	var bottom: float = -INF
	for gremlin: Gremlin in gremlins:
		if gremlin.can_be_bonked():
			var head: Vector2 = gremlin.head()
			var at: int = _strip(head.x)
			if not strips.has(at):
				strips[at] = Strip.new()
			strips[at].gremlins.append(gremlin)
			strips[at].heads.append(head)
			top = minf(top, head.y - REACH)
			bottom = maxf(bottom, head.y)
	if strips.is_empty():
		return
	var min_speed: float = rules.bonk_fall_speed
	for thing: MeshInstance2D in _debris.falling(min_speed, top, bottom):
		var gremlin: Gremlin = _head_under(thing.position, strips)
		if gremlin != null:
			thing.set_meta(SPENT, true)
			_try(gremlin, thing)
	for id: int in _mountain.falling(min_speed):
		var at: Vector2 = _mountain.drawn_pose(id).origin
		if at.y < top or at.y > bottom:
			continue
		var gremlin: Gremlin = _head_under(at, strips)
		if gremlin != null:
			_mountain.spend(id)
			_try(gremlin, null)


## A gremlin that can be bonked with its head within reach below `at`, or null.
func _head_under(at: Vector2, strips: Dictionary[int, Strip]) -> Gremlin:
	var middle: int = _strip(at.x)
	for near: int in range(middle - 1, middle + 2):
		if not strips.has(near):
			continue
		var strip: Strip = strips[near]
		for i: int in strip.heads.size():
			var head: Vector2 = strip.heads[i]
			# From above: a thing below the head does not count.
			if at.y <= head.y and at.distance_to(head) <= REACH:
				if strip.gremlins[i].can_be_bonked():
					return strip.gremlins[i]
	return null


## A thing has its one try at this gremlin; a loose `thing` springs off its head.
func _try(gremlin: Gremlin, thing: MeshInstance2D) -> void:
	if randf() >= chance():
		return
	if thing != null:
		_debris.bounce_off(thing)
	var head: Vector2 = gremlin.head()
	gremlin.bonk(daze_seconds(), rules.bonk_grace_seconds)
	bonked.emit(gremlin, head)


func _strip(x: float) -> int:
	return floori(x / (REACH * 2.0))
