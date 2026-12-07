class_name Hauler
extends Gremlin
## A raccoon in an orange vest: fetches what lies around and carries it home, in its paws or, once
## carts are bought, in a wooden handcart it pushes. A bonk makes it drop everything. Sent to a level
## of the pit, it fetches only what lies on that level and climbs the shaft's ladder with its load,
## or, once a lift stops at its level, leaves the load at the lift stop. Once a belt runs on its
## level, it leaves the load at the belt's end instead whenever that is nearer.

## These things (the ids of their kinds) arrived at the base.
signal delivered(kinds: Array[StringName])

enum State { IDLE, FETCH, HOME }

const ORANGE: Color = Color("#ffa24a")
## Where the lowest carried thing sits above the feet and in front of it, and the step up to the
## next one. It holds them in its paws.
const LOAD_AT: float = 36.0
const LOAD_AHEAD: float = 16.0
const LOAD_STEP: float = 26.0
## How long it stands at the press tipping its load in, in seconds (a raccoon).
const DROP_SECONDS: float = 0.3
const LOAD_SCALE: float = 0.62
## In a cart things lie in rows of this many, from this spot on (seen from its feet, facing the
## way it walks), each row on top of the one before.
const CART_ROW: int = 3
const CART_LOAD_AT: Vector2 = Vector2(68, -58)
const CART_STEP: Vector2 = Vector2(28, -18)
## Where it waits when nothing lies around, seen from home, unless `wait_x` is set.
const WAIT_AT: float = 130.0

var debris: Debris
var rules: CrewRules
var state: State = State.IDLE
## Where it waits when nothing lies around.
var wait_x: float

## Holds the drawings of what it carries; it hops along with the body.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _cart: Sprite2D
var _drawn_cart: int = 0
var _drop_left: float = 0.0
## True while the load it lets go of goes onto a belt or a lift stop (it sets it down), not into
## the press (it tips it in).
var _setting: bool = false


