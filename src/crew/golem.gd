class_name Golem
extends Carrier
## A junk golem, built by the factory out of trash: a green junk robot with tyre shoulders, a boiler
## belly, a bucket head with glowing eyes and a smoking chimney. It jumps down the shaft to the level
## with the most work (`Foreman.spread_golems`) and stomps there: one leg up, slam, a ring of dust, and
## a piece of the wall as tall as itself comes down, every big thing in it cracked (spec 08 §4). When
## the pile is full it stamps that into bundles instead, and with nothing left to pack it carries a
## bundle away itself, so it never just stands there. Things coming down never bonk it.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## A stomp landed: the piece of the wall around `at` shook, out to this radius.
signal stomped(at: Vector2, radius: float)
## A stomp on the pile made a bundle of it, here.
signal packed(at: Vector2)
## It came down from a jump in the shaft, here; the ground shakes out to this radius.
signal landed(at: Vector2, radius: float)
## A foot came down while walking, here.
signal stepped(at: Vector2)

## WALK: on its way to its next job; the others: at it.
enum State { WALK, STOMP, PACK, CARRY }
enum Job { NONE, STOMP, PACK, CARRY }

const GREEN: Color = Color("#6be36b")
## How high it lifts itself before a stomp (its leg goes up in the picture as well).
const LIFT: float = 12.0
## It walks again when the mountain has receded this far from where it stands.
const KEEP_UP: float = 40.0
## How high it hops with each heavy step.
const STEP_HOP: float = 4.0
## Its stride: one step of each barrel leg.
const GOLEM_STRIDE: float = 60.0
## Further than this from where it goes, and with nothing to carry, it bounds: leaps this high, each
## this many seconds long, and the ground shakes at every landing.
const LONG_WAY: float = 500.0
const BOUND_HIGH: float = 90.0
const BOUND_SECONDS: float = 0.45
## It stays this long on a level it came to, as long as it finds something to do there: the way to the
## next one is far.
const STAYS_SECONDS: float = 60.0
## Seconds after a slam: the slam with a small dust ring, then the ring spreading (even if it
## has to take a step meanwhile).
const SLAM_SECONDS: float = 0.15
const RING_SECONDS: float = 0.35
## The share of a stomp's time it stands before the leg goes up for the next one.
const STAND_UNTIL: float = 0.3
## The chimney puffs this many pictures a second.
const SMOKE_FPS: float = 5.0
## In the shaft it falls this fast (units per second squared), after jumping this high over the edge.
const JUMP_GRAVITY: float = 2200.0
const JUMP_OVER: float = 60.0
## How wide the ground shakes where it lands.
const LANDING: float = 130.0
## With nothing to do it looks again this often, in seconds.
const LOOK_AGAIN: float = 0.25
## It stomps while the pile has room for this share of the piece; with less, it packs first.
const ROOM_SHARE: float = 0.5
## A bundle holds at least this share of a hauler's load.
const BUNDLE_SHARE: float = 0.5
## How high over its feet it holds a bundle: before its belly.
const BUNDLE_AT: float = 76.0

var mountain: Mountain
var state: State = State.WALK
## What it is on its way to do, or doing.
var job: Job = Job.NONE
## How much further back than the others it stands, so that a crowd of golems spreads out.
var spread: float = 0.0

## Seconds since it came to its level, and how long it has found nothing to do there. A new one may go
## anywhere at once.
var _here_for: float = INF
var _idle_for: float = 0.0
## True while it bounds.
var _bounding: bool = false
var _clock: float = 0.0
## Stamps it gave the bundle it is making.
var _stamps: int = 0
var _look_left: float = 0.0
## Where it packs next.
var _pack_x: float = 0.0
## Seconds since the last slam.
var _since_slam: float = INF
## True while it is in the air in the shaft, and how fast it falls (up is negative).
var _jumping: bool = false
var _fall: float = 0.0
var _smoke: Sprite2D
var _shut_eyes: Sprite2D


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(GREEN, new_gear)
	mountain = new_mountain
	rules = new_rules
	wears_helmet = false
	size = rules.golem_scale


## Where it stomps: in front of the foot of the mountain, or of its level's face.
func stand_x() -> float:
	var grid: MountainGrid = mountain.grid
	var foot: float = grid.rules.face_x + grid.face(floor_row()) * grid.rules.cell
	var x: float = foot - rules.stand_off - spread
	return x if pit == null else maxf(x, pit.left_edge(level) + spread * 0.25)


