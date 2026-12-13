class_name Truck
extends Vehicle
## A blue truck with a raccoon at the wheel: it drives out to the pile at the foot of the mountain,
## the driver throws what lies there into the bed (a digger scoops in much more), and once the bed
## is full it honks, drives home, backs up to the press and tips its load in. Trucks driving the
## same way keep their distance, so several of them drive as a convoy and queue at the pile.
## Pixel art (spec 05 §5, §7): the wheels turn, the bed bounces, exhaust puffs, it honks, the bed
## tips up into the press.

## These things (the ids of their kinds) arrived at the base.
signal delivered(kinds: Array[StringName])
## It brought this many things home.
signal dropped_off(count: int)
## It leaves the pile with its load (a honk).
signal set_off(at: Vector2)

enum State { OUT, HOME, TIP }

## The flash when a level shows on it.
const AMBER: Color = Color("#feae34")
## Far away it is a block in its cab's blue, this many raccoon dots big.
const BLUE: Color = Color("#0099db")
const DOT_BLOCK: Vector2 = Vector2(5, 3)
## Art pixels are this many world units (the parts are measured in art pixels).
const SIZE: float = PixelArt.ART
## The front of the bed, and the top of the chassis where the bed's hinge is (keep in step with
## tools/art/vehicles.js).
const BED_FRONT: float = 2.0
const CHASSIS_TOP: float = -10.0
## The front bumper, the headlight and the top of the exhaust pipe.
const NOSE: float = 37.0
const LIGHT_AT: Vector2 = Vector2(35, -17)
const PIPE_AT: Vector2 = Vector2(5, -41)
## At home it stops with the back of its bed this far right of the press hopper.
const HOME_BACK: float = 20.0
## Trucks driving home drive a little lower on the road, so they pass the ones driving out.
const HOME_LANE: float = 10.0
## A truck at least this many times as fast as the first level has a turbo engine.
const TURBO: float = 1.2
## A new wheel picture every this many art pixels driven; puffs per second; how long it honks.
const WHEEL_STEP: float = 4.0
const PUFF_FPS: float = 8.0
const HONK_SECONDS: float = 0.7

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
var _body: Sprite2D
var _bed: Sprite2D
var _puff: Sprite2D
var _load_left: float = 0.0
var _idle: float = 0.0
var _tip: float = 0.0
var _honk_left: float = 0.0
var _moving: bool = false


func _init(
	new_debris: Debris, new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades
) -> void:
	debris = new_debris
	mountain = new_mountain
	rules = new_rules
	gear = new_gear


func _ready() -> void:
	_make_rig(BLUE, DOT_BLOCK)
	_puff = _add_part(
		PixelArt.part(PixelArt.PUFF, PixelArt.PUFF_CELL, PixelArt.PUFF_AT, PixelArt.PUFF_FRAMES, 2),
		PIPE_AT
	)
	_bed = _add_part(
		PixelArt.part(
			PixelArt.TRUCK_BED,
			PixelArt.BED_CELL,
			PixelArt.BED_HINGE,
			PixelArt.HEAP_STEPS + 1 + 2 * PixelArt.TIP_PICTURES,
			PixelArt.TRUCK_BEDS.size()
		),
		Vector2.ZERO
	)
	_body = _add_part(
		PixelArt.part(
			PixelArt.TRUCK,
			PixelArt.TRUCK_CELL,
			PixelArt.TRUCK_FOOT,
			PixelArt.TRUCK_COLUMNS,
			PixelArt.TRUCK_BEDS.size() * 2
		),
		Vector2.ZERO
	)
	add_child(_load)
	_load.visible = false
	_animate(0.0)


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


## Which bed it has (a row of the sheets): a bigger one for a bigger load.
func bed_picture() -> int:
	return size_picture(gear.rules.truck_beds, bed(), PixelArt.TRUCK_BEDS.size())


## How long its bed is, in art pixels.
func bed_length() -> float:
	return PixelArt.TRUCK_BEDS[bed_picture()]


## True when it has the turbo engine (chrome stacks, a flame decal, flames in the exhaust).
func is_turbo() -> bool:
	return speed() >= gear.rules.truck_speeds[0] * TURBO


