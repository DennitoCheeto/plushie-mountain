class_name Catapult
extends Node2D
## A wooden catapult on wheels in front of the foot of the mountain. It winds its arm back and
## flings its red daredevil gremlin high up the slope; where the gremlin lands it blasts a crater,
## the things in it pour down to the foot, and the steep edges of the crater start a slide.

## A thing came loose in the crater. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## The gremlin landed: a crater this wide at `at`.
signal blasted(at: Vector2, radius: float)
## The arm let go (a creak and a whoosh).
signal flung(at: Vector2)

enum State { LOAD, WIND, FLING, RETURN }

const WOOD: Color = Color("#c98d63")
const WOOD_DARK: Color = Color("#8a5a3a")
const ROPE: Color = Color("#e8d9b0")
const INK: Color = Color("#14102b")
const WHEEL: Color = Color("#2a2545")
const HUB: Color = Color("#cfc8ff")
const SPRING: Color = Color("#7ff3ff")
## Drawn this many times as big as a gremlin's world.
const SIZE: float = 1.5
## Where the arm turns, seen from the catapult's spot, facing the mountain.
const PIVOT: Vector2 = Vector2(-6, -96)
## The arm's angle at rest (lying back), wound back, and at the end of a fling (up and forward).
const REST_ANGLE: float = PI + 0.25
const WOUND_ANGLE: float = PI - 0.2
const FLUNG_ANGLE: float = 1.5 * PI + 0.55
## The whip of the arm, and its way back to rest.
const WHIP_SECONDS: float = 0.22
const RETURN_SECONDS: float = 0.9
## Catapults stand this far apart, and this far in front of the foot of the mountain.
const APART: float = 330.0
const STAND_BACK: float = 260.0
const DRIVE_SPEED: float = 200.0
## Things from the crater land in front of the foot of the mountain, this far out at most.
const POUR_OUT: float = 520.0
const WHEEL_RADIUS: float = 18.0

var mountain: Mountain
var rules: CrewRules
var gear: Upgrades
var floor_y: float
## Every catapult (shared with Main), so that they stand apart.
var catapults: Array[Catapult] = []
## Its gremlin; set by Main once both are in the world.
var rider: Daredevil:
	set(value):
		rider = value
		rider.landed.connect(_on_landed)
var state: State = State.LOAD

var _clock: float = 0.0
var _reload_left: float = 0.0
var _rig: Node2D = Node2D.new()
var _body: MeshInstance2D = MeshInstance2D.new()
var _arm: Node2D = Node2D.new()
var _arm_mesh: MeshInstance2D = MeshInstance2D.new()
var _wheels: Array[MeshInstance2D] = []
var _pool: Sprite2D
var _lamp: Sprite2D
var _dot: Sprite2D
var _drawn_level: int = -1
var _drawn_look: Gremlin.Look = Gremlin.Look.NEAR
var _time: float = 0.0


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	mountain = new_mountain
	rules = new_rules
	gear = new_gear


func _ready() -> void:
	scale = Vector2(SIZE, SIZE)
	_time = randf() * 9.0
	_pool = Glow.light(Color(WOOD, 0.3), Vector2(300, 66))
	_pool.z_index = Gremlin.LIGHT_Z
	add_child(_pool)
	_dot = Glow.light(WOOD.lightened(0.3), Vector2(220, 220))
	_dot.position = Vector2(0, -60)
	_dot.z_index = Gremlin.LIGHT_Z
	_dot.visible = false
	add_child(_dot)
	add_child(_rig)
	_rig.add_child(_body)
	_arm.position = PIVOT
	_arm.rotation = REST_ANGLE
	_rig.add_child(_arm)
	_arm.add_child(_arm_mesh)
	for x: float in [-52.0, 52.0]:
		var wheel: MeshInstance2D = MeshInstance2D.new()
		wheel.mesh = Gremlin.shared_mesh("catapult wheel", _draw_wheel)
		wheel.position = Vector2(x, -WHEEL_RADIUS)
		_rig.add_child(wheel)
		_wheels.append(wheel)
	_lamp = Glow.light(Color("#ffd977", 0.8), Vector2(70, 70))
	_lamp.position = PIVOT + Vector2(0, -6)
	_lamp.z_index = Gremlin.LIGHT_Z
	_rig.add_child(_lamp)
	_check_look()


