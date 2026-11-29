class_name Hauler
extends Gremlin
## An orange gremlin: picks up what lies around, stacks it on its head and carries it home. A bonk
## makes it drop everything.

## This many things arrived home.
signal delivered(things: int)

enum State { IDLE, FETCH, HOME }

const ORANGE: Color = Color("#ffa24a")
## Where the lowest carried thing sits above the feet, and the step up to the next one.
const LOAD_AT: float = 96.0
const LOAD_STEP: float = 26.0
const LOAD_SCALE: float = 0.62
## Where it waits when nothing lies around, seen from home.
const WAIT_AT: float = 130.0

var debris: Debris
var rules: CrewRules
var state: State = State.IDLE

## Holds the drawings of what it carries; it hops along with the body.
var _load: Node2D = Node2D.new()
var _carried: Array[MeshInstance2D] = []


func _init(new_debris: Debris, new_rules: CrewRules) -> void:
	super(ORANGE)
	debris = new_debris
	rules = new_rules


func _ready() -> void:
	super()
	add_child(_load)


## How many things it has on its head.
func carried() -> int:
	return _carried.size()


func _act(delta: float) -> void:
	mood = Mood.HAPPY
	tool_target = TOOL_AT_EASE
	hop = 0.0
	position.y = move_toward(position.y, floor_y, 600.0 * delta)
	var waiting: MeshInstance2D = debris.oldest_lying()
	if carried() >= rules.carry or (waiting == null and carried() > 0):
		_go_home(delta)
	elif waiting != null:
		_fetch(waiting.position.x, delta)
	else:
		state = State.IDLE
		_step_towards(rules.home_x + WAIT_AT, rules.walk_speed, delta)
	_load.position.y = -hop


func _fetch(at: float, delta: float) -> void:
	state = State.FETCH
	if not _step_towards(at, rules.walk_speed, delta):
		return
	var room: int = rules.carry - carried()
	for node: MeshInstance2D in debris.take(position.x, rules.pickup_reach, room):
		_carry(node)


func _go_home(delta: float) -> void:
	state = State.HOME
	if not _step_towards(rules.home_x, rules.walk_speed, delta):
		return
	var things: int = carried()
	for node: MeshInstance2D in _carried:
		node.queue_free()
	_carried.clear()
	kick(-5.0)
	delivered.emit(things)


func _carry(node: MeshInstance2D) -> void:
	_load.add_child(node)
	node.position = Vector2(randf_range(-6.0, 6.0), -LOAD_AT - carried() * LOAD_STEP)
	node.scale = Vector2.ONE * LOAD_SCALE
	_carried.append(node)
	kick(-3.0)


## Everything it carried flies off and lies around again.
func _was_bonked() -> void:
	for node: MeshInstance2D in _carried:
		var at: Vector2 = position + _load.position + node.position
		_load.remove_child(node)
		node.position = at
		debris.throw(node)
	_carried.clear()
	state = State.IDLE


## A sack.
func _draw_tool_shape(on: Node2D) -> void:
	on.draw_line(Vector2(2, 0), Vector2(20, -10), INK, 5.0, true)
	_oval(on, Vector2(22, 6), 17, 19, INK)
	_oval(on, Vector2(22, 6), 14, 16, Color("#d9a36a"))