## The row of the body's sheet it shows: its bed, and its engine.
func body_row() -> int:
	return bed_picture() * 2 + int(is_turbo())


## True while it honks.
func is_honking() -> bool:
	return _honk_left > 0.0


## The picture of its bed: the heap at its step, or a step of tipping, loaded or empty.
func bed_column() -> int:
	return _bed.frame % _bed.hframes


## The middle of the bed, in the world, while it faces the mountain.
func bed_middle() -> float:
	return position.x + (BED_FRONT - bed_length() / 2.0) * SIZE


## The furthest it drives towards the mountain: its nose stops short of the foot.
func front_x() -> float:
	var grid: MountainGrid = mountain.grid
	return grid.rules.face_x + grid.face(0) * grid.rules.cell - NOSE * SIZE - 20.0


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
	_honk_left = maxf(0.0, _honk_left - delta)
	match state:
		State.OUT:
			_work(delta)
		State.HOME:
			_drive_home(delta)
		State.TIP:
			_tip_load(delta)
	_animate(delta)


## At the pile: drive to what has lain longest on the ground (it cannot reach into the
## pit), and throw in what lies within reach of the bed.
func _work(delta: float) -> void:
	lane = 1
	scale = Vector2.ONE
	if carried() >= bed():
		_leave()
		return
	var target: float = front_x() - 200.0
	var oldest: MeshInstance2D = debris.oldest_on(0)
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
	_honk_left = HONK_SECONDS
	set_off.emit(position + LIGHT_AT * SIZE)


func _drive_home(delta: float) -> void:
	scale = Vector2(-1, 1)
	# It stops with the back of its bed over the press, once turned around.
	var stop: float = home_x + HOME_BACK - (BED_FRONT - bed_length()) * SIZE
	_moving = not _drive(stop, delta)
	if absf(position.x - stop) <= 2.0:
		state = State.TIP
		scale = Vector2.ONE
		_tip = 0.0
		_moving = false


## The bed tips up and the load slides into the press; then it drives out again.
func _tip_load(delta: float) -> void:
	_tip += delta
	var share: float = minf(1.0, _tip / rules.tip_seconds)
	if share >= 0.5 and not _carried.is_empty():
		var kinds: Array[StringName] = []
		for node: MeshInstance2D in _carried:
			kinds.append(node.get_meta(Debris.KIND, &""))
			node.queue_free()
		_carried.clear()
		dropped_off.emit(kinds.size())
		delivered.emit(kinds)
	if share >= 1.0:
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
	_rolled += moved / SIZE
	return moved < 0.01


## Picks the pictures: the wheels by how far it drove, honking, the bed (bouncing a pixel out of
## step with the body while it drives, its heap, or tipping), the puffs.
func _animate(_delta: float) -> void:
	_check_look()
	position.y = floor_y + (HOME_LANE if lane < 0 else 0.0)
	var driving: bool = _moving and state != State.TIP
	_bounce(driving)
	_body.frame = (
		body_row() * PixelArt.TRUCK_COLUMNS + _wheel_frame(WHEEL_STEP) + 2 * int(is_honking())
	)
	var bed_up: bool = driving and _beat(4, BOUNCE_FPS * 2.0) == 2
	_bed.position = (
		Vector2(BED_FRONT - bed_length(), CHASSIS_TOP - (1.0 if bed_up else 0.0)) * SIZE
	)
	_bed.frame = bed_picture() * _bed.hframes + _bed_column_now()
	_puff.frame = int(is_turbo()) * PixelArt.PUFF_FRAMES + _beat(PixelArt.PUFF_FRAMES, PUFF_FPS)


## The column of the bed's sheet for now.
func _bed_column_now() -> int:
	if state == State.TIP:
		var share: float = minf(1.0, _tip / rules.tip_seconds)
		var step: int = roundi(sin(share * PI) * PixelArt.TIP_PICTURES)
		if step > 0:
			var loaded: bool = not _carried.is_empty()
			return PixelArt.HEAP_STEPS + step + (0 if loaded else PixelArt.TIP_PICTURES)
	if bed() <= 0:
		return 0
	return mini(PixelArt.HEAP_STEPS, ceili(float(carried()) / bed() * PixelArt.HEAP_STEPS))
