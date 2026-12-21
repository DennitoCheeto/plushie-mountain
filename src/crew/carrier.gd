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
## A bigger load than this is drawn no higher: what is on top covers the rest.
const PAWS_SHOWN: int = 8

## Where loose things lie; without it, it never carries.
var debris: Debris
var rules: CrewRules

## Holds the drawings of what it carries; it hops along with the body.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _drop_left: float = 0.0
## True while it stands at the pile and loads, thing by thing (`CrewRules.load_seconds`), and the
## things it may take by now (less than one between two).
var _loading: bool = false
var _load_due: float = 0.0
## The picture of the bundle it took along (the things in it are hidden), and null without one.
var _bundle: Sprite2D
## The belts it walked past with this load, and whether the lift too, because no more may wait there
## (`PitRules.waiting_most`): it goes on to the next belt, up the ladders or all the way home.
var _past_belts: Array[Belt] = []
var _past_lift: bool = false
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


## True while it stands at the pile and loads.
func is_loading() -> bool:
	return _loading


## Things it loads a second: a hauler's whole load in `CrewRules.load_seconds`, however big (carts
## take longer).
func _loads_per_second() -> float:
	return gear.carry(rules.carry) / maxf(rules.load_seconds * gear.load_time, 0.01)


func _carrying() -> bool:
	return carried() > 0


## How fast it walks while hauling: faster on the paved road (spec 08b §7).
func _haul_speed() -> float:
	var road: float = gear.factor(&"road") if on_road() else 1.0
	return rules.walk_speed * gear.walk_factor() * road


## One frame of hauling: fetch the thing it claimed on its level until full, then take the load
## away. NONE when nothing lies there for it and it carries nothing; while tipping a load out it
## says HOME.
func _haul(delta: float) -> Haul:
	if is_dropping():
		_drop_left = maxf(0.0, _drop_left - delta)
		return Haul.HOME
	var waiting: MeshInstance2D = null
	if carried() < capacity():
		waiting = _claim()
	_loading = _loading and waiting != null
	if waiting != null:
		if _travel(goal, delta):
			_fetch(waiting, delta)
		return Haul.FETCH
	if carried() == 0:
		return Haul.NONE
	if belts != null:
		belts.note(goal)
	# Below the ground with a lift there: the load goes on the lift. Else up the shaft first:
	# home is on the ground. A belt end nearer than either takes it.
	if goal > 0 and lifts != null and lifts.reaches(goal) and not _past_lift:
		if _travel(goal, delta):
			_leave_load(lifts.drop_x(), delta)
	elif _travel(0, delta):
		_leave_load(rules.home_x, delta)
	return Haul.HOME


## What it goes to fetch next on its level (`Debris.claim`), or null.
func _claim() -> MeshInstance2D:
	return debris.claim(get_instance_id(), goal)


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


## Walks to the thing it claimed, then stands there and loads what lies within reach, thing by
## thing. With nothing left in reach it walks on to the next. A bundle (spec 08 §4) is loaded at once.
func _fetch(waiting: MeshInstance2D, delta: float) -> void:
	if not _loading:
		if not _step_towards(waiting.position.x, _haul_speed(), delta):
			return
		if waiting.has_meta(Bundles.BUNDLE):
			_take_bundle(waiting)
			return
		_loading = true
		_load_due = 0.0
	_load_due += _loads_per_second() * delta
	var now: int = mini(floori(_load_due), capacity() - carried())
	if now <= 0:
		return
	_load_due -= now
	var taken: Array[MeshInstance2D] = debris.take(position.x, rules.pickup_reach, now, level, true)
	for node: MeshInstance2D in taken:
		_carry(node)
	_loading = taken.size() == now and carried() < capacity()
	if carried() >= capacity():
		debris.release(get_instance_id())


## Takes along the bundle `waiting` is in, or as much of it as it still has room for.
func _take_bundle(waiting: MeshInstance2D) -> void:
	for node: MeshInstance2D in debris.take_packed(waiting, capacity() - carried()):
		_carry(node)
	debris.release(get_instance_id())
	_show_bundle()


## What it carries shows as a bundle.
func _show_bundle() -> void:
	for node: MeshInstance2D in _carried:
		node.visible = false
	if _bundle == null:
		_bundle = Bundles.picture(get_instance_id())
		_bundle.position = _bundle_spot()
		_load.add_child(_bundle)


## True while it has a bundle in its load.
func has_bundle() -> bool:
	return _bundle != null


## Where a bundle sits in its load.
func _bundle_spot() -> Vector2:
	return Vector2(0.0, -LOAD_AT + LOAD_STEP * 0.5)


