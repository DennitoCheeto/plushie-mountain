class_name Golem
extends Gremlin
## A junk golem, built by the factory out of trash: a big green jelly with scrap stuck all over
## it, a pot for a helmet and glowing eyes. It stomps along to the foot of the mountain and stomps
## there; each stomp shakes loose a circle of things. Things coming down never bonk it.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## A stomp landed: the circle of this radius around `at` shook.
signal stomped(at: Vector2, radius: float)

enum State { WALK, STOMP }

const GREEN: Color = Color("#6be36b")
const EYE: Color = Color("#fff59a")
const SCRAP: Color = Color("#4b4470")
const SCRAP_LIGHT: Color = Color("#7b72a8")
const RUST: Color = Color("#b5653a")
const TIRE: Color = Color("#1e1b33")
## How high it lifts itself before a stomp.
const LIFT: float = 34.0
## It walks again when the mountain has receded this far from where it stands.
const KEEP_UP: float = 40.0

var mountain: Mountain
var rules: CrewRules
var state: State = State.WALK
## How much further back than the others it stands, so that a crowd of golems spreads out.
var spread: float = 0.0

var _clock: float = 0.0
var _eyes: Array[Sprite2D] = []


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(GREEN, new_gear)
	mountain = new_mountain
	rules = new_rules
	has_face = false
	scale = Vector2.ONE * rules.golem_scale


## Where it stomps: in front of the foot of the mountain.
func stand_x() -> float:
	var grid: MountainGrid = mountain.grid
	var foot: float = grid.rules.face_x + grid.face(0) * grid.rules.cell
	return foot - rules.stand_off - spread


## The middle of the circle a stomp shakes loose: the foot of the mountain in front of it.
func stomp_centre() -> Vector2:
	var grid: MountainGrid = mountain.grid
	return grid.centre(Vector2i(grid.face(0), 0))


## How far around `stomp_centre` a stomp shakes things loose.
func radius() -> float:
	return rules.stomp_radius * gear.stomp_factor()


## The most things one stomp shakes loose: as many more as the wider circle holds.
func most() -> int:
	return most_for(rules, gear)


static func most_for(crew_rules: CrewRules, crew_gear: Upgrades) -> int:
	return roundi(crew_rules.stomp_most * pow(crew_gear.stomp_factor(), 2.0))


## Things never bonk a golem.
func can_be_bonked() -> bool:
	return false


func _act(delta: float) -> void:
	_clock += delta
	match state:
		State.WALK:
			_walk(delta)
		State.STOMP:
			_stomp_cycle()
	for eye: Sprite2D in _eyes:
		eye.modulate.a = 0.55 + 0.45 * minf(1.0, flash * 2.0 + 0.3)


func _walk(delta: float) -> void:
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if _step_towards(stand_x(), rules.walk_speed * rules.golem_walk_factor, delta):
		state = State.STOMP
		_clock = 0.0


## It lifts itself slowly, then slams down: the stomp.
func _stomp_cycle() -> void:
	if absf(position.x - stand_x()) > KEEP_UP:
		state = State.WALK
		hop = 0.0
		return
	var share: float = minf(1.0, _clock / rules.stomp_seconds)
	hop = LIFT * sin(share * PI * 0.5) if share < 0.85 else LIFT * (1.0 - share) / 0.15
	if share < 1.0:
		return
	_clock = 0.0
	hop = 0.0
	kick(-12.0)
	flash = 0.5
	var centre: Vector2 = stomp_centre()
	stomped.emit(centre, radius())
	mountain.loosen(centre, radius(), most(), knocked.emit, true)


## Scrap stuck all over the jelly, a pot for a helmet and two glowing eyes.
func _dress(rig_node: Node2D) -> void:
	var junk: MeshInstance2D = MeshInstance2D.new()
	junk.mesh = shared_mesh("golem junk", _draw_junk)
	rig_node.add_child(junk)
	for x: float in [-4.0, 22.0]:
		var eye: Sprite2D = Glow.light(Color(EYE, 0.9), Vector2(46, 46))
		eye.position = Vector2(x, -42)
		rig_node.add_child(eye)
		_eyes.append(eye)


static func _draw_junk(pen: Pen) -> void:
	# A tyre around the belly.
	pen.round_box(Rect2(-44, -26, 90, 18), 9, TIRE)
	pen.round_box(Rect2(-40, -22, 82, 6), 3, SCRAP_LIGHT)
	# Scrap plates on the chest and a rusty can on the shoulder.
	pen.rect(Rect2(-30, -60, 24, 20), INK)
	pen.rect(Rect2(-27, -57, 18, 14), SCRAP_LIGHT)
	pen.rect(Rect2(26, -64, 18, 26), INK)
	pen.rect(Rect2(29, -61, 12, 20), RUST)
	# A pot for a helmet, with its handle.
	pen.round_box(Rect2(-32, -96, 72, 26), 8, INK)
	pen.round_box(Rect2(-28, -92, 64, 18), 6, SCRAP)
	pen.rect(Rect2(36, -88, 18, 6), INK)
	# Dark sockets behind the glowing eyes.
	for x: float in [-4.0, 22.0]:
		pen.circle(Vector2(x, -42), 9.0, INK)
		pen.circle(Vector2(x, -42), 6.0, EYE)
