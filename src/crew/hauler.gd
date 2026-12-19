class_name Hauler
extends Carrier
## A raccoon in an orange vest: fetches what lies around and takes it home in what it pushes: a
## wheelbarrow from the start (spec 08 §4), a wooden handcart or a wagon once carts are bought. A bonk
## makes it drop everything. Sent to a level of the pit, it fetches only what lies on that level and
## climbs the shaft's ladder with its load, or, once a lift stops at its level, leaves the load at the
## lift stop. Once a belt runs on its level, it leaves the load at the belt's end instead whenever that
## is nearer (`Carrier`).

enum State { IDLE, FETCH, HOME }

const ORANGE: Color = Color("#ffa24a")
## In a cart things lie in rows of this many, from this spot on (seen from its feet, facing the
## way it walks), each row on top of the one before.
const CART_ROW: int = 3
const CART_LOAD_AT: Vector2 = Vector2(68, -58)
const CART_STEP: Vector2 = Vector2(28, -18)
## A bigger load than this is drawn no higher: what is on top covers the rest.
const CART_SHOWN: int = 18
## Loading, it bends down and comes up again this many pictures a second.
const LOAD_FPS: float = 3.0
## Where it waits when nothing lies around, seen from home, unless `wait_x` is set.
const WAIT_AT: float = 130.0

var state: State = State.IDLE
## Where it waits when nothing lies around.
var wait_x: float

var _cart: Sprite2D
var _drawn_cart: int = 0


func _init(new_debris: Debris, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(ORANGE, new_gear)
	debris = new_debris
	rules = new_rules
	wait_x = rules.home_x + WAIT_AT


func _ready() -> void:
	super()
	_cart = PixelArt.part(
		PixelArt.CART, PixelArt.CART_CELL, PixelArt.CART_FOOT, 2, PixelArt.CART_ROWS
	)
	_cart.visible = false
	add_child(_cart)
	# The load lies in the cart, so it is drawn over it.
	move_child(_cart, _load.get_index())


## The cart level it pushes right now (0: the wheelbarrow).
func cart_level() -> int:
	return _drawn_cart


func _pixel_kind() -> int:
	return PixelArt.Kind.HAULER


## Its start, stop and turn pictures hold the paws in front: not while it pushes.
func _eases() -> bool:
	return false


func _holds_ahead() -> bool:
	return false


## Loading at the pile (bending down and up again), tipping its load into the press or setting it down
## at a belt or lift stop, and pushing.
func _job_frame() -> Vector2i:
	if is_dropping():
		var anim: PixelArt.Anim = PixelArt.Anim.SET if _setting else PixelArt.Anim.DROP
		return Vector2i(anim, int(_drop_left < DROP_SECONDS / 2.0))
	if is_loading():
		return Vector2i(PixelArt.Anim.SET, _beat(2, LOAD_FPS))
	if _walked:
		return Vector2i(PixelArt.Anim.PUSH, walk_step())
	return Vector2i(-1, 0)


func _act(delta: float) -> void:
	hop = 0.0
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	var dropping: bool = is_dropping()
	match _haul(delta):
		Haul.FETCH:
			state = State.FETCH
		Haul.HOME:
			if not dropping:
				state = State.HOME
		Haul.NONE:
			state = State.IDLE
			if _travel(goal, delta):
				_step_towards(_wait_spot(), _travel_speed(), delta)
	_hold_load()


## Where it waits on its level when nothing lies there: at the foot of the mountain on the ground,
## by the shaft down in the pit.
func _wait_spot() -> float:
	if pit == null or level == 0:
		return wait_x
	return pit.shaft_right() + WAIT_AT * 0.5


func _travel_speed() -> float:
	return _haul_speed()


## Climbing a ladder, it has the whole load on its back.
func _hold_load() -> void:
	super()
	if climbs_now():
		_load.position.x = -_facing * (CART_LOAD_AT.x + CART_STEP.x)


func _most_shown() -> int:
	return CART_SHOWN


func _spot_in_load(place: int) -> Vector2:
	if place >= CART_SHOWN:
		place = CART_SHOWN - CART_ROW + place % CART_ROW
	var row: int = floori(float(place) / CART_ROW)
	var spot: Vector2 = Vector2(place % CART_ROW, row) * CART_STEP
	return CART_LOAD_AT + spot + Vector2(randf_range(-3.0, 3.0), 0)


## In the cart.
func _bundle_spot() -> Vector2:
	return CART_LOAD_AT + Vector2(CART_STEP.x, 10.0)


func _was_bonked() -> void:
	super()
	state = State.IDLE


## What it loaded stays in the wheelbarrow, which stays standing while it tumbles (spec 08b §7).
func _keeps_load() -> bool:
	return not leaving


func _check_gear() -> void:
	_drawn_cart = gear.level(Upgrades.Item.CART)
	# The cart stays upright on the ground while the raccoon tumbles through the air.
	_cart.visible = bonk_state == Bonk.NONE and look != Look.FAR and not climbs_now()
	if _cart.visible:
		_show_cart()
	# From far away a raccoon is only a dot; the load waits in the standing cart during a bonk.
	_load.visible = look != Look.FAR and bonk_state == Bonk.NONE


## The wheelbarrow, the small handcart, then the big wagon with three wheels, in front of it whichever
## way it walks; the wheels turn with its steps.
func _show_cart() -> void:
	var level: int = mini(_drawn_cart, _cart.vframes - 1)
	_cart.frame = level * _cart.hframes + walk_step() / 2 % 2
	_cart.flip_h = _facing < 0.0
	var foot: int = PixelArt.CART_FOOT.x
	_cart.offset.x = -(PixelArt.CART_CELL.x - 1 - foot if _cart.flip_h else foot)
	_cart.position.y = -hop * 0.3


## The cart level it shows (0: the wheelbarrow, -1: nothing, e.g. while it is bonked).
func cart_shown() -> int:
	return _drawn_cart if _cart.visible else -1