## The row of the floor of the level it stands on.
func floor_row() -> int:
	return 0 if pit == null else pit.level_row(level)


## The piece of the wall its next stomp brings down.
func piece() -> Array[Vector2i]:
	return _piece_on(floor_row())


func _piece_on(row: int) -> Array[Vector2i]:
	return mountain.wall_piece(row, rules.stomp_rows, columns())


## How many columns deep a stomp reaches into the wall.
func columns() -> int:
	return ceili(rules.stomp_columns * gear.stomp_factor())


## The middle of the piece of the wall a stomp brings down.
func stomp_centre() -> Vector2:
	return _box(piece()).get_center()


## How far around `stomp_centre` that piece reaches.
func radius() -> float:
	return _box(piece()).size.length() / 2.0


## The world the cells cover.
func _box(cells: Array[Vector2i]) -> Rect2:
	var grid: MountainGrid = mountain.grid
	if cells.is_empty():
		return Rect2(position, Vector2.ZERO)
	var box: Rect2 = Rect2(grid.centre(cells[0]), Vector2.ZERO)
	for at: Vector2i in cells:
		box = box.expand(grid.centre(at))
	return box.grow(grid.rules.cell / 2.0)


## The most things one stomp brings down.
func most() -> int:
	return most_for(rules, gear)


static func most_for(crew_rules: CrewRules, crew_gear: Upgrades) -> int:
	return roundi(crew_rules.stomp_rows * crew_rules.stomp_columns * crew_gear.stomp_factor())


## How many more things the pile on its level takes (spec 07 §5).
func pile_room() -> int:
	return _room_on(level)


func _room_on(on: int) -> int:
	if debris == null:
		return most()
	return Smasher.pile_limit_of(rules, gear) - debris.loose_on(on)


## True when a stomp here does something: a big thing in its piece of the wall to crack, or room in
## the pile for something from it.
func has_work() -> bool:
	var cells: Array[Vector2i] = piece()
	return not cells.is_empty() and (pile_room() > 0 or _has_big(cells))


func _has_big(cells: Array[Vector2i]) -> bool:
	var grid: MountainGrid = mountain.grid
	return cells.any(func(at: Vector2i) -> bool: return grid.is_heavy(grid.id_at(at)))


## How much a golem finds to do on this level: what a stomp would bring down there, and what lies
## there to be packed.
func work_on(on: int) -> float:
	var cells: int = _piece_on(0 if pit == null else pit.level_row(on)).size()
	var loose: int = 0 if debris == null else debris.unpacked_on(on)
	return float(clampi(_room_on(on), 0, mini(cells, most())) + loose)


## True while the foreman may send it to another level: it carries nothing, and it has been here for a
## while or finds nothing to do.
func can_move() -> bool:
	if level != goal or _jumping or state == State.CARRY or carried() > 0:
		return false
	return _here_for >= STAYS_SECONDS or _idle_for > 2.0 * LOOK_AGAIN


## Things never bonk a golem.
func can_be_bonked() -> bool:
	return false


## True while it is in the air in the shaft.
func is_jumping() -> bool:
	return _jumping


## True while its eyes are shut (a blink).
func eyes_shut() -> bool:
	return _shut_eyes != null and _shut_eyes.visible


## The chimney smoke's picture now (0 to `PixelArt.GOLEM_SMOKE_FRAMES` - 1).
func smoke_frame() -> int:
	return _smoke.frame - PixelArt.golem_sheet.extra(0)


func _act(delta: float) -> void:
	_clock += delta
	_since_slam += delta
	_here_for += delta
	_bounding = false
	match state:
		State.WALK:
			_walk(delta)
		State.STOMP, State.PACK:
			_stomp_cycle()
		State.CARRY:
			if not _jumping:
				position.y = move_toward(position.y, floor_y, 600.0 * delta)
			var doing: Haul = _haul(delta)
			var done: bool = doing == Haul.HOME and carried() == 0 and not is_dropping()
			if doing == Haul.NONE or done:
				_look_for_work()