func _init(new_debris: Debris, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(ORANGE, new_gear)
	debris = new_debris
	rules = new_rules
	wait_x = rules.home_x + WAIT_AT


func _ready() -> void:
	super()
	_cart = PixelArt.part(PixelArt.CART, PixelArt.CART_CELL, PixelArt.CART_FOOT, 2, 2)
	_cart.visible = false
	add_child(_cart)
	add_child(_load)


## How many things it has in its paws or in its cart.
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


## The cart level it pushes right now (0: none).
func cart_level() -> int:
	return _drawn_cart


func _pixel_kind() -> int:
	return PixelArt.Kind.HAULER


func _carrying() -> bool:
	return carried() > 0


## Its start, stop and turn pictures hold the paws in front, loaded or not; not with a cart.
func _eases() -> bool:
	return _drawn_cart <= 0


## True while it tips its load into the press.
func is_dropping() -> bool:
	return _drop_left > 0.0


## Tipping its load into the press or setting it down at a belt or lift stop, and pushing its cart.
func _job_frame() -> Vector2i:
	if is_dropping():
		var anim: PixelArt.Anim = PixelArt.Anim.SET if _setting else PixelArt.Anim.DROP
		return Vector2i(anim, int(_drop_left < DROP_SECONDS / 2.0))
	if _walked and _drawn_cart > 0:
		return Vector2i(PixelArt.Anim.PUSH, walk_step())
	return Vector2i(-1, 0)


func _act(delta: float) -> void:
	hop = 0.0
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if is_dropping():
		_drop_left = maxf(0.0, _drop_left - delta)
		return
	var waiting: MeshInstance2D = null
	if carried() < capacity():
		waiting = debris.claim(get_instance_id(), goal)
	if waiting != null:
		state = State.FETCH
		if _travel(goal, delta):
			_fetch(waiting.position.x, delta)
	elif carried() > 0:
		state = State.HOME
		if belts != null:
			belts.note(goal)
		# Below the ground with a lift there: the load goes on the lift. Else up the shaft first:
		# home is on the ground. A belt end nearer than either takes it.
		if goal > 0 and lifts != null and lifts.reaches(goal):
			if _travel(goal, delta):
				_leave_load(lifts.drop_x(), delta)
		elif _travel(0, delta):
			_leave_load(rules.home_x, delta)
	else:
		state = State.IDLE
		if _travel(goal, delta):
			_step_towards(_wait_spot(), _travel_speed(), delta)
	_load.position.y = -hop
	# Held in front of it, bobbing with its steps, or in the cart in front of it; on its back while
	# it climbs, before its belly while it turns round.
	_load.scale.x = _facing
	var ahead: bool = _drawn_cart <= 0 and not climbs_now() and _turn_left <= 0.0
	_load.position.x = _facing * LOAD_AHEAD if ahead else 0.0
	if _walked and walk_step() % 4 in [1, 2] and _drawn_cart <= 0:
		_load.position.y -= PixelArt.ART


## Where it waits on its level when nothing lies there: at the foot of the mountain on the ground,
## by the shaft down in the pit.
func _wait_spot() -> float:
	if pit == null or level == 0:
		return wait_x
	return pit.shaft_right() + WAIT_AT * 0.5


func _travel_speed() -> float:
	return rules.walk_speed * gear.walk_factor()


func _fetch(at: float, delta: float) -> void:
	if not _step_towards(at, rules.walk_speed * gear.walk_factor(), delta):
		return
	var room: int = capacity() - carried()
	for node: MeshInstance2D in debris.take(position.x, rules.pickup_reach, room, level):
		_carry(node)
	if carried() >= capacity():
		debris.release(get_instance_id())


func _go_home(delta: float) -> void:
	if not _step_towards(rules.home_x, rules.walk_speed * gear.walk_factor(), delta):
		return
	var kinds: Array[StringName] = []
	for node: MeshInstance2D in _carried:
		kinds.append(node.get_meta(Debris.KIND, &""))
		node.queue_free()
	_carried.clear()
	_drop_left = DROP_SECONDS
	_setting = false
	delivered.emit(kinds)


## Takes its load to the end of the nearest belt on its level if that is nearer than `other_x`
## (home on the ground, the lift stop below); else home or to the lift stop.
func _leave_load(other_x: float, delta: float) -> void:
	var belt: Belt = belts.nearest(level, position.x) if belts != null else null
	if belt != null and absf(belt.right - position.x) < absf(other_x - position.x):
		if _step_towards(belt.right, _travel_speed(), delta):
			belts.put(belt, _hand_over())
	elif level == 0:
		_go_home(delta)
	elif _step_towards(lifts.drop_x(), _travel_speed(), delta):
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
	return things


func _carry(node: MeshInstance2D) -> void:
	_load.add_child(node)
	var place: int = carried()
	if _drawn_cart > 0:
		var row: int = floori(float(place) / CART_ROW)
		var spot: Vector2 = Vector2(place % CART_ROW, row) * CART_STEP
		node.position = CART_LOAD_AT + spot + Vector2(randf_range(-3.0, 3.0), 0)
	else:
		node.position = Vector2(randf_range(-6.0, 6.0), -LOAD_AT - place * LOAD_STEP)
	node.scale = Vector2.ONE * LOAD_SCALE
	_carried.append(node)


## Everything it carried flies off and lies around again.
func _was_bonked() -> void:
	debris.release(get_instance_id())
	for node: MeshInstance2D in _carried:
		var at: Vector2 = position + _load.position + node.position * _load.scale
		_load.remove_child(node)
		node.position = at
		debris.throw(node)
	_carried.clear()
	_drop_left = 0.0
	state = State.IDLE


func _check_gear() -> void:
	_drawn_cart = gear.cart_level()
	# The cart stays upright on the ground while the raccoon tumbles through the air.
	_cart.visible = _drawn_cart > 0 and bonk_state == Bonk.NONE and look != Look.FAR
	if _cart.visible:
		_show_cart()
	# From far away a raccoon is only a dot.
	_load.visible = look != Look.FAR


## The small handcart, then the big wagon with three wheels, in front of it whichever way it walks;
## the wheels turn with its steps.
func _show_cart() -> void:
	var level: int = mini(_drawn_cart, _cart.vframes) - 1
	_cart.frame = level * _cart.hframes + walk_step() / 2 % 2
	_cart.flip_h = _facing < 0.0
	var foot: int = PixelArt.CART_FOOT.x
	_cart.offset.x = -(PixelArt.CART_CELL.x - 1 - foot if _cart.flip_h else foot)
	_cart.position.y = -hop * 0.3


## The cart level it shows (0: none).
func cart_shown() -> int:
	return _drawn_cart if _cart.visible else 0
