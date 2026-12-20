class_name Hauler
extends Carrier
## A raccoon in an orange vest: fetches what lies around and takes it home in what it pushes: a
## wheelbarrow from the start (spec 08 §4), a wooden handcart or a wagon once carts are bought. A bonk
## makes it drop everything. Sent to a level of the pit, it fetches only what lies on that level and
## climbs the shaft's ladder with its load, or, once a lift stops at its level, leaves the load at the
## lift stop. Once a belt runs on its level, it leaves the load at the belt's end instead whenever that
## is nearer (`Carrier`).
##
## With nothing to carry it parks the cart and knocks things loose with its bare paws (spec 08b §4), far
## fewer than a smasher, until there is something worth loading again.

## It knocked a thing loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## Its paws landed here.
signal pawed(at: Vector2)

enum State { IDLE, FETCH, HOME, DIG }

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
## Digging, its paws reach this many rows, and it stands this far from the foot of the mountain.
const PAW_ROWS: int = 2
const PAW_FROM: float = 70.0
## Haulers dig up to this much further back than the first, so that they do not stand in one spot.
const SPREAD: float = 90.0
## It shows the paws landing for this long, in seconds.
const PAW_SECONDS: float = 0.25
## It goes back to carrying once this share of a load lies on its level.
const WORTH_LOADING: float = 0.5
## After digging this long, in seconds, it fetches whatever lies there, so that nothing (a find above all)
## is left lying for good.
const DIG_MOST: float = 25.0
## With nothing in reach of its paws it looks again this often, in seconds.
const LOOK_AGAIN: float = 0.5
## Behind it, where the cart stands while it digs.
const PARKED: float = -56.0

var state: State = State.IDLE
## Where it waits when nothing lies around and nothing can be dug.
var wait_x: float
## What it digs at with nothing to carry; without it, it only waits.
var mountain: Mountain
## How much further from the foot it digs than the first (up to `SPREAD`).
var spread: float = 0.0

var _cart: Sprite2D
var _drawn_cart: int = 0
## Seconds until its paws land again, since they last did, and until it looks for something to dig again.
var _paw_left: float = 0.0
## Seconds it has been digging.
var _dug_for: float = 0.0
var _paw_shown: float = 0.0
var _look_left: float = 0.0


func _init(
	new_debris: Debris, new_rules: CrewRules, new_gear: Upgrades, new_mountain: Mountain = null
) -> void:
	super(ORANGE, new_gear)
	debris = new_debris
	rules = new_rules
	mountain = new_mountain
	spread = randf_range(0.0, SPREAD)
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
	if is_digging() and not _walked:
		var work: int = PixelArt.WORK_HIT if _paw_shown > 0.0 else PixelArt.WORK_WIND_UP
		return Vector2i(PixelArt.Anim.WORK, work)
	if _walked:
		return Vector2i(PixelArt.Anim.PUSH, walk_step())
	return Vector2i(-1, 0)


func _act(delta: float) -> void:
	hop = 0.0
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	_look_left -= delta
	if state == State.DIG and carried() == 0:
		_dig(delta)
		_hold_load()
		return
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
				if mountain != null and _look_left <= 0.0:
					_start_digging()
				else:
					_step_towards(_wait_spot(), _travel_speed(), delta)
	_hold_load()


## Where it waits on its level when nothing lies there: at the foot of the mountain on the ground,
## by the shaft down in the pit.
func _wait_spot() -> float:
	if pit == null or level == 0:
		return wait_x
	return pit.shaft_right() + WAIT_AT * 0.5


## True while it knocks things loose with its bare paws, or walks up to do so.
func is_digging() -> bool:
	return state == State.DIG


func _start_digging() -> void:
	state = State.DIG
	_dug_for = 0.0
	_paw_left = _paw_seconds()


## One frame of digging: up to the face, then one swipe after the other. After each one it looks
## whether there is something worth loading (or it was sent to another level).
func _dig(delta: float) -> void:
	_paw_shown -= delta
	_dug_for += delta
	if goal != level or _is_worth_loading():
		_stop_digging()
		return
	var x: float = Smasher.foot_x(mountain.grid, level) - PAW_FROM - spread
	if pit != null:
		x = maxf(x, pit.left_edge(level) + spread * 0.25)
	if not _step_towards(x, _haul_speed(), delta):
		return
	_facing = 1.0
	_paw_left -= delta
	if _paw_left > 0.0:
		return
	_paw_left += _paw_seconds()
	if not _swipe():
		_look_left = LOOK_AGAIN
		_stop_digging()


func _stop_digging() -> void:
	state = State.IDLE
	_paw_shown = 0.0


## Enough lies on its level for a good part of a load (a full pile always does), or anything after a long
## dig (`DIG_MOST`), and it has claimed the first of it.
func _is_worth_loading() -> bool:
	var enough: int = ceili(capacity() * WORTH_LOADING)
	enough = mini(enough, Smasher.pile_limit_of(rules, gear))
	if _dug_for >= DIG_MOST:
		enough = 1
	return debris.lying_on(level) >= enough and _claim() != null


## Seconds between two swipes: a smasher's swing, longer while that would be less than one thing.
func _paw_seconds() -> float:
	var swing: float = rules.windup_seconds + rules.leap_seconds + rules.back_seconds
	return swing * gear.tool_time_factor() / clampf(_paw_things(), 0.01, 1.0)


## Things one swipe is worth: `CrewRules.paw_share` of a smasher's hit.
func _paw_things() -> float:
	return gear.things_per_hit(rules.things_per_hit) * rules.paw_share


## Its paws land: what is at the front of a row it reaches comes loose; a big thing only gets a crack.
## False when there is nothing it can reach.
func _swipe() -> bool:
	var grid: MountainGrid = mountain.grid
	var first: int = randi() % PAW_ROWS
	var landed: bool = false
	for i: int in Smasher.roll(maxf(1.0, _paw_things())):
		var cell: Vector2i = Mountain.NONE
		for row: int in PAW_ROWS:
			if cell == Mountain.NONE:
				cell = Smasher.cell_in_row(grid, Smasher.row_of(level) + (first + row) % PAW_ROWS)
		if cell == Mountain.NONE:
			break
		if not landed:
			pawed.emit(grid.centre(cell))
		landed = true
		var id: int = grid.id_at(cell)
		if grid.is_heavy(id) and not mountain.crack(cell, rules.tool_cracks[0]):
			break
		var kind: ThingKind = ThingLook.kind_of(grid, id)
		var flyer: MeshInstance2D = mountain.copy_of(cell)
		if mountain.remove(cell):
			knocked.emit(kind, flyer)
		else:
			flyer.free()
	_paw_shown = PAW_SECONDS
	return landed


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
	_cart.position = Vector2(PARKED if is_digging() and not _walked else 0.0, -hop * 0.3)


## The cart level it shows (0: the wheelbarrow, -1: nothing, e.g. while it is bonked).
func cart_shown() -> int:
	return _drawn_cart if _cart.visible else -1
