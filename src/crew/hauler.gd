class_name Hauler
extends Gremlin
## An orange gremlin: fetches what lies around and carries it home, on its head or, once carts are
## bought, in a cart it pushes. A bonk makes it drop everything.

## These things (the ids of their kinds) arrived at the base.
signal delivered(kinds: Array[StringName])

enum State { IDLE, FETCH, HOME }

const ORANGE: Color = Color("#ffa24a")
## Where the lowest carried thing sits above the feet and in front of it, and the step up to the
## next one. It holds them in its paws (a blob carries them on its head).
const LOAD_AT: float = 36.0
const LOAD_AHEAD: float = 16.0
const BLOB_LOAD_AT: float = 96.0
const LOAD_STEP: float = 26.0
## How long it stands at the press tipping its load in, in seconds (a raccoon).
const DROP_SECONDS: float = 0.3
const LOAD_SCALE: float = 0.62
## In a cart things lie in rows of this many, from this spot on.
const CART_ROW: int = 3
const CART_LOAD_AT: Vector2 = Vector2(66, -34)
const CART_STEP: Vector2 = Vector2(18, -17)
## Where it waits when nothing lies around, seen from home, unless `wait_x` is set.
const WAIT_AT: float = 130.0
const CART_RED: Color = Color("#e0475b")
const CART_BLUE: Color = Color("#4a7dff")

var debris: Debris
var rules: CrewRules
var state: State = State.IDLE
## Where it waits when nothing lies around.
var wait_x: float

## Holds the drawings of what it carries; it hops along with the body.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _cart: MeshInstance2D = MeshInstance2D.new()
var _drawn_cart: int = 0
var _drop_left: float = 0.0


func _init(new_debris: Debris, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(ORANGE, new_gear)
	debris = new_debris
	rules = new_rules
	wait_x = rules.home_x + WAIT_AT


func _ready() -> void:
	super()
	add_child(_cart)
	add_child(_load)


## How many things it has on its head or in its cart.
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


## True while it tips its load into the press.
func is_dropping() -> bool:
	return _drop_left > 0.0


## Tipping its load into the press, and pushing its cart.
func _job_frame() -> Vector2i:
	if is_dropping():
		return Vector2i(PixelArt.Anim.DROP, int(_drop_left < DROP_SECONDS / 2.0))
	if _walked and _drawn_cart > 0:
		return Vector2i(PixelArt.Anim.PUSH, walk_step())
	return Vector2i(-1, 0)


func _act(delta: float) -> void:
	mood = Mood.HAPPY
	tool_target = TOOL_AT_EASE
	hop = 0.0
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if is_dropping():
		_drop_left = maxf(0.0, _drop_left - delta)
		return
	var waiting: MeshInstance2D = null
	if carried() < capacity():
		waiting = debris.claim(get_instance_id())
	if waiting != null:
		_fetch(waiting.position.x, delta)
	elif carried() > 0:
		_go_home(delta)
	else:
		state = State.IDLE
		_step_towards(wait_x, rules.walk_speed * gear.walk_factor(), delta)
	_load.position.y = -hop
	if is_pixel():
		# Held in front of it, bobbing with its steps.
		_load.position.x = _facing * LOAD_AHEAD
		if _walked and walk_step() % 2 == 1:
			_load.position.y -= PixelArt.ART
	_cart.position.y = -hop * 0.3


func _fetch(at: float, delta: float) -> void:
	state = State.FETCH
	if not _step_towards(at, rules.walk_speed * gear.walk_factor(), delta):
		return
	var room: int = capacity() - carried()
	for node: MeshInstance2D in debris.take(position.x, rules.pickup_reach, room):
		_carry(node)
	if carried() >= capacity():
		debris.release(get_instance_id())


func _go_home(delta: float) -> void:
	state = State.HOME
	if not _step_towards(rules.home_x, rules.walk_speed * gear.walk_factor(), delta):
		return
	var kinds: Array[StringName] = []
	for node: MeshInstance2D in _carried:
		kinds.append(node.get_meta(Debris.KIND, &""))
		node.queue_free()
	_carried.clear()
	kick(-5.0)
	if is_pixel():
		_drop_left = DROP_SECONDS
	delivered.emit(kinds)


func _carry(node: MeshInstance2D) -> void:
	_load.add_child(node)
	var place: int = carried()
	if _drawn_cart > 0:
		var row: int = floori(float(place) / CART_ROW)
		var spot: Vector2 = Vector2(place % CART_ROW, row) * CART_STEP
		node.position = CART_LOAD_AT + spot + Vector2(randf_range(-3.0, 3.0), 0)
	else:
		var lowest: float = LOAD_AT if is_pixel() else BLOB_LOAD_AT
		node.position = Vector2(randf_range(-6.0, 6.0), -lowest - place * LOAD_STEP)
	node.scale = Vector2.ONE * LOAD_SCALE
	_carried.append(node)
	kick(-3.0)


## Everything it carried flies off and lies around again.
func _was_bonked() -> void:
	debris.release(get_instance_id())
	for node: MeshInstance2D in _carried:
		var at: Vector2 = position + _load.position + node.position
		_load.remove_child(node)
		node.position = at
		debris.throw(node)
	_carried.clear()
	_drop_left = 0.0
	state = State.IDLE


func _check_gear() -> void:
	if gear.cart_level() != _drawn_cart:
		_drawn_cart = gear.cart_level()
		_cart.mesh = shared_mesh("cart %d" % _drawn_cart, _draw_cart.bind(_drawn_cart))
		_redraw_tool()
		flash = 0.6
		kick(6.0)
	# The cart stays upright on the ground while the gremlin tumbles through the air.
	_cart.visible = bonk_state == Bonk.NONE and look != Look.FAR
	# From far away a gremlin is only a dot of light.
	_load.visible = look != Look.FAR


func _tool_look() -> int:
	return _drawn_cart


## A sack, until it pushes a cart.
func _draw_tool_shape(pen: Pen) -> void:
	if _drawn_cart > 0:
		return
	pen.line(Vector2(2, 0), Vector2(20, -10), INK, 5.0)
	pen.oval(Vector2(22, 6), 17, 19, INK)
	pen.oval(Vector2(22, 6), 14, 16, Color("#d9a36a"))


## A little red cart, then a big blue wagon with three wheels.
static func _draw_cart(pen: Pen, level: int) -> void:
	if level <= 0:
		return
	var big: bool = level >= 2
	var length: float = 84.0 if big else 62.0
	var depth: float = 34.0 if big else 26.0
	var body: Rect2 = Rect2(48, -14 - depth, length, depth)
	pen.line(Vector2(30, -20), body.position + Vector2(0, 6), INK, 6.0)
	pen.rect(body.grow(3.0), INK)
	pen.rect(body, CART_BLUE if big else CART_RED)
	pen.rect(Rect2(body.position, Vector2(length, 5)), Color(1, 1, 1, 0.35))
	var wheels: int = 3 if big else 2
	for i: int in wheels:
		var x: float = body.position.x + 12.0 + i * (length - 24.0) / (wheels - 1)
		pen.circle(Vector2(x, -9), 11.0, INK)
		pen.circle(Vector2(x, -9), 5.0, Color("#cfc8ff"))