## This level's numbers: {"reach", "radius", "things", "reload"} (`ShopRules.catapult_at`).
func numbers() -> Dictionary:
	return gear.rules.catapult_at(gear.level(Upgrades.Item.CATAPULT_LEVEL))


## How long the arm is: the further it flings, the longer.
func arm_length() -> float:
	var reach: int = numbers()["reach"]
	var first: int = gear.rules.catapult_at(0)["reach"]
	return 120.0 + 3.0 * (reach - first)


## Where the cup at the end of the arm is, in the world: the gremlin sits in it.
func cup() -> Vector2:
	return to_global(PIVOT + Vector2.from_angle(_arm.rotation) * arm_length())


## Where it stands: in front of the foot of the mountain, each catapult further back.
func stand_x() -> float:
	return _foot() - STAND_BACK - maxi(0, catapults.find(self)) * APART


## Where its gremlin lands: on top of a column some way up the slope.
func target() -> Vector2:
	var grid: MountainGrid = mountain.grid
	var reach: int = numbers()["reach"]
	var column: int = grid.face(0) + randi_range(maxi(1, floori(reach / 2.0)), reach)
	column = clampi(column, 0, grid.rules.columns - 1)
	return grid.centre(Vector2i(column, maxi(0, grid.height(column) - 1)))


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	_reload_left = maxf(0.0, _reload_left - delta)
	match state:
		State.LOAD:
			_arm.rotation = REST_ANGLE
			var moving: bool = absf(position.x - stand_x()) > 2.0
			position.x = move_toward(position.x, stand_x(), DRIVE_SPEED * delta)
			if moving:
				for wheel: MeshInstance2D in _wheels:
					wheel.rotation += DRIVE_SPEED * delta / WHEEL_RADIUS
			elif rider != null and rider.is_ready() and _reload_left <= 0.0:
				_enter(State.WIND)
		State.WIND:
			var share: float = minf(1.0, _clock / rules.catapult_windup_seconds)
			_arm.rotation = lerpf(REST_ANGLE, WOUND_ANGLE, share * share)
			_rig.position.x = sin(_time * 60.0) * 1.5 * share
			if share >= 1.0:
				_rig.position.x = 0.0
				_enter(State.FLING)
		State.FLING:
			var whip: float = minf(1.0, _clock / WHIP_SECONDS)
			_arm.rotation = lerpf(WOUND_ANGLE, FLUNG_ANGLE, whip)
			if whip >= 1.0:
				rider.cup = cup()
				rider.fling(target())
				flung.emit(cup())
				_reload_left = numbers()["reload"]
				_enter(State.RETURN)
		State.RETURN:
			var back: float = minf(1.0, _clock / RETURN_SECONDS)
			_arm.rotation = lerpf(FLUNG_ANGLE, REST_ANGLE, back)
			if back >= 1.0:
				_arm.rotation = REST_ANGLE
				_enter(State.LOAD)
	position.y = floor_y
	if rider != null:
		rider.home_x = position.x
		if rider.is_ready():
			rider.cup = cup() + Vector2(0, -8)
	_lamp.modulate.a = 0.5 + 0.3 * sin(_time * 3.0)
	_check_look()


func _enter(next: State) -> void:
	state = next
	_clock = 0.0


## The gremlin came down on the mountain: a crater, and what was in it pours down to the foot.
func _on_landed(at: Vector2) -> void:
	var radius: float = numbers()["radius"]
	blasted.emit(at, radius)
	mountain.loosen(at, radius, numbers()["things"], knocked.emit, true)


## Where things from the crater land: in front of the foot of the mountain.
func pour_spot() -> float:
	return _foot() - randf_range(40.0, POUR_OUT)


func _foot() -> float:
	var grid: MountainGrid = mountain.grid
	return grid.rules.face_x + grid.face(0) * grid.rules.cell


