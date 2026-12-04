class_name Digger
extends Node2D
## A yellow digger with a flashing beacon, driven by a little gremlin. It parks in front of a truck
## that stands at the pile and scoops what lies around straight into the truck's bed: down with the
## bucket, up and over its own cab, tip, and back. With no truck to fill it waits at the pile.

## A scoop came out of the pile here.
signal scooped(at: Vector2)

enum State { WAIT, DRIVE, SCOOP }

const YELLOW: Color = Color("#ffd23f")
const YELLOW_DARK: Color = Color("#c99a12")
const INK: Color = Color("#14102b")
const WINDOW: Color = Color("#fff3b8")
const DRIVER: Color = Color("#ffa24a")
const TRACK: Color = Color("#2a2545")
const HUB: Color = Color("#cfc8ff")
const BEACON: Color = Color("#ff9a3a")
const HEAP: Array[Color] = [Color("#e0475b"), Color("#4a7dff"), Color("#38f2c8")]
## Where the boom is hinged, seen from the digger's spot, and how long it is.
const PIVOT: Vector2 = Vector2(-20, -92)
const BOOM: float = 300.0
## The boom's angle with the bucket down at the pile, over the truck behind it, and at rest.
const DOWN_ANGLE: float = 0.22
const OVER_ANGLE: float = -2.7
const REST_ANGLE: float = -0.9
## Parts of one scoop: down to the pile until `DIG`, over to the truck until `TIP`, then back.
const DIG: float = 0.3
const TIP: float = 0.7
## It tips into a truck only when the bucket is this close to the middle of its bed.
const DUMP_REACH: float = 90.0
## Diggers work this far apart, so that each one fills its own truck.
const APART: float = 320.0
## Diggers are drawn this many times as big as a gremlin's world.
const SIZE: float = 1.4

var debris: Debris
var mountain: Mountain
var rules: CrewRules
var gear: Upgrades
var floor_y: float
## Every truck (shared with Main), and every digger: each digger serves its own truck.
var trucks: Array[Truck] = []
var diggers: Array[Digger] = []
var state: State = State.WAIT

var _scoop: float = 0.0
var _truck: Truck
## What is in the bucket: the drawings, hidden, and a heap drawn in the bucket.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _rig: Node2D = Node2D.new()
var _body: MeshInstance2D = MeshInstance2D.new()
var _boom: Node2D = Node2D.new()
var _boom_mesh: MeshInstance2D = MeshInstance2D.new()
var _bucket: MeshInstance2D = MeshInstance2D.new()
var _beacon: Sprite2D
var _pool: Sprite2D
var _halo: Sprite2D
var _dot: Sprite2D
var _drawn_bucket: int = -1
var _drawn_look: Gremlin.Look = Gremlin.Look.NEAR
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
	_pool = Glow.light(Color(YELLOW, 0.3), Vector2(300, 66))
	_halo = Glow.light(Color(YELLOW, 0.2), Vector2(300, 260))
	_halo.position = Vector2(0, -80)
	_halo.z_index = Gremlin.LIGHT_Z
	add_child(_halo)
	_pool.z_index = Gremlin.LIGHT_Z
	add_child(_pool)
	_dot = Glow.light(YELLOW.lightened(0.3), Vector2(240, 240))
	_dot.position = Vector2(0, -60)
	_dot.z_index = Gremlin.LIGHT_Z
	_dot.visible = false
	add_child(_dot)
	add_child(_rig)
	_body.mesh = Gremlin.shared_mesh("digger body", _draw_body)
	_rig.add_child(_body)
	_boom.position = PIVOT
	_boom.rotation = REST_ANGLE
	_rig.add_child(_boom)
	_boom_mesh.mesh = Gremlin.shared_mesh("digger boom", _draw_boom)
	_boom.add_child(_boom_mesh)
	_bucket.position = Vector2(BOOM, 0)
	_boom.add_child(_bucket)
	_beacon = Glow.light(Color(BEACON, 0.9), Vector2(90, 90))
	_beacon.position = Vector2(34, -136)
	_beacon.z_index = Gremlin.LIGHT_Z
	_rig.add_child(_beacon)
	add_child(_load)
	_load.visible = false


## How many things are in the bucket.
func carried() -> int:
	return _carried.size()


## Things one scoop takes.
func bucket() -> int:
	return gear.rules.digger_bucket(gear.level(Upgrades.Item.DIGGER_LEVEL))


## Where the bucket is now, in the world.
func bucket_at() -> Vector2:
	return to_global(PIVOT + Vector2.from_angle(_boom.rotation) * BOOM)


