class_name Smasher
extends Gremlin
## A teal gremlin with a tool: walks up to the mountain, winds up, leaps, bonks things loose and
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
const WOOD: Color = Color("#c98d63")
const STEEL: Color = Color("#cfc8ff")
const SHINE: Color = Color.WHITE
## A mega hit takes things from this many rows, from the one aimed at upwards.
const MEGA_ROWS: int = 3
## How far behind the front of a row it looks for something to hit, past heavy things it cannot
## break. Kept short: every gremlin asks this every frame.
const PAST_HEAVY: int = 8
## A raccoon strikes in the last part of the leap, shows the hit (sparks flying, the drill
## shaking) for the first part of the hop back, then rests.
const STRIKE_FROM: float = 0.8
const HIT_UNTIL: float = 0.5

## The column of the foot of each mountain (`stand_x`), by grid and strength, with the grid's
## `changes` it was worked out at (x: changes, y: column). Every walking smasher asks every frame.
static var _feet: Dictionary[int, Vector2i] = {}

var mountain: Mountain
var rules: CrewRules
var state: State = State.WALK
## The cell aimed at.
var target: Vector2i = Mountain.NONE
## How much further back than `stand_off` it waits, so that a big crew does not stand in one spot.
var spread: float = 0.0

var _clock: float = 0.0
var _from: Vector2
var _to: Vector2
var _drawn_tool: int = 0
## The hit being swung is a mega hit.
var _mega: bool = false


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


## Where it stands between two hits: just in front of the foot of the mountain.
func stand_x() -> float:
	var grid: MountainGrid = mountain.grid
	var key: int = grid.get_instance_id() * 2 + int(is_strong())
	if _feet.get(key, Vector2i(-1, 0)).x != grid.changes:
		# Heavy things it cannot break may lie at the foot: it stands at the first thing it can take.
		var front: Vector2i = cell_in_row(grid, 0, is_strong())
		_feet[key] = Vector2i(grid.changes, grid.face(0) if front == Mountain.NONE else front.x)
	var column: int = _feet[key].y
	var foot: float = grid.rules.face_x + column * grid.rules.cell
	return foot - rules.stand_off - spread - _stand_back()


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
			squash = lerpf(squash, -0.28 * minf(1.0, _clock / windup), 0.5)
			if _clock >= windup:
				_leap()
		State.LEAP:
			var share: float = minf(1.0, _clock / (rules.leap_seconds * pace))
			position = _from.lerp(_to, share)
			position.y -= sin(share * PI) * 75.0
			tool_target = lerpf(-2.5, 0.75, pow(share, 4.0))
			tool_angle = tool_target
			if share >= 1.0:
				_strike()
		State.BACK:
			var share: float = minf(1.0, _clock / (rules.back_seconds * pace))
			position = _from.lerp(Vector2(stand_x(), floor_y), share)
			position.y -= sin(share * PI) * 95.0
			if share >= 1.0:
				kick(-5.0)
				_enter(State.WALK)


## A bonk interrupts whatever it was doing, so it walks up again.
func _got_up() -> void:
	_enter(State.WALK)


func _check_gear() -> void:
	if gear.tool_level() != _drawn_tool:
		_drawn_tool = gear.tool_level()
		_redraw_tool()
		flash = 0.6
		kick(6.0)


func _walk(delta: float) -> void:
	mood = Mood.HAPPY
	tool_target = TOOL_AT_EASE
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if not _step_towards(stand_x(), rules.walk_speed * _walk_factor(), delta):
		return
	target = cell_in_row(mountain.grid, randi() % rules.reach_rows, is_strong())
	if target == Mountain.NONE:
		return
	_enter(State.WINDUP)
	squash_held = true
	squash_speed = 0.0
	mood = Mood.ANGRY
	tool_target = -2.5


func _leap() -> void:
	_enter(State.LEAP)
	squash_held = false
	mood = Mood.SHOUT
	_from = position
	_to = mountain.grid.centre(target) + _hit_from()
	kick(6.5)


## The tool lands: what is at the front of that row now comes loose. A mega hit knocks loose
## several times as much, from the rows around it too, so a chunk comes down.
func _strike() -> void:
	var at: Vector2 = mountain.grid.centre(target)
	var planned: Vector2i = _plan_hit()
	var mega: bool = _mega
	var rows: int = mountain.grid.rules.rows
	for i: int in planned.x:
		var row: int = clampi(target.y + i % planned.y, 0, rows - 1)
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
	mood = Mood.HAPPY
	tool_target = 0.4
	flash = 0.35
	kick(-7.0)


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


## Where it is, seen from the cell it hits, when the tool lands.
func _hit_from() -> Vector2:
	return HIT_FROM


## How much further back than a smasher it stands.
func _stand_back() -> float:
	return 0.0


func _enter(next: State) -> void:
	state = next
	_clock = 0.0


## A little mallet, then a big mallet, a pickaxe and a drill.
func _tool_look() -> int:
	return _drawn_tool


func _draw_tool_shape(pen: Pen) -> void:
	match _drawn_tool:
		0:
			pen.round_box(Rect2(-6, -4, 44, 8), 4, WOOD)
			pen.round_box(Rect2(29, -20, 24, 40), 8, INK)
			pen.round_box(Rect2(32, -17, 18, 34), 6, STEEL)
			pen.round_box(Rect2(34, -15, 6, 28), 3, SHINE)
		1:
			pen.round_box(Rect2(-6, -5, 54, 10), 5, WOOD)
			pen.round_box(Rect2(36, -30, 34, 60), 10, INK)
			pen.round_box(Rect2(40, -26, 26, 52), 8, Color("#9fe8ff"))
			pen.round_box(Rect2(43, -23, 8, 44), 4, SHINE)
		2:
			pen.round_box(Rect2(-6, -5, 62, 10), 5, WOOD)
			var pick: PackedVector2Array = [
				Vector2(52, -4),
				Vector2(30, -40),
				Vector2(58, -12),
				Vector2(64, 0),
				Vector2(58, 12),
				Vector2(30, 40),
				Vector2(52, 4),
			]
			pen.polygon(pick, INK)
			pen.polygon(_shrunk(pick, Vector2(52, 0), 0.82), Color("#ffb3f0"))
		_:
			pen.round_box(Rect2(-6, -12, 34, 24), 8, INK)
			pen.round_box(Rect2(-3, -9, 28, 18), 6, Color("#ff7a59"))
			var bit: PackedVector2Array = [Vector2(26, -14), Vector2(78, 0), Vector2(26, 14)]
			pen.polygon(bit, INK)
			pen.polygon(_shrunk(bit, Vector2(40, 0), 0.8), STEEL)
			for groove: int in 3:
				var x: float = 34.0 + groove * 12.0
				var half: float = 11.0 * (1.0 - (x - 26.0) / 52.0)
				pen.line(Vector2(x, -half), Vector2(x + 7.0, half), INK, 2.5)


func _shrunk(points: PackedVector2Array, centre: Vector2, factor: float) -> PackedVector2Array:
	var smaller: PackedVector2Array = []
	for point: Vector2 in points:
		smaller.append(centre + (point - centre) * factor)
	return smaller
