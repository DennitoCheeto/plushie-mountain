class_name Carrier
extends Gremlin
## A raccoon that can carry a load: it fetches what lies on its level and takes it home, to the lift
## stop below, or to the end of a belt when that is nearer. Haulers do nothing else; smashers do it
## when the pile at their face is full (spec 07 §5). A bonk makes it drop everything.

## These things (the ids of their kinds) arrived at the base.
signal delivered(kinds: Array[StringName])
## It brought this many things to the end of its way: the press, a belt or a lift stop.
signal dropped_off(count: int)

## What `_haul` is doing.
enum Haul { NONE, FETCH, HOME }

## Where the lowest carried thing sits above the feet and in front of it, and the step up to the
## next one. It holds them in its paws.
const LOAD_AT: float = 36.0
const LOAD_AHEAD: float = 16.0
const LOAD_STEP: float = 26.0
## How long it stands at the press tipping its load in, in seconds (a raccoon).
const DROP_SECONDS: float = 0.3
const LOAD_SCALE: float = 0.62

## Where loose things lie; without it, it never carries.
var debris: Debris
var rules: CrewRules

## Holds the drawings of what it carries; it hops along with the body.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _drop_left: float = 0.0
## True while the load it lets go of goes onto a belt or a lift stop (it sets it down), not into
## the press (it tips it in).
var _setting: bool = false


func _ready() -> void:
	super()
	add_child(_load)


## How many things it has in its paws (or its cart).
func carried() -> int:
	return _carried.size()


## The ids (`Mountain.THING`) of what it carries.
func load_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for node: MeshInstance2D in _carried:
		ids.append(node.get_meta(Mountain.THING, -1))
	return ids


## Picks up a thing it carried when the game was saved.
func carry_again(node: MeshInstance2D) -> void:
	_carry(node)


## How many things fit.
func capacity() -> int:
	return gear.carry(rules.carry)


## True while it tips its load into the press or sets it down.
func is_dropping() -> bool:
	return _drop_left > 0.0


func _carrying() -> bool:
	return carried() > 0


## How fast it walks while hauling.
func _haul_speed() -> float:
	return rules.walk_speed * gear.walk_factor()


## One frame of hauling: fetch the thing it claimed on its level until full, then take the load
## away. NONE when nothing lies there for it and it carries nothing; while tipping a load out it
## says HOME.
func _haul(delta: float) -> Haul:
	if is_dropping():
		_drop_left = maxf(0.0, _drop_left - delta)
		return Haul.HOME
	var waiting: MeshInstance2D = null
	if carried() < capacity():
		waiting = debris.claim(get_instance_id(), goal)
	if waiting != null:
		if _travel(goal, delta):
			_fetch(waiting.position.x, delta)
		return Haul.FETCH
	if carried() == 0:
		return Haul.NONE
	if belts != null:
		belts.note(goal)
	# Below the ground with a lift there: the load goes on the lift. Else up the shaft first:
	# home is on the ground. A belt end nearer than either takes it.
	if goal > 0 and lifts != null and lifts.reaches(goal):
		if _travel(goal, delta):
			_leave_load(lifts.drop_x(), delta)
	elif _travel(0, delta):
		_leave_load(rules.home_x, delta)
	return Haul.HOME


## Holds the load in front of it, bobbing with its steps; on its back while it climbs, before its
## belly while it turns round.
func _hold_load() -> void:
	_load.position.y = -hop
	_load.scale.x = _facing
	var ahead: bool = _holds_ahead() and not climbs_now() and _turn_left <= 0.0
	_load.position.x = _facing * LOAD_AHEAD if ahead else 0.0
	if _walked and walk_step() % 4 in [1, 2] and _holds_ahead():
		_load.position.y -= PixelArt.ART


## True when the load is in its paws in front of it (not in a cart).
func _holds_ahead() -> bool:
	return true


func _fetch(at: float, delta: float) -> void:
	if not _step_towards(at, _haul_speed(), delta):
		return
	var room: int = capacity() - carried()
	for node: MeshInstance2D in debris.take(position.x, rules.pickup_reach, room, level):
		_carry(node)
	if carried() >= capacity():
		debris.release(get_instance_id())


func _go_home(delta: float) -> void:
	if not _step_towards(rules.home_x, _haul_speed(), delta):
		return
	var kinds: Array[StringName] = []
	for node: MeshInstance2D in _carried:
		kinds.append(node.get_meta(Debris.KIND, &""))
		node.queue_free()
	_carried.clear()
	_drop_left = DROP_SECONDS
	_setting = false
	dropped_off.emit(kinds.size())
	delivered.emit(kinds)


## Takes its load to the end of the nearest belt on its level if that is nearer than `other_x`
## (home on the ground, the lift stop below); else home or to the lift stop.
func _leave_load(other_x: float, delta: float) -> void:
	var belt: Belt = belts.nearest(level, position.x) if belts != null else null
	if belt != null and absf(belt.right - position.x) < absf(other_x - position.x):
		if _step_towards(belt.right, _haul_speed(), delta):
			belts.put(belt, _hand_over())
	elif level == 0:
		_go_home(delta)
	elif _step_towards(lifts.drop_x(), _haul_speed(), delta):
		lifts.drop(level, _hand_over())


## Lets go of everything it carries (to leave it at a lift stop or a belt) and tips it out.
func _hand_over() -> Array:
	var things: Array = []
	for node: MeshInstance2D in _carried:
		_load.remove_child(node)
		things.append(node)
	_carried.clear()
	_drop_left = DROP_SECONDS
	_setting = true
	dropped_off.emit(things.size())
	return things


func _carry(node: MeshInstance2D) -> void:
	_load.add_child(node)
	node.position = _spot_in_load(carried())
	node.scale = Vector2.ONE * LOAD_SCALE
	_carried.append(node)


## Where the next carried thing goes (`place` things are already there): stacked in its paws.
func _spot_in_load(place: int) -> Vector2:
	return Vector2(randf_range(-6.0, 6.0), -LOAD_AT - place * LOAD_STEP)


## Everything it carried flies off and lies around again.
func _was_bonked() -> void:
	if debris == null:
		return
	debris.release(get_instance_id())
	for node: MeshInstance2D in _carried:
		var at: Vector2 = position + _load.position + node.position * _load.scale
		_load.remove_child(node)
		node.position = at
		debris.throw(node)
	_carried.clear()
	_drop_left = 0.0
