class_name Catapult
extends Vehicle
## A wooden catapult on wagon wheels in front of the foot of the mountain. It winds its arm back
## and flings its daredevil raccoon high up the slope; where the raccoon lands it blasts a crater,
## the things in it pour down to the foot, and the steep edges of the crater start a slide.
## Pixel art (spec 05 §5, §7): the arm winds back, flings and wobbles, in a picture per angle.

## A thing came loose in the crater. `flyer` is its drawing, now the receiver's to animate.
signal knocked(kind: ThingKind, flyer: MeshInstance2D)
## The raccoon landed: a crater this wide at `at`.
signal blasted(at: Vector2, radius: float)
## The arm let go (a creak and a whoosh).
signal flung(at: Vector2)

enum State { LOAD, WIND, FLING, RETURN }

## The flash where the raccoon lands; far away it is a block in this wood, this many raccoon dots.
const WOOD: Color = Color("#b86f50")
const DOT_BLOCK: Vector2 = Vector2(4, 3)
## Art pixels are this many world units (the parts are measured in art pixels).
const SIZE: float = PixelArt.ART
## Where the arm turns, seen from the catapult's spot, facing the mountain (keep in step with
## tools/art/vehicles.js).
const PIVOT: Vector2 = Vector2(-2, -36)
## The arm's angle at rest (lying back), wound back, and at the end of a fling (up and forward).
const REST_ANGLE: float = PI + 0.25
const WOUND_ANGLE: float = PI - 0.2
const FLUNG_ANGLE: float = 1.5 * PI + 0.55
## The whip of the arm, and its way back to rest.
const WHIP_SECONDS: float = 0.22
const RETURN_SECONDS: float = 0.9
## After a fling the whole catapult wobbles this long, this many times a second; winding up, it
## strains and shakes.
const WOBBLE_SECONDS: float = 0.5
const WOBBLE_FPS: float = 14.0
const STRAIN_FPS: float = 20.0
## The arm springs past the top and back this far (radians) before it settles.
const OVERSHOOT: float = 0.12
## Catapults stand this far apart, and this far in front of the foot of the mountain.
const APART: float = 330.0
const STAND_BACK: float = 260.0
const DRIVE_SPEED: float = 200.0
## Things from the crater land in front of the foot of the mountain, this far out at most.
const POUR_OUT: float = 520.0
## A new wheel picture every this many art pixels.
const WHEEL_STEP: float = 3.0

var mountain: Mountain
## What lies loose: with a full pile on the ground it waits. Without it, it never does.
var debris: Debris
var rules: CrewRules
var gear: Upgrades
var floor_y: float
## Every catapult (shared with Main), so that they stand apart.
var catapults: Array[Catapult] = []
## Its raccoon; set by Main once both are in the world.
var rider: Daredevil:
	set(value):
		rider = value
		rider.landed.connect(_on_landed)
var state: State = State.LOAD

var _clock: float = 0.0
var _reload_left: float = 0.0
## The arm's angle (0 points at the mountain).
var _angle: float = REST_ANGLE
var _body: Sprite2D
var _arm: Sprite2D


func _init(new_mountain: Mountain, new_rules: CrewRules, new_gear: Upgrades) -> void:
	mountain = new_mountain
	rules = new_rules
	gear = new_gear


func _ready() -> void:
	_make_rig(WOOD, DOT_BLOCK)
	_arm = _add_part(
		PixelArt.part(
			PixelArt.CATAPULT_ARM,
			PixelArt.THROW_CELL,
			PixelArt.THROW_PIVOT,
			PixelArt.CATAPULT_ANGLE_COUNT,
			PixelArt.CATAPULT_ARMS.size()
		),
		PIVOT
	)
	_body = _add_part(
		PixelArt.part(PixelArt.CATAPULT, PixelArt.CATAPULT_CELL, PixelArt.CATAPULT_FOOT, 2, 2),
		Vector2.ZERO
	)
	_animate()


## This level's numbers: {"reach", "radius", "things", "reload"} (`ShopRules.catapult_at`).
func numbers() -> Dictionary:
	return gear.rules.catapult_at(gear.level(Upgrades.Item.CATAPULT_LEVEL))


## Which arm it has (a row of the arm's sheet): the further it flings, the longer.
func arm_picture() -> int:
	var reaches: Array[int] = []
	for level: int in gear.rules.catapult_level_prices.size() + 1:
		reaches.append(gear.rules.catapult_at(level)["reach"])
	return size_picture(reaches, numbers()["reach"], PixelArt.CATAPULT_ARMS.size())


## How long the arm is, in art pixels.
func arm_length() -> float:
	return PixelArt.CATAPULT_ARMS[arm_picture()]


## True when it has the spring winch (it reloads faster than the first level).
func has_spring() -> bool:
	return numbers()["reload"] < gear.rules.catapult_at(0)["reload"]


## Which picture of the arm shows now.
func angle_picture() -> int:
	return PixelArt.angle_picture(_angle, PixelArt.CATAPULT_ANGLES, PixelArt.CATAPULT_ANGLE_COUNT)


