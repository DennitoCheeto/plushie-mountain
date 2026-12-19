class_name Smasher
extends Carrier
## A raccoon smasher (teal) with a tool: walks up to the mountain, winds up, leaps, bonks things loose and
## hops back, all on its own. Better tools swing faster and knock more loose. When the pile at its face
## is big it helps carry (spec 08b §4): one after the other takes a part of a hauler's load, a little
## slower. When the pile is full (spec 07 §5), it breaks the big things it reaches, else it carries too.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## The tool landed here.
signal hit(at: Vector2)
## The hit was a mega hit (right after `hit`).
signal mega_hit(at: Vector2)

enum State { WALK, WINDUP, LEAP, BACK, CARRY }

const TEAL: Color = Color("#38f2c8")
## Where the gremlin is, seen from the cell it hits, when the tool lands.
const HIT_FROM: Vector2 = Vector2(-48, 34)
## A mega hit takes things from this many rows, from the one aimed at upwards.
const MEGA_ROWS: int = 3
## How far behind the front of a row it looks for something it can reach. Kept short: every
## gremlin asks this every frame.
const SEARCH: int = 8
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
var state: State = State.WALK
## The cell aimed at.
var target: Vector2i = Mountain.NONE
## How much further back than `stand_off` it waits, so that a big crew does not stand in one spot.
var spread: float = 0.0
## Seconds it has stood at its spot finding nothing to hit (spec 06 §7: then it moves on).
var idle_for: float = 0.0
## The hit being swung is at a big thing at a full face: it knocks loose only that.
var big_only: bool = false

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


## The thing to hit in this row: the first one from the front that can be reached, at most
## `SEARCH` columns behind the front, or NONE when there is none. A big (heavy) thing there is hit
## too: it cracks, and breaks in the end (spec 07 §6), so it never blocks the face for long.
static func cell_in_row(grid: MountainGrid, row: int) -> Vector2i:
	var face: int = grid.face(row)
	for column: int in range(face, mini(face + SEARCH + 1, grid.rules.columns)):
		var at: Vector2i = Vector2i(column, row)
		if grid.is_reachable(at):
			return at
	return Mountain.NONE


## The first big (heavy) thing in this row it can reach, at most `SEARCH` columns behind the
## front, or NONE.
static func big_in_row(grid: MountainGrid, row: int) -> Vector2i:
	var face: int = grid.face(row)
	for column: int in range(face, mini(face + SEARCH + 1, grid.rules.columns)):
		var at: Vector2i = Vector2i(column, row)
		if grid.is_reachable(at) and grid.is_heavy(grid.id_at(at)):
			return at
	return Mountain.NONE


## How many loose things a face's pile holds at most (spec 07 §5): the data's number, more for
## every thing a hauler carries more than at the start (baskets, carts and the like), but never more
## than its share of what all the open levels' piles may hold together (spec 08 §4).
static func pile_limit_of(crew: CrewRules, crew_gear: Upgrades) -> int:
	var first_load: int = crew.carry + crew_gear.rules.cart_holds(0)
	var more: int = maxi(0, crew_gear.carry(crew.carry) - first_load)
	var share: int = floori(float(crew.piles_most) / Pit.levels_of(crew_gear))
	return mini(crew.pile_limit + crew.pile_per_carry * more, share)


## How many more things the face of its level takes before its pile is full; a big number without
## `debris` (it then never carries).
func pile_room() -> int:
	if debris == null:
		return 1 << 30
	return pile_limit_of(rules, gear) - debris.loose_on(level)


## True while the pile at its face is full.
func is_face_full() -> bool:
	return pile_room() <= 0


## True while the pile at its face is so big that it helps carry (spec 08b §4).
func is_pile_big() -> bool:
	if debris == null:
		return false
	return debris.loose_on(level) >= pile_limit_of(rules, gear) * rules.help_from


## How many things it carries at once: half a hauler's load (spec 08b §4).
func capacity() -> int:
	return gear.carry(rules.carry, rules.helper_load)


## Where it stands between two hits: just in front of the foot of the mountain, or of its level's
## face in the pit (but not past the shaft's far wall).
func stand_x() -> float:
	var x: float = foot_x(mountain.grid, level) - rules.stand_off - spread - _stand_back()
	return x if pit == null else maxf(x, pit.left_edge(level) + spread * 0.25)


