class_name Truck
extends Node2D
## A gremlin truck, driven by a little orange gremlin: it drives out to the pile at the foot of the
## mountain, the driver throws what lies there into the bed (a digger scoops in much more), and once
## the bed is full it drives home, backs up to the press and tips its load in. Trucks driving the
## same way keep their distance, so several of them drive as a convoy and queue at the pile.

## These things (the ids of their kinds) arrived at the base.
signal delivered(kinds: Array[StringName])
## It leaves the pile with its load (a honk).
signal set_off(at: Vector2)

enum State { OUT, HOME, TIP }

const AMBER: Color = Color("#ffb347")
const CAB: Color = Color("#e07b2e")
const BED: Color = Color("#c9663a")
const BED_LIGHT: Color = Color("#e8945a")
const STRIPE: Color = Color("#7ff3ff")
const INK: Color = Color("#14102b")
const WINDOW: Color = Color("#fff3b8")
const DRIVER: Color = Color("#ffa24a")
const WHEEL: Color = Color("#2a2545")
const HUB: Color = Color("#cfc8ff")
const FLAME: Color = Color("#ff7a3a")
const HEAP: Array[Color] = [
	Color("#e0475b"), Color("#4a7dff"), Color("#ffd23f"), Color("#38f2c8"), Color("#b27cff")
]
const WHEEL_RADIUS: float = 18.0
## The top of the chassis, where the bed rests, and the front of the bed.
const CHASSIS_TOP: float = -34.0
const BED_FRONT: float = 10.0
## The cab and the headlight, seen from the truck's spot, facing right.
const CAB_BOX: Rect2 = Rect2(16, -108, 74, 74)
const LIGHT_AT: Vector2 = Vector2(92, -56)
## At home it stops with the back of its bed this far right of the press hopper.
const HOME_BACK: float = 20.0
## The heap in the bed is drawn in this many sizes.
const HEAP_STEPS: int = 5
## How far up the bed tips at the press.
const TIP_ANGLE: float = -0.7
## Trucks driving home drive a little lower on the road, so they pass the ones driving out.
const HOME_LANE: float = 10.0
## A truck at least this many times as fast as the first level has a turbo engine.
const TURBO: float = 1.2
## Trucks are drawn this many times as big as a gremlin's world (positions on the road are not).
const SIZE: float = 1.5

var debris: Debris
var mountain: Mountain
var rules: CrewRules
var gear: Upgrades
## Where the press hopper is.
var home_x: float
var floor_y: float
## Every truck, this one included (shared with Main): the ones ahead on the same lane are kept at
## `CrewRules.convoy_gap`.
var convoy: Array[Truck] = []
## Every digger (shared with Main): a digger that fills this truck says where it parks.
var diggers: Array[Digger] = []
var state: State = State.OUT
## 1: driving out to the mountain or loading there; -1: driving home or tipping at the press.
var lane: int = 1

## Holds the hidden drawings of what it carries; the heap in the bed shows how full it is.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _body: MeshInstance2D = MeshInstance2D.new()
var _bed: Node2D = Node2D.new()
var _bed_mesh: MeshInstance2D = MeshInstance2D.new()
var _heap: MeshInstance2D = MeshInstance2D.new()
var _wheels: Array[MeshInstance2D] = []
var _rig: Node2D = Node2D.new()
var _light: Sprite2D
var _pool: Sprite2D
var _halo: Sprite2D
var _flame: Sprite2D
var _dot: Sprite2D
var _drawn_bed: int = -1
var _drawn_heap: int = -1
var _drawn_look: Gremlin.Look = Gremlin.Look.NEAR
var _load_left: float = 0.0
var _idle: float = 0.0
var _tip: float = 0.0
var _moving: bool = false
var _time: float = 0.0


func _init(
	new_debris: Debris, new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades
) -> void:
	debris = new_debris
	mountain = new_mountain
	rules = new_rules
	gear = new_gear


