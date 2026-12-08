class_name Smasher
extends Gremlin
## A raccoon smasher (teal) with a tool: walks up to the mountain, winds up, leaps, bonks things loose and
## hops back, all on its own. Better tools swing faster and knock more loose.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## The tool landed here.
signal hit(at: Vector2)
## The hit was a mega hit (right after `hit`).
signal mega_hit(at: Vector2)

enum State { WALK, WINDUP, LEAP, BACK }

const TEAL: Color = Color("#38f2c8")
## Where the gremlin is, seen from the cell it hits, when the tool lands.
const HIT_FROM: Vector2 = Vector2(-48, 34)
## A mega hit takes things from this many rows, from the one aimed at upwards.
const MEGA_ROWS: int = 3
## How far behind the front of a row it looks for something to hit, past heavy things it cannot
## break. Kept short: every gremlin asks this every frame.
const PAST_HEAVY: int = 8
## A raccoon strikes in the last part of the leap, shows the hit (sparks flying, the drill
## shaking) for the first part of the hop back, then rests.
const STRIKE_FROM: float = 0.8
const HIT_UNTIL: float = 0.5
## With nothing to hit in reach it looks again this often (seconds): looking every frame cost a late
## crew more than all its walking (spec 07 §4).
const LOOK_AGAIN: float = 0.25

## The column of the foot of each mountain (`stand_x`), by grid, strength and level, with the
## grid's `changes` it was worked out at (x: changes, y: column). Every walking smasher asks every
## frame.
static var _feet: Dictionary[int, Vector2i] = {}

var mountain: Mountain
var rules: CrewRules
var state: State = State.WALK
## The cell aimed at.
var target: Vector2i = Mountain.NONE
## How much further back than `stand_off` it waits, so that a big crew does not stand in one spot.
var spread: float = 0.0
## Seconds it has stood at its spot finding nothing to hit (spec 06 §7: then it moves on).
var idle_for: float = 0.0

var _clock: float = 0.0
var _from: Vector2
var _to: Vector2
var _drawn_tool: int = 0
## The hit being swung is a mega hit.
var _mega: bool = false
var _look_left: float = 0.0


func _init(
	new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades, new_tint: Color = TEAL
) -> void:
	super(new_tint, new_gear)
	mountain = new_mountain
	rules = new_rules


## The thing to hit in this row: the first one from the front that it can take, or NONE when there
## is none. Unless `strong`, it passes heavy things by and takes the first thing behind them that
## can be reached (from above), at most `PAST_HEAVY` columns behind the front.
static func cell_in_row(grid: MountainGrid, row: int, strong: bool = false) -> Vector2i:
	var face: int = grid.face(row)
	for column: int in range(face, mini(face + PAST_HEAVY + 1, grid.rules.columns)):
		var at: Vector2i = Vector2i(column, row)
		if grid.can_take(at, strong):
			return at
	return Mountain.NONE


## Where it stands between two hits: just in front of the foot of the mountain, or of its level's
## face in the pit (but not past the shaft's far wall).
func stand_x() -> float:
	var grid: MountainGrid = mountain.grid
	var key: int = (grid.get_instance_id() * 2 + int(is_strong())) * 64 + level
	if _feet.get(key, Vector2i(-1, 0)).x != grid.changes:
		# Heavy things it cannot break may lie at the foot: it stands at the first thing it can take.
		var front: Vector2i = cell_in_row(grid, floor_row(), is_strong())
		var face: int = grid.face(floor_row()) if front == Mountain.NONE else front.x
		_feet[key] = Vector2i(grid.changes, face)
	var column: int = _feet[key].y
	var foot: float = grid.rules.face_x + column * grid.rules.cell
	var x: float = foot - rules.stand_off - spread - _stand_back()
	return x if pit == null else maxf(x, pit.left_edge(level) + spread * 0.25)


## The row of the floor of the level it stands on: it aims at the rows from there up.
func floor_row() -> int:
	return 0 if pit == null else pit.level_row(level)


## True when it can break heavy things: with the drill.
func is_strong() -> bool:
	return gear.tool_level() >= rules.heavy_tool_level


## A raccoon with the tool it holds: each tool has its own pictures.
func _pixel_kind() -> int:
	return (
		PixelArt.Kind.SMASHER
		+ clampi(_drawn_tool, 0, PixelArt.Kind.SMASHER_DRILL - PixelArt.Kind.SMASHER)
	)