## Redraws the arm when a level changed it, and shows only a light from far away.
func _check_look() -> void:
	var level: int = gear.level(Upgrades.Item.CATAPULT_LEVEL)
	if level != _drawn_level:
		_drawn_level = level
		var spring: bool = numbers()["reload"] < gear.rules.catapult_at(0)["reload"]
		_body.mesh = Gremlin.shared_mesh("catapult body %s" % spring, _draw_body.bind(spring))
		_arm_mesh.mesh = Gremlin.shared_mesh(
			"catapult arm %d" % roundi(arm_length()), _draw_arm.bind(arm_length())
		)
	if Gremlin.look != _drawn_look:
		_drawn_look = Gremlin.look
		_rig.visible = _drawn_look != Gremlin.Look.FAR
		_pool.visible = _rig.visible
		_dot.visible = not _rig.visible


## A wooden frame on a cart, with two posts holding the arm's axle; the spring winch adds a big
## glowing coil spring.
static func _draw_body(pen: Pen, spring: bool) -> void:
	var cart: Rect2 = Rect2(-82, -50, 164, 20)
	pen.rect(cart.grow(3.0), INK)
	pen.rect(cart, WOOD_DARK)
	for side: float in [-1.0, 1.0]:
		var post: PackedVector2Array = [
			Vector2(-6 + side * 40, -48), Vector2(-6 + side * 30, -48), PIVOT + Vector2(side * 4, 0)
		]
		pen.polygon(_grown(post, 3.0), INK)
		pen.polygon(post, WOOD)
	# A stop for the arm, where it rests and where it is wound back to.
	pen.rect(Rect2(-80, -66, 20, 16), INK)
	pen.rect(Rect2(-77, -63, 14, 10), WOOD)
	pen.circle(PIVOT, 9.0, INK)
	pen.circle(PIVOT, 5.0, HUB)
	if not spring:
		return
	for i: int in 6:
		var x: float = -50.0 + i * 8.0
		pen.line(Vector2(x, -52), Vector2(x + 8, -76), INK, 6.0)
		pen.line(Vector2(x, -52), Vector2(x + 8, -76), SPRING, 3.5)


## The arm, from the axle to the cup at its end, with a rope.
static func _draw_arm(pen: Pen, length: float) -> void:
	pen.rect(Rect2(-8, -8, length + 8, 16), INK)
	pen.rect(Rect2(-5, -5, length + 2, 10), WOOD)
	pen.line(Vector2(8, 4), Vector2(length * 0.6, 5), ROPE, 3.0)
	# The cup.
	var cup: PackedVector2Array = []
	for i: int in 13:
		var angle: float = i * PI / 12.0
		cup.append(Vector2(length, 0) + Vector2(cos(angle) * 26.0, -sin(angle) * 20.0 - 4.0))
	pen.polygon(_grown(cup, 3.0), INK)
	pen.polygon(cup, WOOD_DARK)


static func _draw_wheel(pen: Pen) -> void:
	pen.circle(Vector2.ZERO, WHEEL_RADIUS + 3.0, INK)
	pen.circle(Vector2.ZERO, WHEEL_RADIUS, WHEEL)
	pen.circle(Vector2.ZERO, 6.0, HUB)
	for i: int in 3:
		var spoke: Vector2 = Vector2.from_angle(i * PI / 3.0) * (WHEEL_RADIUS - 3.0)
		pen.line(-spoke, spoke, HUB, 3.0)


## A shape grown outwards from its middle, for a dark outline behind it.
static func _grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in shape:
		middle += point
	middle /= shape.size()
	var grown: PackedVector2Array = []
	for point: Vector2 in shape:
		grown.append(point + (point - middle).normalized() * by)
	return grown


## One whole round: wind up, whip, then the reload or the gremlin's trip up, down and back,
## whichever takes longer (the balance check uses this too).
static func cycle_seconds(crew: CrewRules, reload: float) -> float:
	var trip: float = crew.fling_seconds + crew.tumble_seconds + crew.catapult_daze_seconds
	trip += Daredevil.LAND_AHEAD / crew.walk_speed
	return crew.catapult_windup_seconds + WHIP_SECONDS + maxf(reload, trip)