func _ready() -> void:
	_time = randf() * 9.0
	scale = Vector2(SIZE, SIZE)
	_pool = Glow.light(Color(AMBER, 0.35), Vector2(360, 70))
	_halo = Glow.light(Color(AMBER, 0.22), Vector2(420, 220))
	_halo.position = Vector2(-40, -70)
	_halo.z_index = Gremlin.LIGHT_Z
	add_child(_halo)
	_pool.z_index = Gremlin.LIGHT_Z
	add_child(_pool)
	_dot = Glow.light(AMBER.lightened(0.3), Vector2(260, 260))
	_dot.position = Vector2(0, -60)
	_dot.z_index = Gremlin.LIGHT_Z
	_dot.visible = false
	add_child(_dot)
	add_child(_rig)
	_light = Glow.light(Color(WINDOW, 0.7), Vector2(260, 110))
	_light.position = LIGHT_AT + Vector2(110, 10)
	_light.z_index = Gremlin.LIGHT_Z
	_rig.add_child(_light)
	_flame = Glow.light(Color(FLAME, 0.9), Vector2(60, 60))
	_flame.z_index = Gremlin.LIGHT_Z
	_rig.add_child(_flame)
	_rig.add_child(_bed)
	_bed.add_child(_bed_mesh)
	_bed.add_child(_heap)
	_rig.add_child(_body)
	add_child(_load)
	_load.visible = false
	_check_look()


## How many things it has in its bed.
func carried() -> int:
	return _carried.size()


## How many things fit in its bed.
func bed() -> int:
	return gear.rules.truck_bed(gear.level(Upgrades.Item.TRUCK_LEVEL))


## How fast it drives, in pixels per second.
func speed() -> float:
	return gear.rules.truck_speed(gear.level(Upgrades.Item.TRUCK_LEVEL))


## How many more things fit.
func room() -> int:
	return maxi(0, bed() - carried())


## True while it is out at the pile with room in its bed: a digger may scoop into it.
func wants_load() -> bool:
	return state == State.OUT and room() > 0


## The middle of the bed, in the world, while it faces the mountain.
func bed_middle() -> float:
	return position.x + (BED_FRONT - _bed_length(bed()) / 2.0) * SIZE


## The furthest it drives towards the mountain: its nose stops short of the foot.
func front_x() -> float:
	var grid: MountainGrid = mountain.grid
	return grid.rules.face_x + grid.face(0) * grid.rules.cell - CAB_BOX.end.x * SIZE - 20.0


## Takes these things into the bed (the driver or a digger loaded them).
func fill(nodes: Array[MeshInstance2D]) -> void:
	for node: MeshInstance2D in nodes:
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.position = Vector2.ZERO
		_load.add_child(node)
		_carried.append(node)
	if not nodes.is_empty():
		_idle = 0.0


## Puts a thing into the bed (from a save).
func carry_again(node: MeshInstance2D) -> void:
	var one: Array[MeshInstance2D] = [node]
	fill(one)


## The ids (`Mountain.THING`) of what it carries.
func load_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for node: MeshInstance2D in _carried:
		ids.append(node.get_meta(Mountain.THING, -1))
	return ids


func _process(delta: float) -> void:
	_time += delta
	match state:
		State.OUT:
			_work(delta)
		State.HOME:
			_drive_home(delta)
		State.TIP:
			_tip_load(delta)
	_animate(delta)


## At the pile: drive to what has lain longest, and throw in what lies within reach of the bed.
func _work(delta: float) -> void:
	lane = 1
	scale = Vector2(SIZE, SIZE)
	if carried() >= bed():
		_leave()
		return
	var target: float = front_x() - 200.0
	var oldest: MeshInstance2D = debris.oldest_lying()
	var digger: Digger = _digger()
	if digger != null:
		# Its bed right under where the digger tips its bucket.
		target = digger.position.x + Digger.dump_spot() - (bed_middle() - position.x)
	elif oldest != null:
		target = oldest.position.x - (bed_middle() - position.x)
	_moving = not _drive(minf(target, front_x()), delta)
	_idle += delta
	if _moving:
		return
	_load_left -= delta
	if _load_left <= 0.0:
		_load_left = rules.truck_load_seconds
		fill(debris.take(bed_middle(), rules.truck_reach, 1))
	if carried() > 0 and _idle >= rules.truck_patience_seconds:
		_leave()


## The digger that fills this truck, or null.
func _digger() -> Digger:
	for digger: Digger in diggers:
		if digger.chosen_truck() == self:
			return digger
	return null


func _leave() -> void:
	state = State.HOME
	lane = -1
	_moving = true
	set_off.emit(position + LIGHT_AT)


func _drive_home(delta: float) -> void:
	scale = Vector2(-SIZE, SIZE)
	# It stops with the back of its bed over the press, once turned around.
	var stop: float = home_x + HOME_BACK - (BED_FRONT - _bed_length(bed())) * SIZE
	_moving = not _drive(stop, delta)
	if absf(position.x - stop) <= 2.0:
		state = State.TIP
		scale = Vector2(SIZE, SIZE)
		_tip = 0.0
		_moving = false


