class_name Golem
extends Gremlin
## A junk golem, built by the factory out of trash: a green junk robot with tyre shoulders, a boiler
## belly, a bucket head with glowing eyes and a smoking chimney. It stomps along to the foot of the
## mountain and stomps there: one leg up, slam, a ring of dust; each stomp cracks the big things in a
## circle and blasts a crater out of it (spec 07 §6). Things coming down never bonk it.

## A thing came loose. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## A stomp landed: the circle of this radius around `at` shook.
signal stomped(at: Vector2, radius: float)
## A foot came down while walking, here.
signal stepped(at: Vector2)

enum State { WALK, STOMP }

const GREEN: Color = Color("#6be36b")
## How high it lifts itself before a stomp (its leg goes up in the picture as well).
const LIFT: float = 12.0
## It walks again when the mountain has receded this far from where it stands.
const KEEP_UP: float = 40.0
## How high it hops with each heavy step.
const STEP_HOP: float = 4.0
## Its stride: one step of each barrel leg.
const GOLEM_STRIDE: float = 60.0
## Seconds after a slam: the slam with a small dust ring, then the ring spreading (even if it
## has to take a step meanwhile).
const SLAM_SECONDS: float = 0.15
const RING_SECONDS: float = 0.35
## The share of a stomp's time it stands before the leg goes up for the next one.
const STAND_UNTIL: float = 0.3
## The chimney puffs this many pictures a second.
const SMOKE_FPS: float = 5.0

var mountain: Mountain
var rules: CrewRules
var state: State = State.WALK
## Where loose things lie: a stomp never shakes loose more than the ground's pile still takes
## (spec 07 §5). Without it, no limit.
var debris: Debris
## How much further back than the others it stands, so that a crowd of golems spreads out.
var spread: float = 0.0

var _clock: float = 0.0
## This stomp was found worth making (it lifts its leg only then).
var _planned: bool = false
## Seconds since the last slam.
var _since_slam: float = INF
var _smoke: Sprite2D
var _shut_eyes: Sprite2D


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	super(GREEN, new_gear)
	mountain = new_mountain
	rules = new_rules
	wears_helmet = false
	size = rules.golem_scale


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


## True while its eyes are shut (a blink).
func eyes_shut() -> bool:
	return _shut_eyes != null and _shut_eyes.visible


## The chimney smoke's picture now (0 to `PixelArt.GOLEM_SMOKE_FRAMES` - 1).
func smoke_frame() -> int:
	return _smoke.frame - PixelArt.golem_sheet.extra(0)


func _act(delta: float) -> void:
	_clock += delta
	_since_slam += delta
	match state:
		State.WALK:
			_walk(delta)
		State.STOMP:
			_stomp_cycle()


func _walk(delta: float) -> void:
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	if _step_towards(stand_x(), rules.walk_speed * rules.golem_walk_factor, delta):
		state = State.STOMP
		_clock = 0.0
		_planned = false
		hop = 0.0


## It stands a moment after a slam, lifts a leg and itself slowly, then slams down: the stomp.
func _stomp_cycle() -> void:
	if absf(position.x - stand_x()) > KEEP_UP:
		state = State.WALK
		hop = 0.0
		return
	var share: float = minf(1.0, _clock / rules.stomp_seconds)
	if share >= STAND_UNTIL and not _planned:
		# A stomp that would do nothing is not made: it stands and looks again (spec 07 §6).
		if not has_work():
			_clock = 0.0
			hop = 0.0
			return
		_planned = true
	var rise: float = clampf((share - STAND_UNTIL) / (0.85 - STAND_UNTIL), 0.0, 1.0)
	hop = LIFT * sin(rise * PI * 0.5) if share < 0.85 else LIFT * (1.0 - share) / 0.15
	if share < 1.0:
		return
	_clock = 0.0
	hop = 0.0
	_since_slam = 0.0
	_planned = false
	var centre: Vector2 = stomp_centre()
	stomped.emit(centre, radius())
	# The big things in the circle crack (those that break are junk now), then the crater: the
	# light things come loose, as many as the pile still takes. Taking them leaves steep sides, so
	# the slope starts to slide.
	for at: Vector2i in mountain.reachable_within(centre, radius()):
		if mountain.grid.is_heavy(mountain.grid.id_at(at)):
			mountain.crack(at, rules.stomp_cracks)
	var room: int = pile_room()
	if room > 0:
		mountain.loosen(centre, radius(), room, knocked.emit)


## How many things a stomp may still shake loose: `most`, but never more than the pile on the
## ground still takes (spec 07 §5).
func pile_room() -> int:
	var room: int = most()
	if debris != null:
		room = mini(room, Smasher.pile_limit_of(rules, gear) - debris.loose_on(0))
	return room


## True when a stomp here does something: a big thing in the circle to crack, or room in the pile
## and something in the circle to shake loose.
func has_work() -> bool:
	var room: bool = pile_room() > 0
	for at: Vector2i in mountain.reachable_within(stomp_centre(), radius()):
		if room or mountain.grid.is_heavy(mountain.grid.id_at(at)):
			return true
	return false


## The slam and its dust ring right after a stomp; at the mountain it stands, then lifts the leg
## for the next one; walking and standing as every worker.
func _job_frame() -> Vector2i:
	if _since_slam < SLAM_SECONDS:
		return Vector2i(PixelArt.Anim.WORK, PixelArt.WORK_HIT)
	if _since_slam < RING_SECONDS:
		return Vector2i(PixelArt.Anim.WORK, PixelArt.WORK_HIT + 1)
	if state != State.STOMP:
		return Vector2i(-1, 0)
	var standing: bool = _clock / rules.stomp_seconds < STAND_UNTIL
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
	if _smoke == null:
		return
	_smoke.frame = PixelArt.golem_sheet.extra(_beat(PixelArt.GOLEM_SMOKE_FRAMES, SMOKE_FPS))
	_shut_eyes.visible = _blink > 0.0