## Where the cup at the end of the arm is, in the world, as the arm's picture shows it: the raccoon
## sits in it.
func cup() -> Vector2:
	var shown: float = PixelArt.picture_angle(
		angle_picture(), PixelArt.CATAPULT_ANGLES, PixelArt.CATAPULT_ANGLE_COUNT
	)
	return to_global((PIVOT + (Vector2.from_angle(shown) * arm_length()).round()) * SIZE)


## Where it stands: in front of the foot of the mountain, each catapult further back.
func stand_x() -> float:
	return _foot() - STAND_BACK - maxi(0, catapults.find(self)) * APART


## Where its raccoon lands: on top of a column some way up the slope.
func target() -> Vector2:
	var grid: MountainGrid = mountain.grid
	var reach: int = numbers()["reach"]
	var column: int = grid.face(0) + randi_range(maxi(1, floori(reach / 2.0)), reach)
	column = clampi(column, 0, grid.rules.columns - 1)
	return grid.centre(Vector2i(column, maxi(0, grid.height(column) - 1)))


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	_reload_left = maxf(0.0, _reload_left - delta)
	_rig.position.x = 0.0
	match state:
		State.LOAD:
			_angle = REST_ANGLE
			var before: float = position.x
			position.x = move_toward(position.x, stand_x(), DRIVE_SPEED * delta)
			_rolled += absf(position.x - before) / SIZE
			var moving: bool = absf(position.x - stand_x()) > 2.0
			var ready: bool = rider != null and rider.is_ready() and _reload_left <= 0.0
			if not moving and ready and has_room():
				_enter(State.WIND)
		State.WIND:
			var share: float = minf(1.0, _clock / rules.catapult_windup_seconds)
			_angle = lerpf(REST_ANGLE, WOUND_ANGLE, share * share)
			# Straining against the rope, more and more.
			if share > 0.4:
				_rig.position.x = PixelArt.ART * (_beat(2, STRAIN_FPS) * 2 - 1)
			if share >= 1.0:
				_enter(State.FLING)
		State.FLING:
			var whip: float = minf(1.0, _clock / WHIP_SECONDS)
			_angle = lerpf(WOUND_ANGLE, FLUNG_ANGLE, whip)
			if whip >= 1.0:
				rider.cup = cup()
				rider.fling(target())
				flung.emit(cup())
				_reload_left = numbers()["reload"]
				_enter(State.RETURN)
		State.RETURN:
			var back: float = minf(1.0, _clock / RETURN_SECONDS)
			# It springs past the top and back, then settles to rest; the frame rocks.
			var spring: float = OVERSHOOT * sin(back * TAU * 1.5) * (1.0 - back)
			_angle = lerpf(FLUNG_ANGLE, REST_ANGLE, back * back) + spring
			if _clock < WOBBLE_SECONDS:
				_rig.position.x = PixelArt.ART * (_beat(2, WOBBLE_FPS) * 2 - 1)
			if back >= 1.0:
				_angle = REST_ANGLE
				_enter(State.LOAD)
	position.y = floor_y
	if rider != null:
		rider.home_x = position.x
		if rider.is_ready():
			rider.cup = cup() + Vector2(0, -2.0 * SIZE)
	_animate()


## False while the pile on the ground is full (`Smasher.pile_limit_of`): it waits, like the smashers
## (#145), so that what it knocks loose is carried and never pressed from the ground.
func has_room() -> bool:
	return debris == null or debris.loose_on(0) < Smasher.pile_limit_of(rules, gear)


func _enter(next: State) -> void:
	state = next
	_clock = 0.0


## The raccoon came down on the mountain: a crater, and what was in it pours down to the foot.
func _on_landed(at: Vector2) -> void:
	var radius: float = numbers()["radius"]
	blasted.emit(at, radius)
	mountain.loosen(at, radius, numbers()["things"], knocked.emit, true)


## Where things from the crater land: in front of the foot of the mountain.
func pour_spot() -> float:
	return _foot() - randf_range(40.0, POUR_OUT)


func _foot() -> float:
	var grid: MountainGrid = mountain.grid
	return grid.rules.face_x + grid.face(0) * grid.rules.cell


## Picks the pictures: the arm at its angle and length, the frame with or without the spring, the
## wheels by how far it rolled.
func _animate() -> void:
	_check_look()
	_arm.frame = arm_picture() * PixelArt.CATAPULT_ANGLE_COUNT + angle_picture()
	_body.frame = int(has_spring()) * 2 + _wheel_frame(WHEEL_STEP)


## One whole round: wind up, whip, then the reload or the raccoon's trip up, down and back,
## whichever takes longer (the balance check uses this too).
static func cycle_seconds(crew: CrewRules, reload: float) -> float:
	var trip: float = crew.fling_seconds + crew.tumble_seconds + crew.catapult_daze_seconds
	trip += Daredevil.LAND_AHEAD / crew.walk_speed
	return crew.catapult_windup_seconds + WHIP_SECONDS + maxf(reload, trip)