## The bed tips up and the load slides into the press; then it drives out again.
func _tip_load(delta: float) -> void:
	_tip += delta
	var share: float = minf(1.0, _tip / rules.tip_seconds)
	_bed.rotation = TIP_ANGLE * sin(share * PI)
	if share >= 0.5 and not _carried.is_empty():
		var kinds: Array[StringName] = []
		for node: MeshInstance2D in _carried:
			kinds.append(node.get_meta(Debris.KIND, &""))
			node.queue_free()
		_carried.clear()
		delivered.emit(kinds)
	if share >= 1.0:
		_bed.rotation = 0.0
		state = State.OUT
		lane = 1


## Drives towards `to`, staying behind the truck ahead on its lane. True when it stands still.
func _drive(to: float, delta: float) -> bool:
	if absf(to - position.x) <= 2.0:
		return true
	var way: float = signf(to - position.x)
	var next: float = move_toward(position.x, to, speed() * delta)
	if int(way) == lane:
		var mine: int = convoy.find(self)
		for other: Truck in convoy:
			if other == self or other.lane != lane:
				continue
			var ahead: float = (other.position.x - position.x) * way
			if ahead > 0.0 or (ahead == 0.0 and convoy.find(other) < mine):
				var limit: float = other.position.x - way * rules.convoy_gap
				next = minf(next, limit) if way > 0.0 else maxf(next, limit)
		# Never backwards because of the one ahead.
		if (next - position.x) * way < 0.0:
			next = position.x
	var moved: float = absf(next - position.x)
	position.x = next
	return moved < 0.01


func _animate(delta: float) -> void:
	_check_look()
	var driving: bool = _moving and state != State.TIP
	position.y = floor_y + (HOME_LANE if lane < 0 else 0.0)
	_rig.position.y = -absf(sin(_time * 18.0)) * 2.0 if driving else 0.0
	if driving:
		for wheel: MeshInstance2D in _wheels:
			wheel.rotation += speed() * delta / WHEEL_RADIUS
	var fast: bool = _is_turbo()
	_flame.visible = fast and Gremlin.look != Gremlin.Look.FAR
	if fast:
		var length: float = _bed_length(bed())
		_flame.position = Vector2(BED_FRONT + 2.0, CAB_BOX.position.y - 16.0)
		_flame.modulate.a = 0.6 + 0.4 * sin(_time * 31.0) if driving else 0.3
		_flame.scale = Vector2.ONE * (0.24 if driving else 0.14) * (1.0 + length / 900.0)
	var steps: int = 0 if bed() <= 0 else ceili(float(carried()) / bed() * HEAP_STEPS)
	if steps != _drawn_heap:
		_drawn_heap = steps
		var length_now: float = _bed_length(bed())
		var height: float = _bed_height(bed())
		_heap.mesh = Gremlin.shared_mesh(
			"truck heap %d %d" % [_drawn_bed, steps], _draw_heap.bind(length_now, height, steps)
		)


## Redraws the truck when a level changed it, and shows only a light from far away.
func _check_look() -> void:
	var look: int = _look_key()
	if look != _drawn_bed:
		_drawn_bed = look
		var length: float = _bed_length(bed())
		var height: float = _bed_height(bed())
		var fast: bool = _is_turbo()
		_body.mesh = Gremlin.shared_mesh("truck body %d" % look, _draw_body.bind(length, fast))
		_bed.position = Vector2(BED_FRONT - length, CHASSIS_TOP)
		_bed_mesh.mesh = Gremlin.shared_mesh("truck bed %d" % look, _draw_bed.bind(length, height))
		for wheel: MeshInstance2D in _wheels:
			wheel.queue_free()
		_wheels.clear()
		for x: float in _wheel_xs(length):
			var wheel: MeshInstance2D = MeshInstance2D.new()
			wheel.mesh = Gremlin.shared_mesh("truck wheel", _draw_wheel)
			wheel.position = Vector2(x, -WHEEL_RADIUS)
			_rig.add_child(wheel)
			_wheels.append(wheel)
		_drawn_heap = -1
	if Gremlin.look != _drawn_look:
		_drawn_look = Gremlin.look
		_rig.visible = _drawn_look != Gremlin.Look.FAR
		_pool.visible = _rig.visible
		_halo.visible = _rig.visible
		_dot.visible = not _rig.visible