## Where the foot of the mountain, or of the face on this level of the pit, is.
static func foot_x(grid: MountainGrid, on_level: int) -> float:
	var key: int = grid.get_instance_id() * 64 + on_level
	if _feet.get(key, Vector2i(-1, 0)).x != grid.changes:
		# It stands at the first thing it can reach.
		var row: int = row_of(on_level)
		var front: Vector2i = cell_in_row(grid, row)
		var face: int = grid.face(row) if front == Mountain.NONE else front.x
		_feet[key] = Vector2i(grid.changes, face)
	return grid.rules.face_x + _feet[key].y * grid.rules.cell


## The row of this level's floor.
static func row_of(on_level: int) -> int:
	return 0 if pit == null else pit.level_row(on_level)


## The row of the floor of the level it stands on: it aims at the rows from there up.
func floor_row() -> int:
	return row_of(level)


## Cracks one of its hits leaves in a big (heavy) thing: more with every better tool.
func crack_power() -> int:
	var cracks: PackedInt32Array = rules.tool_cracks
	if cracks.is_empty():
		return 1
	return cracks[clampi(gear.tool_level(), 0, cracks.size() - 1)]


## A raccoon with the tool it holds: each tool has its own pictures.
func _pixel_kind() -> int:
	return (
		PixelArt.Kind.SMASHER
		+ clampi(_drawn_tool, 0, PixelArt.Kind.SMASHER_DRILL - PixelArt.Kind.SMASHER)
	)


## Winding up, the hit with its sparks, the rest after it; setting a carried load down; walking and
## standing as every raccoon.
func _job_frame() -> Vector2i:
	var work: int = -1
	match state:
		State.CARRY:
			if is_dropping():
				var anim: PixelArt.Anim = PixelArt.Anim.SET if _setting else PixelArt.Anim.DROP
				return Vector2i(anim, int(_drop_left < DROP_SECONDS / 2.0))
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
		State.CARRY:
			position.y = move_toward(position.y, floor_y, 600.0 * delta)
			_carry_on(delta)
	_hold_load()


## Carrying at a big pile: one load, then back to its spot to look again. With nothing left to
## fetch it goes back at once.
func _carry_on(delta: float) -> void:
	var doing: Haul = _haul(delta)
	if doing == Haul.NONE:
		debris.release(get_instance_id())
		_enter(State.WALK)
	elif doing == Haul.HOME and carried() == 0 and not is_dropping():
		_enter(State.WALK)


## A bonk interrupts whatever it was doing, so it walks up again.
func _got_up() -> void:
	_enter(State.WALK)


func _check_gear() -> void:
	_drawn_tool = gear.tool_level()
	# From far away a raccoon is only a dot.
	_load.visible = look != Look.FAR


func _walk(delta: float) -> void:
	# Loaded (a game saved while it carried): it takes the load away first.
	if carried() > 0:
		_enter(State.CARRY)
		return
	# Sent to another level: first along this one to the shaft and up or down a ladder.
	if not _travel(goal, delta):
		idle_for = 0.0
		return
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	var pace: float = maxf(rules.walk_speed * _walk_factor(), _haul_speed())
	if not _step_towards(stand_x(), pace, delta):
		idle_for = 0.0
		return
	_look_left -= delta
	if _look_left > 0.0:
		idle_for += delta
		return
	if _sees_to_pile():
		return
	big_only = false
	target = _find_target()
	if target == Mountain.NONE:
		# Nothing to hit here: the guide sends it where there is something (`Foreman.move_idle`).
		idle_for += delta
		_look_left = LOOK_AGAIN
		return
	idle_for = 0.0
	_enter(State.WINDUP)


## The pile at its face comes first: a full one stops it, a big one it may help to carry (spec 08b §4).
## True when it does that instead of hitting the mountain.
func _sees_to_pile() -> bool:
	if is_face_full():
		_at_full_face()
		return true
	return is_pile_big() and is_way_free() and _helps_carry()


## The pile at its face is full: a big thing in reach first, else a load to carry, else it waits.
func _at_full_face() -> void:
	target = _find_big()
	if target != Mountain.NONE:
		big_only = true
		idle_for = 0.0
		_enter(State.WINDUP)
		return
	if not is_way_free():
		# More loads would only wait at the belt or the lift: it digs on as soon as there is room here.
		# Not idle: on another level it would wait just the same (`Foreman.move_idle`).
		idle_for = 0.0
		_look_left = LOOK_AGAIN
		return
	if not _helps_carry():
		# Another one just left to carry, or every thing lying here is claimed: there is room soon.
		_look_left = LOOK_AGAIN


