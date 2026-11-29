class_name Pile
extends Node2D
## The mountain of things, its walls and floor. Later children are drawn on top.

signal settled
## A thing lost speed suddenly: it landed or hit something. `strength` is 0..1.
signal bumped(stuff: ThingKind.Stuff, strength: float)

## Losing this much speed (pixels per second) within one step counts as a bump.
const BUMP_DROP: float = 120.0

## The space things live in.
const AREA: Rect2 = Rect2(440, 0, 1470, 1050)
## Room per thing at the start (before thing_scale).
const CELL: Vector2 = Vector2(55, 47)
const WALL: float = 240.0
## The invisible ceiling, high above the screen so that a new pile has room to drop in.
const CEILING: float = -900.0
const CALM_SPEED: float = 14.0
const CALM_SHARE: float = 0.97
const MIN_SETTLE: float = 1.0
const MAX_SETTLE: float = 6.0

var rules: PileRules
var is_settled: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _things: Node2D = Node2D.new()
var _age: float = 0.0


func _init(new_rules: PileRules) -> void:
	rules = new_rules
	var side_height: float = AREA.end.y - CEILING + WALL
	var wide: float = AREA.size.x + WALL * 2
	_add_wall(Rect2(AREA.position.x - WALL, CEILING - WALL, WALL, side_height + WALL))
	_add_wall(Rect2(AREA.end.x, CEILING - WALL, WALL, side_height + WALL))
	_add_wall(Rect2(AREA.position.x - WALL, AREA.end.y, wide, WALL))
	_add_wall(Rect2(AREA.position.x - WALL, CEILING - WALL, wide, WALL))
	add_child(_things)


## Throws away the old pile and makes a new one.
func build(pile_seed: int) -> void:
	rng.seed = pile_seed
	for old: Node in _things.get_children():
		_things.remove_child(old)
		old.queue_free()
	is_settled = false
	_age = 0.0
	var kinds: Array[ThingKind] = ThingBook.junk()
	var spots: PackedVector2Array = PileLayout.positions(
		rules.thing_count, AREA, CELL * rules.thing_scale, rng
	)
	for i: int in spots.size():
		# Cycle through the sorts so every sort is in every pile, then shuffle the draw order.
		var thing: Thing = Thing.create(kinds[i % kinds.size()], rules)
		thing.position = spots[i]
		thing.rotation = rng.randf_range(-0.6, 0.6)
		_things.add_child(thing)
		_things.move_child(thing, rng.randi_range(0, i))


## All things, the one drawn on top last.
func things() -> Array[Thing]:
	var result: Array[Thing] = []
	for child: Node in _things.get_children():
		result.append(child as Thing)
	return result


## The thing the player sees at `point`, or null.
func topmost_at(point: Vector2) -> Thing:
	for i: int in range(_things.get_child_count() - 1, -1, -1):
		var thing: Thing = _things.get_child(i) as Thing
		if thing.covers(point):
			return thing
	return null


## Things whose middle is within `radius` of `point`, nearest first; at most `limit` (0 = all).
func things_near(point: Vector2, radius: float, limit: int = 0) -> Array[Thing]:
	var result: Array[Thing] = []
	for thing: Thing in things():
		if thing.position.distance_squared_to(point) <= radius * radius:
			result.append(thing)
	if limit > 0 and result.size() > limit:
		result.sort_custom(
			func(a: Thing, b: Thing) -> bool:
				return a.position.distance_squared_to(point) < b.position.distance_squared_to(point)
		)
		result.resize(limit)
	return result


## Lets every resting thing check again whether it still has something under it.
func wake_all() -> void:
	for thing: Thing in things():
		thing.sleeping = false


func bring_to_front(thing: Thing) -> void:
	_things.move_child(thing, -1)


func take_out(thing: Thing) -> void:
	_things.remove_child(thing)
	thing.queue_free()
	# Whatever rested on it has to notice that it is gone.
	wake_all()


## Share of things that are (nearly) still.
func calm_share() -> float:
	var calm: int = 0
	for thing: Thing in things():
		if thing.sleeping or thing.linear_velocity.length() < CALM_SPEED:
			calm += 1
	return float(calm) / maxi(_things.get_child_count(), 1)


func _physics_process(delta: float) -> void:
	_keep_inside()
	_notice_bumps()
	if is_settled or _things.get_child_count() == 0:
		return
	_age += delta
	if _age >= MAX_SETTLE or (_age >= MIN_SETTLE and calm_share() >= CALM_SHARE):
		is_settled = true
		settled.emit()


func _notice_bumps() -> void:
	for child: Node in _things.get_children():
		var thing: Thing = child as Thing
		if thing.sleeping:
			thing.last_speed = 0.0
			continue
		var speed: float = thing.linear_velocity.length()
		if thing.last_speed - speed > BUMP_DROP:
			bumped.emit(thing.kind.stuff, (thing.last_speed - speed) / (BUMP_DROP * 5.0))
		thing.last_speed = speed


## Safety net: anything that got past a wall comes back in from the top.
func _keep_inside() -> void:
	var allowed: Rect2 = AREA.grow_individual(20, -CEILING, 20, 20)
	for child: Node in _things.get_children():
		var thing: Thing = child as Thing
		if not allowed.has_point(thing.position):
			thing.position = Vector2(AREA.get_center().x, 80.0)
			thing.linear_velocity = Vector2.ZERO


func _add_wall(box: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = box.size
	collider.shape = shape
	body.position = box.get_center()
	body.add_child(collider)
	add_child(body)
