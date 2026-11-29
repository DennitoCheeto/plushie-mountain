class_name Digger
extends Node2D
## The player's hand: one of four tools, working while the left mouse button is held.

signal tool_changed(tool: Tool)
## The tool picked up or stirred a thing of this material.
signal touched(stuff: ThingKind.Stuff)

enum Tool { GRAB, SCOOP, BRUSH, BLOW }

const NAMES: PackedStringArray = ["Grab", "Scoop", "Brush", "Blow"]
const RING: Color = Color(1.0, 0.96, 0.86, 0.75)
## Seconds between two rustles while brushing or blowing.
const RUSTLE_GAP: float = 0.12

var pile: Pile
var rules: ToolRules
var tool: Tool = Tool.GRAB
var pointer: Vector2 = Vector2(-1000, -1000)
var held: bool = false

## Things in the hand or scoop, and where each one sits relative to the pointer.
var _carried: Array[Thing] = []
var _offsets: Array[Vector2] = []
var _last_pointer: Vector2
var _pointer_velocity: Vector2
var _rustle_wait: float = 0.0


func _init(new_pile: Pile, new_rules: ToolRules) -> void:
	pile = new_pile
	rules = new_rules


func select(new_tool: Tool) -> void:
	release()
	tool = new_tool
	tool_changed.emit(tool)
	queue_redraw()


func press(at: Vector2) -> void:
	release()
	held = true
	pointer = at
	_last_pointer = at
	_pointer_velocity = Vector2.ZERO
	match tool:
		Tool.GRAB:
			var thing: Thing = pile.topmost_at(at)
			if thing != null:
				_carry(thing, Vector2.ZERO)
		Tool.SCOOP:
			for thing: Thing in pile.things_near(at, rules.scoop_radius, rules.scoop_count):
				_carry(thing, (thing.position - at) * rules.scoop_squeeze)
	if not _carried.is_empty():
		touched.emit(_carried[0].kind.stuff)
	queue_redraw()


func move(to: Vector2) -> void:
	pointer = to
	queue_redraw()


## Lets go. Carried things keep their speed, so a quick flick throws them.
func release() -> void:
	if not held:
		return
	held = false
	_carried.clear()
	_offsets.clear()
	pile.wake_all()
	queue_redraw()


func carried() -> Array[Thing]:
	return _carried.duplicate()


## Radius of the area the current tool works on (0 = just one thing).
func reach() -> float:
	match tool:
		Tool.SCOOP:
			return rules.scoop_radius
		Tool.BRUSH:
			return rules.brush_radius
		Tool.BLOW:
			return rules.blow_radius
		_:
			return 0.0


func _physics_process(delta: float) -> void:
	_pointer_velocity = (pointer - _last_pointer) / delta
	_last_pointer = pointer
	_rustle_wait = maxf(_rustle_wait - delta, 0.0)
	if not held:
		return
	match tool:
		Tool.GRAB:
			_drag(rules.grab_stiffness)
		Tool.SCOOP:
			_drag(rules.scoop_stiffness)
		Tool.BRUSH:
			_brush()
		Tool.BLOW:
			_blow()
	queue_redraw()


func _carry(thing: Thing, offset: Vector2) -> void:
	_carried.append(thing)
	_offsets.append(offset)
	pile.bring_to_front(thing)


func _drag(stiffness: float) -> void:
	for i: int in _carried.size():
		var thing: Thing = _carried[i]
		if not is_instance_valid(thing) or not thing.is_inside_tree():
			continue
		thing.sleeping = false
		thing.linear_velocity = DigMath.pull(
			thing.position, pointer + _offsets[i], stiffness, pile.rules.max_speed
		)


func _brush() -> void:
	if _pointer_velocity.length() < rules.brush_min_speed:
		return
	var stirred: Array[Thing] = pile.things_near(pointer, rules.brush_radius)
	for thing: Thing in stirred:
		thing.sleeping = false
		thing.linear_velocity = DigMath.sweep(
			thing.linear_velocity, _pointer_velocity, rules.brush_strength, rules.brush_min_speed
		)
	_rustle(stirred)


func _blow() -> void:
	var stirred: Array[Thing] = pile.things_near(pointer, rules.blow_radius)
	for thing: Thing in stirred:
		thing.sleeping = false
		thing.apply_central_force(
			DigMath.gust(pointer, thing.position, rules.blow_radius, rules.blow_force)
		)
	_rustle(stirred)


## Now and then, one of the stirred things makes itself heard.
func _rustle(stirred: Array[Thing]) -> void:
	if stirred.is_empty() or _rustle_wait > 0.0:
		return
	_rustle_wait = RUSTLE_GAP
	touched.emit(stirred.pick_random().kind.stuff)


func _draw() -> void:
	var radius: float = maxf(reach(), 20.0)
	draw_arc(pointer, radius, 0.0, TAU, 48, RING, 3.0, true)
	match tool:
		Tool.GRAB:
			draw_circle(pointer, 7.0 if held else 4.0, RING)
		Tool.SCOOP:
			draw_arc(pointer, radius * 0.7, 0.2, PI - 0.2, 24, RING, 8.0, true)
		Tool.BRUSH:
			for i: int in range(-3, 4):
				var x: float = i * 12.0
				draw_line(pointer + Vector2(x, -14), pointer + Vector2(x, 18), RING, 3.0)
		Tool.BLOW:
			var pulse: float = fmod(Time.get_ticks_msec() / 400.0, 1.0) if held else 0.4
			for ring: int in 3:
				var share: float = fmod(pulse + ring / 3.0, 1.0)
				var faded: Color = Color(RING, 0.6 * (1.0 - share))
				draw_arc(pointer, radius * share, 0.0, TAU, 32, faded, 2.0, true)