## The whole way to its level, then to where its next job is.
func _walk(delta: float) -> void:
	if carried() > 0:
		# A game saved while it carried: it takes that away first.
		_enter(State.CARRY)
		return
	if not _travel(goal, delta):
		job = Job.NONE
		return
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	_look_left -= delta
	if job == Job.NONE and _look_left <= 0.0:
		_look_left = LOOK_AGAIN
		job = _find_job()
	_idle_for = _idle_for + delta if job == Job.NONE else 0.0
	if job == Job.CARRY:
		_enter(State.CARRY)
	elif job == Job.PACK:
		if _step_towards(_pack_x, _haul_speed(), delta):
			_enter(State.PACK)
	elif _step_towards(stand_x(), _haul_speed(), delta) and job == Job.STOMP:
		_enter(State.STOMP)


## Breaking the wall comes first while the pile has room for a good part of it, and whenever a big
## thing is in it; then packing the pile; then a small stomp; last, carrying a bundle away itself.
func _find_job() -> Job:
	var cells: Array[Vector2i] = piece()
	var room: int = pile_room() if not cells.is_empty() else 0
	if room >= most() * ROOM_SHARE or _has_big(cells):
		return Job.STOMP
	if debris == null:
		return Job.NONE
	_pack_x = debris.pack_spot(level, rules.pack_reach, _least_bundle())
	if not is_nan(_pack_x):
		return Job.PACK
	if room > 0:
		return Job.STOMP
	return Job.CARRY if _claim() != null else Job.NONE


func _look_for_work() -> void:
	if debris != null:
		debris.release(get_instance_id())
	job = Job.NONE
	_look_left = 0.0
	_enter(State.WALK)


## It stands a moment after a slam, lifts a leg and itself slowly, then slams down: the stomp. On the
## pile it goes the same way.
func _stomp_cycle() -> void:
	if level != goal or (state == State.STOMP and absf(position.x - stand_x()) > KEEP_UP):
		_look_for_work()
		hop = 0.0
		return
	var share: float = _stomp_share()
	var rise: float = clampf((share - STAND_UNTIL) / (0.85 - STAND_UNTIL), 0.0, 1.0)
	hop = LIFT * sin(rise * PI * 0.5) if share < 0.85 else LIFT * (1.0 - share) / 0.15
	if share < 1.0:
		return
	hop = 0.0
	if state == State.PACK and _stamps < rules.pack_stamps - 1:
		_stamps += 1
		_clock = 0.0
		_since_slam = 0.0
		return
	if state == State.PACK:
		_pack()
	elif has_work():
		_stomp()
	_look_for_work()


## How far it is with the stomp it is at (0..1). On the pile several stamps make one bundle, quicker
## with packing upgrades.
func _stomp_share() -> float:
	var seconds: float = rules.stomp_seconds
	if state == State.PACK:
		seconds = rules.pack_seconds * gear.tree.factor(&"pack") / rules.pack_stamps
	return minf(1.0, _clock / seconds)


## Every big thing in the piece of the wall cracks (those that break are junk now); then it comes
## down, as much of it as the pile still takes. The sides left standing are steep, so more slides after.
func _stomp() -> void:
	_since_slam = 0.0
	var cells: Array[Vector2i] = piece()
	var box: Rect2 = _box(cells)
	stomped.emit(box.get_center(), box.size.length() / 2.0)
	for at: Vector2i in cells:
		if mountain.grid.is_heavy(mountain.grid.id_at(at)):
			mountain.crack(at, rules.stomp_cracks)
	mountain.break_down(cells, mini(most(), pile_room()), _let_go)


## A whole wall would knock out everyone standing there: what it brings down never bonks.
func _let_go(kind: ThingKind, flyer: MeshInstance2D) -> void:
	flyer.set_meta(Bonks.SPENT, true)
	knocked.emit(kind, flyer)


## The pile under its foot becomes a bundle: one hauler's load.
func _pack() -> void:
	if debris.pack(level, position.x, rules.pack_reach, _load_size(), _least_bundle()) > 0:
		_since_slam = 0.0
		packed.emit(Vector2(position.x, floor_y))


## What a hauler takes in one go now.
func _load_size() -> int:
	return gear.carry(rules.carry)


func _least_bundle() -> int:
	return maxi(1, ceili(_load_size() * BUNDLE_SHARE))


## It only carries what it packed: one bundle.
func _claim() -> MeshInstance2D:
	return debris.claim(get_instance_id(), goal, true) if carried() == 0 else null


func _haul_speed() -> float:
	return super() * rules.golem_walk_factor


func _travel_speed() -> float:
	return _haul_speed()


## True while it bounds along.
func is_bounding() -> bool:
	return _bounding


