class_name Digger
extends Vehicle
## An orange digger on tracks with a raccoon in the cab and a beacon on its roof. It parks in front
## of a truck that stands at the pile and scoops what lies around straight into the truck's bed:
## the arm swings down into the pile, scoops, lifts up and over its own cab, empties the bucket, and
## swings back. With no truck to fill (spec 07 §6) it scoops anyway, keeps the full bucket over its
## cab, drives to the nearest belt end (or home to the press) and tips it out there. Pixel art
## (spec 05 §5, §7): the tracks roll, the arm swings in a picture per angle, the bucket hangs level
## and tips out.

## A scoop came out of the pile here.
signal scooped(at: Vector2)
## It tipped these things (the ids of their kinds) into the press itself.
signal delivered(kinds: Array[StringName])
## It tipped this many things into a truck, onto a belt or into the press.
signal dropped_off(count: int)

enum State { WAIT, DRIVE, SCOOP, HAUL, TIP }
## What the bucket shows: the columns of the bucket sheet.
enum Scoop { EMPTY, FULL, TIPPING }

## The flash of a scoop; far away it is a block in this orange, this many raccoon dots big.
const YELLOW: Color = Color("#f77622")
const DOT_BLOCK: Vector2 = Vector2(4, 3)
## Art pixels are this many world units (the parts are measured in art pixels).
const SIZE: float = PixelArt.ART
## Where the arm is hinged, how far away the bucket's pin is, and the top of the exhaust pipe
## (keep in step with tools/art/vehicles.js).
const PIVOT: Vector2 = Vector2(-6, -33)
const BOOM: float = 96.0
const PIPE_AT: Vector2 = Vector2(-17, -37)
## The arm's angle with the bucket down at the pile, over the truck behind it, and at rest.
const DOWN_ANGLE: float = 0.22
const OVER_ANGLE: float = -2.95
const REST_ANGLE: float = -0.9
## Parts of one scoop: down to the pile until `DIG`, over to the truck until `TIP`, then back.
const DIG: float = 0.3
const TIP: float = 0.7
## It tips into a truck only when the bucket is this close to the middle of its bed.
const DUMP_REACH: float = 90.0
## Diggers work this far apart, so that each one fills its own truck.
const APART: float = 320.0
## How long the bucket shows tipping out; a new track picture every this many art pixels; how
## fast the beacon blinks and the exhaust puffs.
const TIPPING_SECONDS: float = 0.3
const TRACK_STEP: float = 2.0
const BEACON_FPS: float = 3.0
const PUFF_FPS: float = 6.0

var debris: Debris
var mountain: Mountain
var rules: CrewRules
var gear: Upgrades
var floor_y: float
## Every truck (shared with Main), and every digger: each digger serves its own truck.
var trucks: Array[Truck] = []
var diggers: Array[Digger] = []
var state: State = State.WAIT
## Where it drives home to with a full bucket when no belt is nearer: the press.
var home_x: float = 0.0

var _scoop: float = 0.0
## The arm's angle (0 points at the mountain).
var _angle: float = REST_ANGLE
var _tipping_left: float = 0.0
var _truck: Truck
## What is in the bucket: the drawings, hidden.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []
var _arm: Sprite2D
var _body: Sprite2D
var _bucket: Sprite2D
var _puff: Sprite2D


func _init(
	new_debris: Debris, new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades
) -> void:
	debris = new_debris
	mountain = new_mountain
	rules = new_rules
	gear = new_gear


func _ready() -> void:
	_make_rig(YELLOW, DOT_BLOCK)
	var arm_rows: int = ceili(float(PixelArt.DIGGER_ANGLE_COUNT) / PixelArt.ARM_COLUMNS)
	_arm = _add_part(
		PixelArt.part(
			PixelArt.DIGGER_ARM,
			PixelArt.ARM_CELL,
			PixelArt.ARM_PIVOT,
			PixelArt.ARM_COLUMNS,
			arm_rows
		),
		PIVOT
	)
	_puff = _add_part(
		PixelArt.part(PixelArt.PUFF, PixelArt.PUFF_CELL, PixelArt.PUFF_AT, PixelArt.PUFF_FRAMES, 2),
		PIPE_AT
	)
	_body = _add_part(
		PixelArt.part(
			PixelArt.DIGGER, PixelArt.DIGGER_CELL, PixelArt.DIGGER_FOOT, PixelArt.DIGGER_COLUMNS, 1
		),
		Vector2.ZERO
	)
	_bucket = _add_part(
		PixelArt.part(
			PixelArt.BUCKET,
			PixelArt.BUCKET_CELL,
			PixelArt.BUCKET_PIN,
			Scoop.size(),
			PixelArt.BUCKET_SIZES
		),
		Vector2.ZERO
	)
	add_child(_load)
	_load.visible = false
	_animate()