## Where the bucket comes down in the pile, and where it tips, seen from the digger's spot.
static func dig_spot() -> float:
	return (PIVOT.x + cos(DOWN_ANGLE) * BOOM) * SIZE


static func dump_spot() -> float:
	return (PIVOT.x + cos(OVER_ANGLE) * BOOM) * SIZE


## The truck it fills: the trucks out at the pile with room are shared out among the diggers,
## front ones first.
func chosen_truck() -> Truck:
	var loading: Array[Truck] = []
	for truck: Truck in trucks:
		if truck.wants_load():
			loading.append(truck)
	if loading.is_empty():
		return null
	loading.sort_custom(func(a: Truck, b: Truck) -> bool: return a.position.x > b.position.x)
	var mine: int = maxi(0, diggers.find(self))
	return loading[mine] if mine < loading.size() else null


## The ids (`Mountain.THING`) of what is in the bucket.
func load_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for node: MeshInstance2D in _carried:
		ids.append(node.get_meta(Mountain.THING, -1))
	return ids


## Puts things into the bucket (from a save).
func carry_again(node: MeshInstance2D) -> void:
	_load.add_child(node)
	_carried.append(node)


func _process(delta: float) -> void:
	_time += delta
	if state == State.SCOOP:
		_scoop_cycle(delta)
	else:
		_find_work(delta)
	_animate()


## Drives to the pile, with its bucket over what has lain there longest; its truck parks behind
## it. With no truck to fill, it waits there.
func _find_work(delta: float) -> void:
	_truck = chosen_truck()
	var spot: float = _spot()
	_boom.rotation = lerp_angle(_boom.rotation, REST_ANGLE, minf(1.0, delta * 4.0))
	if absf(position.x - spot) > 2.0:
		state = State.DRIVE
		position.x = move_toward(position.x, spot, rules.digger_speed * delta)
		return
	state = State.WAIT
	var near: float = (
		absf(_truck.bed_middle() - (position.x + dump_spot())) if _truck != null else INF
	)
	if near <= DUMP_REACH:
		state = State.SCOOP
		_scoop = 0.0


## Down into the pile, up and over the cab, tip into the truck, and back to rest.
func _scoop_cycle(delta: float) -> void:
	var before: float = _scoop
	_scoop = minf(1.0, _scoop + delta / rules.scoop_seconds)
	if _scoop < DIG:
		_boom.rotation = lerpf(REST_ANGLE, DOWN_ANGLE, _ease(_scoop / DIG))
	elif _scoop < TIP:
		_boom.rotation = lerpf(DOWN_ANGLE, OVER_ANGLE, _ease((_scoop - DIG) / (TIP - DIG)))
	else:
		_boom.rotation = lerpf(OVER_ANGLE, REST_ANGLE, _ease((_scoop - TIP) / (1.0 - TIP)))
	if before < DIG and _scoop >= DIG:
		_dig()
	if before < TIP and _scoop >= TIP:
		_dump()
	if _scoop >= 1.0:
		state = State.WAIT


func _dig() -> void:
	var at: Vector2 = bucket_at()
	var taken: Array[MeshInstance2D] = debris.take(at.x, rules.digger_reach, bucket())
	for node: MeshInstance2D in taken:
		node.position = Vector2.ZERO
		_load.add_child(node)
		_carried.append(node)
	if not taken.is_empty():
		scooped.emit(Vector2(at.x, floor_y))


## Into the truck's bed when it is still there with room; whatever does not fit falls back down.
func _dump() -> void:
	if _carried.is_empty():
		return
	var into: Array[MeshInstance2D] = []
	var at: Vector2 = bucket_at()
	if (
		is_instance_valid(_truck)
		and _truck.wants_load()
		and absf(_truck.bed_middle() - at.x) <= DUMP_REACH
	):
		into = _carried.slice(0, _truck.room())
		_truck.fill(into)
	for node: MeshInstance2D in _carried:
		if into.has(node):
			continue
		_load.remove_child(node)
		node.position = at
		debris.throw(node)
	_carried.clear()


## Where it digs: its bucket over what has lain longest, but never into the mountain; each digger
## further back than the one before.
func _spot() -> float:
	var grid: MountainGrid = mountain.grid
	var foot: float = grid.rules.face_x + grid.face(0) * grid.rules.cell
	var dig_at: float = foot - 60.0
	var oldest: MeshInstance2D = debris.oldest_lying()
	if oldest != null:
		dig_at = minf(oldest.position.x, dig_at)
	return dig_at - dig_spot() - maxi(0, diggers.find(self)) * APART