## A long way with nothing to carry it bounds instead of walking.
func _step_towards(x: float, speed: float, delta: float) -> bool:
	_bounding = carried() == 0 and not leaving and absf(position.x - x) > LONG_WAY
	var pace: float = speed * rules.golem_bound_factor if _bounding else speed
	return super(x, pace, delta)


func _stride_on(moved: float, speed: float) -> void:
	if not _bounding:
		super(moved, speed)
		return
	# One leap is half a stride: it comes down on the other foot.
	var before: int = floori(_strides * 2.0)
	_reach = speed * BOUND_SECONDS * 2.0
	_strides += moved / _reach
	var halves: float = _strides * 2.0
	if floori(halves) != before:
		_footfall()
	hop = sin((halves - floorf(halves)) * PI) * BOUND_HIGH


## Too heavy for a ladder, too big for the lift: it jumps down the shaft and lands so that the ground
## shakes; up it goes in one leap as well (spec 08 §4). True once it stands on level `to`.
func _travel(to: int, delta: float) -> bool:
	if pit == null or (level == to and not _jumping):
		return true
	var goal_y: float = floor_of(to)
	if not _jumping:
		if not _step_towards((pit.shaft_left() + pit.shaft_right()) / 2.0, _haul_speed(), delta):
			return false
		_jumping = true
		_fall = -sqrt(2.0 * JUMP_GRAVITY * (maxf(0.0, position.y - goal_y) + JUMP_OVER))
	hop = 0.0
	position.y += _fall * delta + 0.5 * JUMP_GRAVITY * delta * delta
	_fall += JUMP_GRAVITY * delta
	if _fall <= 0.0 or position.y < goal_y:
		return false
	_jumping = false
	level = to
	_here_for = 0.0
	floor_y = goal_y
	position.y = goal_y
	_since_slam = 0.0
	landed.emit(position, LANDING)
	return true


## What it carried when the game was saved was a bundle.
func carry_again(node: MeshInstance2D) -> void:
	super(node)
	_show_bundle()


func _enter(next: State) -> void:
	state = next
	_clock = 0.0
	_stamps = 0


func _check_gear() -> void:
	# From far away it is only a dot.
	_load.visible = look != Look.FAR


func _bundle_spot() -> Vector2:
	return Vector2(0.0, -BUNDLE_AT)


## The slam and its dust ring right after a stomp; at the mountain it stands, then lifts the leg
## for the next one; walking and standing as every worker.
func _job_frame() -> Vector2i:
	if _since_slam < SLAM_SECONDS:
		return Vector2i(PixelArt.Anim.WORK, PixelArt.WORK_HIT)
	if _since_slam < RING_SECONDS:
		return Vector2i(PixelArt.Anim.WORK, PixelArt.WORK_HIT + 1)
	if _jumping:
		return Vector2i(PixelArt.Anim.CHEER, 1)
	if state != State.STOMP and state != State.PACK:
		return Vector2i(-1, 0)
	var standing: bool = _stomp_share() < STAND_UNTIL
	return Vector2i(PixelArt.Anim.WORK, PixelArt.WORK_REST if standing else PixelArt.WORK_WIND_UP)


func _pixel_kind() -> int:
	return 0


func _sheet() -> PixelArt.Sheet:
	return PixelArt.golem_sheet


func _walk_hop() -> float:
	return STEP_HOP


func _stride() -> float:
	return GOLEM_STRIDE


func _can_leap() -> bool:
	return false


func _footfall() -> void:
	stepped.emit(position)


## The chimney smoke and the eyelids, laid over every picture.
func _dress_picture(rig_node: Node2D) -> void:
	_smoke = picture_of(PixelArt.golem_sheet)
	_smoke.frame = PixelArt.golem_sheet.extra(0)
	rig_node.add_child(_smoke)
	_shut_eyes = picture_of(PixelArt.golem_sheet)
	_shut_eyes.frame = PixelArt.golem_sheet.extra(PixelArt.GOLEM_SHUT_EYES)
	_shut_eyes.visible = false
	rig_node.add_child(_shut_eyes)


func _process(delta: float) -> void:
	super(delta)
	_load.position.y = -hop
	if _smoke == null:
		return
	_smoke.frame = PixelArt.golem_sheet.extra(_beat(PixelArt.GOLEM_SMOKE_FRAMES, SMOKE_FPS))
	_shut_eyes.visible = _blink > 0.0