## How many things are in the bucket.
func carried() -> int:
	return _carried.size()


## Things one scoop takes.
func bucket() -> int:
	return gear.rules.digger_bucket(gear.level(Upgrades.Item.DIGGER_LEVEL))


## Which bucket it has (a row of the bucket sheet): a bigger one for each level.
func bucket_picture() -> int:
	return size_picture(gear.rules.digger_buckets, bucket(), PixelArt.BUCKET_SIZES)


## What the bucket shows now.
func scoop_shown() -> Scoop:
	if _tipping_left > 0.0:
		return Scoop.TIPPING
	return Scoop.FULL if not _carried.is_empty() else Scoop.EMPTY


## Which picture of the arm shows now.
func arm_picture() -> int:
	return PixelArt.angle_picture(_angle, PixelArt.DIGGER_ANGLES, PixelArt.DIGGER_ANGLE_COUNT)


## Where the bucket is now, in the world.
func bucket_at() -> Vector2:
	return to_global((PIVOT + Vector2.from_angle(_angle) * BOOM) * SIZE)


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
	_tipping_left = maxf(0.0, _tipping_left - delta)
	match state:
		State.SCOOP:
			_scoop_cycle(delta)
		State.HAUL:
			_haul(delta)
		State.TIP:
			_tip_cycle(delta)
		_:
			_find_work(delta)
	_animate()


## Where it tips its bucket when it has no truck: the end of the nearest running belt on the
## ground, or the press when that is nearer.
func drop_x() -> float:
	var belt: Belt = Gremlin.belts.nearest(0, position.x) if Gremlin.belts != null else null
	if belt != null and absf(belt.right - position.x) < absf(home_x - position.x):
		return belt.right
	return home_x


## Drives the full bucket, over its cab, to `drop_x` (the bucket's tipping spot over it).
func _haul(delta: float) -> void:
	_angle = lerp_angle(_angle, OVER_ANGLE, minf(1.0, delta * 4.0))
	var spot: float = drop_x() - dump_spot()
	if absf(position.x - spot) > 2.0:
		var before: float = position.x
		position.x = move_toward(position.x, spot, rules.digger_speed * delta)
		_rolled += absf(position.x - before) / SIZE
		return
	state = State.TIP
	_scoop = 0.0


## At the drop: the bucket tips out, then it drives back to the pile.
func _tip_cycle(delta: float) -> void:
	_angle = OVER_ANGLE
	var before: float = _scoop
	_scoop = minf(1.0, _scoop + delta / (rules.scoop_seconds * (1.0 - TIP)))
	if before < 0.5 and _scoop >= 0.5 and not _drop_off():
		# The belt stopped (or went) meanwhile: on to the next drop.
		state = State.HAUL
		return
	if _scoop >= 1.0:
		state = State.WAIT


## Lets go of the bucket's load: onto the belt's end or into the press, whichever the bucket is
## over. False (and it keeps the load) when it is over neither.
func _drop_off() -> bool:
	if _carried.is_empty():
		return true
	var at: float = position.x + dump_spot()
	var belt: Belt = Gremlin.belts.nearest(0, position.x) if Gremlin.belts != null else null
	var on_belt: bool = belt != null and absf(belt.right - at) <= DUMP_REACH
	if not on_belt and absf(home_x - at) > DUMP_REACH:
		return false
	_tipping_left = TIPPING_SECONDS
	var things: Array = []
	var kinds: Array[StringName] = []
	for node: MeshInstance2D in _carried:
		_load.remove_child(node)
		things.append(node)
		kinds.append(node.get_meta(Debris.KIND, &""))
	_carried.clear()
	dropped_off.emit(things.size())
	if on_belt:
		Gremlin.belts.put(belt, things)
		return true
	for node: MeshInstance2D in things:
		node.queue_free()
	delivered.emit(kinds)
	return true