## Which drawing it needs: the bed size and the engine.
func _look_key() -> int:
	return bed() * 2 + int(_is_turbo())


func _is_turbo() -> bool:
	return speed() >= gear.rules.truck_speeds[0] * TURBO


## A bigger bed is longer and higher.
static func _bed_length(things: int) -> float:
	return 120.0 + sqrt(float(things)) * 8.0


static func _bed_height(things: int) -> float:
	return 40.0 + sqrt(float(things)) * 2.6


static func _wheel_xs(length: float) -> Array[float]:
	var back: float = BED_FRONT - length + 34.0
	var xs: Array[float] = [back, back + 44.0, 62.0]
	if length > 230.0:
		xs.insert(2, back + 88.0)
	return xs


## The chassis, the cab with the driver in its window and a headlight; a turbo engine adds an
## exhaust pipe and a racing stripe.
static func _draw_body(pen: Pen, length: float, fast: bool) -> void:
	var chassis: Rect2 = Rect2(BED_FRONT - length - 6.0, CHASSIS_TOP, length + 98.0, 16.0)
	pen.rect(chassis.grow(3.0), INK)
	pen.rect(chassis, Color("#3a3560"))
	pen.round_box(CAB_BOX.grow(4.0), 14.0, INK)
	pen.round_box(CAB_BOX, 12.0, CAB)
	var window: Rect2 = Rect2(CAB_BOX.position + Vector2(24, 10), Vector2(42, 30))
	pen.round_box(window.grow(3.0), 6.0, INK)
	pen.round_box(window, 5.0, WINDOW)
	# The driver: a little orange gremlin looking out of the window.
	var head: Vector2 = window.position + Vector2(20, 26)
	pen.circle(head, 15.0, DRIVER)
	pen.circle(head + Vector2(-4, -5), 3.0, INK)
	pen.circle(head + Vector2(6, -5), 3.0, INK)
	pen.circle(LIGHT_AT, 9.0, INK)
	pen.circle(LIGHT_AT, 6.0, WINDOW)
	if fast:
		pen.rect(Rect2(CAB_BOX.position.x, CAB_BOX.end.y - 26.0, CAB_BOX.size.x, 8.0), STRIPE)
		pen.rect(Rect2(BED_FRONT - 4.0, CAB_BOX.position.y - 14.0, 10.0, 52.0), INK)
		pen.rect(Rect2(BED_FRONT - 2.0, CAB_BOX.position.y - 12.0, 6.0, 48.0), HUB)


## The bed, drawn from its back bottom corner (the hinge it tips around).
static func _draw_bed(pen: Pen, length: float, height: float) -> void:
	var box: Rect2 = Rect2(0, -height, length, height)
	pen.rect(box.grow(3.0), INK)
	pen.rect(box, BED)
	pen.rect(Rect2(0, -height, length, 6.0), BED_LIGHT)
	var ribs: int = maxi(2, floori(length / 50.0))
	for i: int in ribs:
		var x: float = (i + 0.5) * length / ribs
		pen.rect(Rect2(x - 3.0, -height + 8.0, 6.0, height - 10.0), BED_LIGHT)


## The heap of junk over the rim of the bed: bigger with each step.
static func _draw_heap(pen: Pen, length: float, height: float, steps: int) -> void:
	if steps <= 0:
		return
	var share: float = float(steps) / HEAP_STEPS
	var rise: float = 10.0 + share * (height * 0.9)
	var count: int = 3 + steps * 3
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = steps * 977 + roundi(length)
	for i: int in count:
		var x: float = 10.0 + rng.randf() * (length - 20.0)
		var hump: float = sin(x / length * PI)
		var y: float = -height + 4.0 - rng.randf() * rise * hump
		var size: float = rng.randf_range(7.0, 13.0)
		pen.circle(Vector2(x, y), size + 2.0, INK)
		pen.circle(Vector2(x, y), size, HEAP[i % HEAP.size()])


static func _draw_wheel(pen: Pen) -> void:
	pen.circle(Vector2.ZERO, WHEEL_RADIUS + 3.0, INK)
	pen.circle(Vector2.ZERO, WHEEL_RADIUS, WHEEL)
	pen.circle(Vector2.ZERO, 7.0, HUB)
	pen.rect(Rect2(-2, -WHEEL_RADIUS + 3.0, 4, WHEEL_RADIUS * 2.0 - 6.0), HUB)