## Winding up, the hit with its sparks, the rest after it; walking and standing as every raccoon.
func _job_frame() -> Vector2i:
	var work: int = -1
	match state:
		State.WINDUP:
			work = PixelArt.WORK_WIND_UP
		State.LEAP:
			var share: float = _clock / (rules.leap_seconds * _pace())
			work = PixelArt.WORK_HIT if share >= STRIKE_FROM else PixelArt.WORK_WIND_UP
		State.BACK:
			var back: float = _clock / (rules.back_seconds * _pace())
			work = PixelArt.WORK_HIT + _beat(2) if back < HIT_UNTIL else PixelArt.WORK_REST
	return Vector2i(PixelArt.Anim.WORK if work >= 0 else -1, maxi(work, 0))


## The tool level it holds right now (0: the first little mallet).
func tool_level() -> int:
	return _drawn_tool


func _act(delta: float) -> void:
	_clock += delta
	hop = 0.0
	var pace: float = _pace()
	match state:
		State.WALK:
			_walk(delta)
		State.WINDUP:
			var windup: float = rules.windup_seconds * pace
			if _clock >= windup:
				_leap()
		State.LEAP:
			var share: float = minf(1.0, _clock / (rules.leap_seconds * pace))
			position = _from.lerp(_to, share)
			position.y -= sin(share * PI) * 75.0
			if share >= 1.0:
				_strike()
		State.BACK:
			var share: float = minf(1.0, _clock / (rules.back_seconds * pace))
			position = _from.lerp(Vector2(stand_x(), floor_y), share)
			position.y -= sin(share * PI) * 95.0
			if share >= 1.0:
				_enter(State.WALK)


## A bonk interrupts whatever it was doing, so it walks up again.
func _got_up() -> void:
	_enter(State.WALK)


func _check_gear() -> void:
	_drawn_tool = gear.tool_level()


func _walk(delta: float) -> void:
	# Sent to another level: first along this one to the shaft and up or down a ladder.
	if not _travel(goal, delta):
		idle_for = 0.0
		return
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if not _step_towards(stand_x(), rules.walk_speed * _walk_factor(), delta):
		idle_for = 0.0
		return
	_look_left -= delta
	if _look_left > 0.0:
		idle_for += delta
		return
	target = _find_target()
	if target == Mountain.NONE:
		# Nothing to hit here: the guide sends it where there is something (`Foreman.move_idle`).
		idle_for += delta
		_look_left = LOOK_AGAIN
		return
	idle_for = 0.0
	_enter(State.WINDUP)


## Something to hit in a row it reaches: a random one first, then the others from there up.
func _find_target() -> Vector2i:
	var first: int = randi() % rules.reach_rows
	for i: int in rules.reach_rows:
		var row: int = floor_row() + (first + i) % rules.reach_rows
		var cell: Vector2i = cell_in_row(mountain.grid, row, is_strong())
		if cell != Mountain.NONE:
			return cell
	return Mountain.NONE


func _leap() -> void:
	_enter(State.LEAP)
	_from = position
	_to = mountain.grid.centre(target) + _hit_from()


## The tool lands: what is at the front of that row now comes loose. A mega hit knocks loose
## several times as much, from the rows around it too, so a chunk comes down.
func _strike() -> void:
	var at: Vector2 = mountain.grid.centre(target)
	var planned: Vector2i = _plan_hit()
	var mega: bool = _mega
	var rows: int = mountain.grid.rules.rows
	for i: int in planned.x:
		var row: int = clampi(target.y + i % planned.y, floor_row(), rows - 1)
		var cell: Vector2i = cell_in_row(mountain.grid, row, is_strong())
		if cell == Mountain.NONE:
			continue
		var kind: ThingKind = ThingLook.kind_of(mountain.grid, mountain.grid.id_at(cell))
		var flyer: MeshInstance2D = mountain.copy_of(cell)
		if mountain.remove(cell):
			knocked.emit(kind, flyer)
		else:
			flyer.free()
	hit.emit(at)
	if mega:
		mega_hit.emit(at)
	_enter(State.BACK)
	_from = position


## How many things this hit knocks loose (x) and from how many rows, the aimed one upwards (y).
## A mega hit knocks loose several times as much, from `MEGA_ROWS` rows.
func _plan_hit() -> Vector2i:
	var count: int = gear.things_per_hit(rules.things_per_hit)
	_mega = randf() < gear.mega_chance()
	if _mega:
		return Vector2i(count * gear.tree.rules.mega_hit_times, MEGA_ROWS)
	return Vector2i(count, 1)


## A swing takes this many times as long as the bare numbers say.
func _pace() -> float:
	return gear.tool_time_factor()


## It walks this many times as fast as a gremlin.
func _walk_factor() -> float:
	return 1.0


func _travel_speed() -> float:
	return rules.walk_speed * _walk_factor()


## Where it is, seen from the cell it hits, when the tool lands.
func _hit_from() -> Vector2:
	return HIT_FROM


## How much further back than a smasher it stands.
func _stand_back() -> float:
	return 0.0


func _enter(next: State) -> void:
	state = next
	_clock = 0.0
