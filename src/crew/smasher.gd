class_name Smasher
extends Gremlin
## A teal gremlin with a mallet: walks up to the mountain, winds up, leaps, bonks things loose and
## hops back, all on its own.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## The mallet landed here.
signal hit(at: Vector2)

enum State { WALK, WINDUP, LEAP, BACK }

const TEAL: Color = Color("#38f2c8")
## Where the gremlin is, seen from the cell it hits, when the mallet lands.
const HIT_FROM: Vector2 = Vector2(-48, 34)

var mountain: Mountain
var rules: CrewRules
var state: State = State.WALK
## The cell aimed at.
var target: Vector2i = Mountain.NONE

var _clock: float = 0.0
var _steps: float = 0.0
var _from: Vector2
var _to: Vector2


func _init(new_mountain: Mountain, new_rules: CrewRules) -> void:
	super(TEAL)
	mountain = new_mountain
	rules = new_rules


## The thing to hit in this row: the first one from the front, or NONE when the row is empty.
static func cell_in_row(grid: MountainGrid, row: int) -> Vector2i:
	var column: int = grid.face(row)
	return Vector2i(column, row) if column < grid.rules.columns else Mountain.NONE


## Where it stands between two hits: just in front of the foot of the mountain.
func stand_x() -> float:
	var grid: MountainGrid = mountain.grid
	return grid.rules.face_x + grid.face(0) * grid.rules.cell - rules.stand_off


func _act(delta: float) -> void:
	_clock += delta
	hop = 0.0
	match state:
		State.WALK:
			_walk(delta)
		State.WINDUP:
			squash = lerpf(squash, -0.28 * minf(1.0, _clock / rules.windup_seconds), 0.5)
			if _clock >= rules.windup_seconds:
				_leap()
		State.LEAP:
			var share: float = minf(1.0, _clock / rules.leap_seconds)
			position = _from.lerp(_to, share)
			position.y -= sin(share * PI) * 75.0
			tool_target = lerpf(-2.5, 0.75, pow(share, 4.0))
			tool_angle = tool_target
			if share >= 1.0:
				_strike()
		State.BACK:
			var share: float = minf(1.0, _clock / rules.back_seconds)
			position = _from.lerp(Vector2(stand_x(), floor_y), share)
			position.y -= sin(share * PI) * 95.0
			if share >= 1.0:
				kick(-5.0)
				_enter(State.WALK)


## A bonk interrupts whatever it was doing, so it walks up again.
func _got_up() -> void:
	_enter(State.WALK)


func _walk(delta: float) -> void:
	mood = Mood.HAPPY
	tool_target = TOOL_AT_EASE
	var stop: float = stand_x()
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if absf(position.x - stop) > 2.0:
		position.x = move_toward(position.x, stop, rules.walk_speed * delta)
		var before: float = sin(_steps)
		_steps += delta * 11.0
		hop = absf(sin(_steps)) * 16.0
		if signf(before) != signf(sin(_steps)):
			kick(-1.3)
			wobble = 0.35
		return
	target = cell_in_row(mountain.grid, randi() % rules.reach_rows)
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
	_to = mountain.grid.centre(target) + HIT_FROM
	kick(6.5)


## The mallet lands: what is at the front of that row now comes loose.
func _strike() -> void:
	var at: Vector2 = mountain.grid.centre(target)
	for i: int in rules.things_per_hit:
		var cell: Vector2i = cell_in_row(mountain.grid, target.y)
		if cell == Mountain.NONE:
			break
		var kind: ThingKind = ThingLook.kind_of(mountain.grid, mountain.grid.id_at(cell))
		var flyer: MeshInstance2D = mountain.copy_of(cell)
		if mountain.remove(cell):
			knocked.emit(kind, flyer)
		else:
			flyer.free()
	hit.emit(at)
	_enter(State.BACK)
	_from = position
	mood = Mood.HAPPY
	tool_target = 0.4
	flash = 0.35
	kick(-7.0)


func _enter(next: State) -> void:
	state = next
	_clock = 0.0


## A mallet.
func _draw_tool_shape(on: Node2D) -> void:
	_box(on, Rect2(-6, -4, 44, 8), 4, Color("#c98d63"))
	_box(on, Rect2(29, -20, 24, 40), 8, INK)
	_box(on, Rect2(32, -17, 18, 34), 6, Color("#cfc8ff"))
	_box(on, Rect2(34, -15, 6, 28), 3, Color.WHITE)


func _box(on: Node2D, rect: Rect2, radius: int, color: Color) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	on.draw_style_box(style, rect)
