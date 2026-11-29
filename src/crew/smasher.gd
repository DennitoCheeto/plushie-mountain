class_name Smasher
extends Gremlin
## A teal gremlin with a tool: walks up to the mountain, winds up, leaps, bonks things loose and
## hops back, all on its own. Better tools swing faster and knock more loose.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## The tool landed here.
signal hit(at: Vector2)

enum State { WALK, WINDUP, LEAP, BACK }

const TEAL: Color = Color("#38f2c8")
## Where the gremlin is, seen from the cell it hits, when the tool lands.
const HIT_FROM: Vector2 = Vector2(-48, 34)
const WOOD: Color = Color("#c98d63")
const STEEL: Color = Color("#cfc8ff")
const SHINE: Color = Color.WHITE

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


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(TEAL, new_gear)
	mountain = new_mountain
	rules = new_rules


## The thing to hit in this row: the first one from the front, or NONE when the row is empty.
static func cell_in_row(grid: MountainGrid, row: int) -> Vector2i:
	var column: int = grid.face(row)
	return Vector2i(column, row) if column < grid.rules.columns else Mountain.NONE


## Where it stands between two hits: just in front of the foot of the mountain.
func stand_x() -> float:
	var grid: MountainGrid = mountain.grid
	return grid.rules.face_x + grid.face(0) * grid.rules.cell - rules.stand_off - spread


## The tool level it holds right now (0: the first little mallet).
func tool_level() -> int:
	return _drawn_tool


func _act(delta: float) -> void:
	_clock += delta
	hop = 0.0
	var pace: float = gear.tool_time_factor()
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
	if gear.level(Upgrades.Item.TOOL) != _drawn_tool:
		_drawn_tool = gear.level(Upgrades.Item.TOOL)
		_redraw_tool()
		flash = 0.6
		kick(6.0)


func _walk(delta: float) -> void:
	mood = Mood.HAPPY
	tool_target = TOOL_AT_EASE
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if not _step_towards(stand_x(), rules.walk_speed, delta):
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


## The tool lands: what is at the front of that row now comes loose.
func _strike() -> void:
	var at: Vector2 = mountain.grid.centre(target)
	for i: int in gear.things_per_hit(rules.things_per_hit):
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


## A little mallet, then a big mallet, a pickaxe and a drill.
func _draw_tool_shape(on: Node2D) -> void:
	match _drawn_tool:
		0:
			_box(on, Rect2(-6, -4, 44, 8), 4, WOOD)
			_box(on, Rect2(29, -20, 24, 40), 8, INK)
			_box(on, Rect2(32, -17, 18, 34), 6, STEEL)
			_box(on, Rect2(34, -15, 6, 28), 3, SHINE)
		1:
			_box(on, Rect2(-6, -5, 54, 10), 5, WOOD)
			_box(on, Rect2(36, -30, 34, 60), 10, INK)
			_box(on, Rect2(40, -26, 26, 52), 8, Color("#9fe8ff"))
			_box(on, Rect2(43, -23, 8, 44), 4, SHINE)
		2:
			_box(on, Rect2(-6, -5, 62, 10), 5, WOOD)
			var pick: PackedVector2Array = [
				Vector2(52, -4),
				Vector2(30, -40),
				Vector2(58, -12),
				Vector2(64, 0),
				Vector2(58, 12),
				Vector2(30, 40),
				Vector2(52, 4),
			]
			on.draw_colored_polygon(pick, INK)
			on.draw_colored_polygon(_shrunk(pick, Vector2(52, 0), 0.82), Color("#ffb3f0"))
		_:
			_box(on, Rect2(-6, -12, 34, 24), 8, INK)
			_box(on, Rect2(-3, -9, 28, 18), 6, Color("#ff7a59"))
			var bit: PackedVector2Array = [Vector2(26, -14), Vector2(78, 0), Vector2(26, 14)]
			on.draw_colored_polygon(bit, INK)
			on.draw_colored_polygon(_shrunk(bit, Vector2(40, 0), 0.8), STEEL)
			for groove: int in 3:
				var x: float = 34.0 + groove * 12.0
				var half: float = 11.0 * (1.0 - (x - 26.0) / 52.0)
				on.draw_line(Vector2(x, -half), Vector2(x + 7.0, half), INK, 2.5, true)


func _shrunk(points: PackedVector2Array, centre: Vector2, factor: float) -> PackedVector2Array:
	var smaller: PackedVector2Array = []
	for point: Vector2 in points:
		smaller.append(centre + (point - centre) * factor)
	return smaller


func _box(on: Node2D, rect: Rect2, radius: int, color: Color) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	on.draw_style_box(style, rect)