## It leaves its face to carry a load, if something lies there for it and it is its turn
## (`CrewRules.helper_seconds`).
func _helps_carry() -> bool:
	if debris.claim(get_instance_id(), level) == null:
		return false
	idle_for = 0.0
	if not debris.lets_help(level, rules.helper_seconds):
		debris.release(get_instance_id())
		return false
	_enter(State.CARRY)
	return true


## A big (heavy) thing in a row it reaches, or NONE.
func _find_big() -> Vector2i:
	for i: int in rules.reach_rows:
		var cell: Vector2i = big_in_row(mountain.grid, floor_row() + i)
		if cell != Mountain.NONE:
			return cell
	return Mountain.NONE


## Something to hit in a row it reaches: a cracked big thing first (the crew finishes what it
## started), else a random row first, then the others from there up.
func _find_target() -> Vector2i:
	var grid: MountainGrid = mountain.grid
	if not grid.cracks.is_empty():
		for i: int in rules.reach_rows:
			var front: Vector2i = cell_in_row(grid, floor_row() + i)
			if front != Mountain.NONE and grid.cracks.has(grid.id_at(front)):
				return front
	var first: int = randi() % rules.reach_rows
	for i: int in rules.reach_rows:
		var row: int = floor_row() + (first + i) % rules.reach_rows
		var cell: Vector2i = cell_in_row(mountain.grid, row)
		if cell != Mountain.NONE:
			return cell
	return Mountain.NONE


func _leap() -> void:
	_enter(State.LEAP)
	_from = position
	_to = mountain.grid.centre(target) + _hit_from()


## The tool lands: what is at the front of that row now comes loose. A mega hit knocks loose
## several times as much, from the rows around it too, so a chunk comes down. A big (heavy) thing
## it meets cracks instead (once per hit); when that breaks it, it comes loose as normal junk.
func _strike() -> void:
	var grid: MountainGrid = mountain.grid
	var at: Vector2 = grid.centre(target)
	var planned: Vector2i = _plan_hit()
	var mega: bool = _mega
	var rows: int = grid.rules.rows
	# Never more than the pile at its face still takes; a big thing at a full face still breaks.
	var most: int = 1 if big_only else mini(planned.x, maxi(0, pile_room()))
	var cracked: Dictionary[int, bool] = {}
	for i: int in most:
		var row: int = clampi(target.y + i % planned.y, floor_row(), rows - 1)
		var cell: Vector2i = cell_in_row(grid, row)
		if big_only:
			cell = target if grid.is_reachable(target) else Mountain.NONE
		if cell == Mountain.NONE:
			continue
		var id: int = grid.id_at(cell)
		if grid.is_heavy(id):
			if cracked.has(id) or not mountain.crack(cell, crack_power()):
				cracked[id] = true
				continue
		var kind: ThingKind = ThingLook.kind_of(grid, id)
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
	var count: float = gear.things_per_hit(rules.things_per_hit)
	_mega = randf() < gear.mega_chance()
	if _mega:
		return Vector2i(roll(count * gear.tree.rules.mega_hit_times), MEGA_ROWS)
	return Vector2i(roll(count), 1)


## A whole number of things that is `count` on average: 1.3 is mostly one, three times in ten two.
static func roll(count: float) -> int:
	return floori(count) + int(randf() < count - floorf(count))


## A swing takes this many times as long as the bare numbers say.
func _pace() -> float:
	return gear.tool_time_factor()


## It walks this many times as fast as a gremlin.
func _walk_factor() -> float:
	return 1.0


func _travel_speed() -> float:
	return _haul_speed() if state == State.CARRY else rules.walk_speed * _walk_factor()


## It only helps near its face: never past a full belt all the way home, that takes minutes.
func _goes_past() -> bool:
	return false


## Carrying, it walks `smasher_carry_pace` times as fast as a hauler (and as its build allows).
func _haul_speed() -> float:
	return super() * _walk_factor() * rules.smasher_carry_pace


## Where it is, seen from the cell it hits, when the tool lands.
func _hit_from() -> Vector2:
	return HIT_FROM


## How much further back than a smasher it stands.
func _stand_back() -> float:
	return 0.0


func _enter(next: State) -> void:
	state = next
	_clock = 0.0