func _animate() -> void:
	position.y = floor_y
	var driving: bool = state == State.DRIVE
	_rig.position.y = -absf(sin(_time * 16.0)) * 2.0 if driving else 0.0
	# The bucket hangs level, whichever way the boom points.
	_bucket.rotation = -_boom.rotation
	var full: int = int(not _carried.is_empty())
	var key: int = bucket() * 2 + full
	if key != _drawn_bucket:
		_drawn_bucket = key
		var size: float = _bucket_size(bucket())
		_bucket.mesh = Gremlin.shared_mesh(
			"digger bucket %d" % key, _draw_bucket.bind(size, full == 1)
		)
	_beacon.modulate.a = 0.35 + 0.65 * maxf(0.0, sin(_time * 7.0))
	if Gremlin.look != _drawn_look:
		_drawn_look = Gremlin.look
		_rig.visible = _drawn_look != Gremlin.Look.FAR
		_pool.visible = _rig.visible
		_halo.visible = _rig.visible
		_dot.visible = not _rig.visible


static func _ease(share: float) -> float:
	return share * share * (3.0 - 2.0 * share)


## A bigger bucket for each level.
static func _bucket_size(things: int) -> float:
	return 22.0 + sqrt(float(things)) * 5.0


## Tracks, a turning cab with the driver in the window, and a beacon on the roof.
static func _draw_body(pen: Pen) -> void:
	var tracks: Rect2 = Rect2(-70, -36, 140, 36)
	pen.round_box(tracks.grow(3.0), 18.0, INK)
	pen.round_box(tracks, 16.0, TRACK)
	for i: int in 5:
		pen.circle(Vector2(-52 + i * 26, -18), 9.0, HUB)
		pen.circle(Vector2(-52 + i * 26, -18), 4.0, TRACK)
	var cab: Rect2 = Rect2(-50, -126, 104, 90)
	pen.round_box(cab.grow(4.0), 12.0, INK)
	pen.round_box(cab, 10.0, YELLOW)
	pen.rect(Rect2(cab.position.x, cab.end.y - 16.0, cab.size.x, 10.0), YELLOW_DARK)
	var window: Rect2 = Rect2(6, -114, 40, 40)
	pen.round_box(window.grow(3.0), 6.0, INK)
	pen.round_box(window, 5.0, WINDOW)
	var head: Vector2 = window.position + Vector2(18, 30)
	pen.circle(head, 15.0, DRIVER)
	pen.circle(head + Vector2(-4, -5), 3.0, INK)
	pen.circle(head + Vector2(6, -5), 3.0, INK)
	pen.rect(Rect2(28, -140, 12, 14), INK)
	pen.rect(Rect2(30, -138, 8, 10), BEACON)


## The boom, from its hinge out to the bucket.
static func _draw_boom(pen: Pen) -> void:
	pen.round_box(Rect2(-10, -11, BOOM + 20.0, 22), 10.0, INK)
	pen.round_box(Rect2(-6, -7, BOOM + 12.0, 14), 5.0, YELLOW)
	pen.rect(Rect2(10, -3, BOOM - 20.0, 3), YELLOW.lightened(0.4))
	pen.circle(Vector2.ZERO, 9.0, INK)
	pen.circle(Vector2.ZERO, 5.0, HUB)
	pen.circle(Vector2(BOOM, 0), 8.0, INK)


## The bucket with its teeth, hanging under the end of the boom; full, with junk on top.
static func _draw_bucket(pen: Pen, size: float, full: bool) -> void:
	var box: Rect2 = Rect2(-size, 4, size * 2.0, size * 1.2)
	pen.round_box(box.grow(4.0), 8.0, INK)
	pen.round_box(box, 6.0, YELLOW_DARK)
	for i: int in 4:
		var x: float = box.position.x + 6.0 + i * (box.size.x - 12.0) / 3.0
		pen.polygon(
			PackedVector2Array(
				[Vector2(x - 5, box.end.y), Vector2(x + 5, box.end.y), Vector2(x, box.end.y + 9)]
			),
			HUB
		)
	if not full:
		return
	for i: int in 5:
		var x: float = box.position.x + 8.0 + i * (box.size.x - 16.0) / 4.0
		var y: float = box.position.y - 2.0 - (6.0 if i % 2 == 0 else 0.0)
		pen.circle(Vector2(x, y), size * 0.28 + 2.0, INK)
		pen.circle(Vector2(x, y), size * 0.28, HEAP[i % HEAP.size()])