## Drives to the pile, with its bucket over what has lain there longest; its truck parks behind
## it. With no free truck it scoops anyway and takes the bucket to a belt or home (`_haul`).
func _find_work(delta: float) -> void:
	_truck = chosen_truck()
	if _truck == null and not _carried.is_empty():
		# A full bucket (kept, or from a save) and no truck: off to the drop.
		state = State.HAUL
		return
	var spot: float = _spot()
	_angle = lerp_angle(_angle, REST_ANGLE, minf(1.0, delta * 4.0))
	if absf(position.x - spot) > 2.0:
		state = State.DRIVE
		var before: float = position.x
		position.x = move_toward(position.x, spot, rules.digger_speed * delta)
		_rolled += absf(position.x - before) / SIZE
		return
	state = State.WAIT
	var near: float = (
		absf(_truck.bed_middle() - (position.x + dump_spot())) if _truck != null else INF
	)
	if near <= DUMP_REACH or (_truck == null and debris.lying_on(0) > 0):
		state = State.SCOOP
		_scoop = 0.0


## Down into the pile, up and over the cab, tip into the truck, and back to rest. With no truck it
## keeps the full bucket over the cab and drives off with it.
func _scoop_cycle(delta: float) -> void:
	var before: float = _scoop
	_scoop = minf(1.0, _scoop + delta / rules.scoop_seconds)
	if _scoop < DIG:
		_angle = lerpf(REST_ANGLE, DOWN_ANGLE, _ease(_scoop / DIG))
	elif _scoop < TIP:
		_angle = lerpf(DOWN_ANGLE, OVER_ANGLE, _ease((_scoop - DIG) / (TIP - DIG)))
	else:
		_angle = lerpf(OVER_ANGLE, REST_ANGLE, _ease((_scoop - TIP) / (1.0 - TIP)))
	if before < DIG and _scoop >= DIG:
		_dig()
	if before < TIP and _scoop >= TIP:
		_dump()
		if not _carried.is_empty():
			state = State.HAUL
			return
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
## With no truck it keeps the load.
func _dump() -> void:
	if _carried.is_empty() or _truck == null:
		return
	_tipping_left = TIPPING_SECONDS
	var into: Array[MeshInstance2D] = []
	var at: Vector2 = bucket_at()
	if (
		is_instance_valid(_truck)
		and _truck.wants_load()
		and absf(_truck.bed_middle() - at.x) <= DUMP_REACH
	):
		into = _carried.slice(0, _truck.room())
		_truck.fill(into)
		dropped_off.emit(into.size())
	for node: MeshInstance2D in _carried:
		if into.has(node):
			continue
		_load.remove_child(node)
		node.position = at
		debris.throw(node)
	_carried.clear()


## Where it digs: its bucket over what has lain longest on the ground, but never into the
## mountain; each digger further back than the one before.
func _spot() -> float:
	var grid: MountainGrid = mountain.grid
	var foot: float = grid.rules.face_x + grid.face(0) * grid.rules.cell
	var dig_at: float = foot - 60.0
	var oldest: MeshInstance2D = debris.oldest_on(0)
	if oldest != null:
		dig_at = minf(oldest.position.x, dig_at)
	return dig_at - dig_spot() - maxi(0, diggers.find(self)) * APART


## Picks the pictures: the arm at its angle, the bucket on its end (on whole pixels, where that
## picture of the arm ends), the tracks by how far it drove, the beacon, the puffs.
func _animate() -> void:
	_check_look()
	position.y = floor_y
	_bounce(state == State.DRIVE)
	var arm: int = arm_picture()
	_arm.frame = arm
	var shown: float = PixelArt.picture_angle(
		arm, PixelArt.DIGGER_ANGLES, PixelArt.DIGGER_ANGLE_COUNT
	)
	_bucket.position = (PIVOT + (Vector2.from_angle(shown) * BOOM).round()) * SIZE
	_bucket.frame = bucket_picture() * Scoop.size() + scoop_shown()
	_body.frame = _wheel_frame(TRACK_STEP) + 2 * _beat(2, BEACON_FPS)
	_puff.frame = _beat(PixelArt.PUFF_FRAMES, PUFF_FPS)


static func _ease(share: float) -> float:
	return share * share * (3.0 - 2.0 * share)