## Its load is gone: so is the bundle, whose things show again.
func _unpack() -> void:
	for node: MeshInstance2D in _carried:
		node.visible = true
	_carried.clear()
	if _bundle != null:
		_bundle.queue_free()
		_bundle = null


func _go_home(delta: float) -> void:
	if not _step_towards(rules.home_x, _haul_speed(), delta):
		return
	var kinds: Array[StringName] = []
	for node: MeshInstance2D in _carried:
		kinds.append(node.get_meta(Debris.KIND, &""))
		node.queue_free()
	_unpack()
	_drop_left = DROP_SECONDS
	_forget_way()
	_setting = false
	dropped_off.emit(kinds.size())
	delivered.emit(kinds)


## Takes its load to the end of the nearest belt on its level if that is nearer than `other_x`
## (home on the ground, the lift stop below); else home or to the lift stop. Beside a belt along its
## level it sets the load down on it where it stands. Where it finds no room it keeps its load and goes
## on.
func _leave_load(other_x: float, delta: float) -> void:
	# Spec 08b §4 (A6): beside a belt along its level it sets the load down on the band right there,
	# instead of pushing it along the belt to its start.
	var by: Belt = belts.loader.beside(level, position.x) if belts != null else null
	if by != null and not by in _past_belts and not belts.is_full(by):
		belts.loader.set_down(by, _hand_over(), position.x)
		return
	var belt: Belt = belts.nearest(level, position.x, _past_belts) if belts != null else null
	if belt != null and absf(belt.right - position.x) < absf(other_x - position.x):
		if not _step_towards(belt.right, _haul_speed(), delta):
			return
		if belts.is_full(belt):
			if _goes_past():
				_past_belts.append(belt)
		else:
			belts.put(belt, _hand_over())
	elif level == 0:
		_go_home(delta)
	elif _step_towards(lifts.drop_x(), _haul_speed(), delta):
		if lifts.takes(level):
			lifts.drop(level, _hand_over())
		elif _goes_past():
			_past_lift = true


## With no room at a belt or lift stop it goes on with its load; else it waits there for room.
func _goes_past() -> bool:
	return true


## True when there is room where it would leave a load from here: at the nearest belt, else the lift.
func is_way_free() -> bool:
	var belt: Belt = belts.nearest(level, position.x) if belts != null else null
	if belt != null:
		return not belts.is_full(belt)
	return level == 0 or lifts == null or not lifts.reaches(level) or lifts.takes(level)


func _forget_way() -> void:
	_past_belts.clear()
	_past_lift = false


## Lets go of everything it carries (to leave it at a lift stop or a belt) and tips it out.
func _hand_over() -> Array:
	var things: Array = []
	for node: MeshInstance2D in _carried:
		if node.get_parent() == _load:
			_load.remove_child(node)
		things.append(node)
	_unpack()
	_drop_left = DROP_SECONDS
	_forget_way()
	_setting = true
	dropped_off.emit(things.size())
	return things


## Takes a thing up. What lies under the top of a big load is not seen: it waits outside the scene, as
## late in the game a crew carries twenty thousand things (#149).
func _carry(node: MeshInstance2D) -> void:
	if carried() < _most_shown():
		_load.add_child(node)
	node.position = _spot_in_load(carried())
	node.scale = Vector2.ONE * LOAD_SCALE
	_carried.append(node)


## How many things of its load are drawn.
func _most_shown() -> int:
	return PAWS_SHOWN


## What it carries outside the scene is freed with it.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for node: Variant in _carried:
		if is_instance_valid(node) and (node as Node).get_parent() == null:
			(node as Node).free()


## Where the next carried thing goes (`place` things are already there): stacked in its paws.
func _spot_in_load(place: int) -> Vector2:
	if place >= PAWS_SHOWN:
		place = PAWS_SHOWN - 1 - place % 3
	return Vector2(randf_range(-6.0, 6.0), -LOAD_AT - place * LOAD_STEP)


## Everything it carried flies off and lies around again, unless it `_keeps_load()`.
func _was_bonked() -> void:
	if debris == null:
		return
	debris.release(get_instance_id())
	_loading = false
	_forget_way()
	_drop_left = 0.0
	if _keeps_load():
		return
	for node: MeshInstance2D in _carried:
		var at: Vector2 = position + _load.position + node.position * _load.scale
		if node.get_parent() == _load:
			_load.remove_child(node)
		node.position = at
	var fallen: Array[MeshInstance2D] = _carried.duplicate()
	_unpack()
	for node: MeshInstance2D in fallen:
		debris.throw(node)


## True when a bonk leaves its load where it is: in a cart, which stays standing (a hauler).
## Being sent away always empties it.
func _keeps_load() -> bool:
	return false
