class_name MountainGrid
extends RefCounted
## What is in the mountain and what has been removed. A cell is (column, row); row 0 lies on the
## ground and column 0 is furthest left. No drawing here.

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var rules: MountainRules
var removed_count: int = 0

var _gone: PackedByteArray = []
## First column that holds a thing, per row.
var _face: PackedInt32Array = []


func _init(new_rules: MountainRules) -> void:
	rules = new_rules
	_gone.resize(rules.columns * rules.rows)
	_face.resize(rules.rows)
	for row: int in rules.rows:
		var jitter: int = noise(Vector2i(0, row), 1) % (rules.face_jitter + 1)
		_face[row] = int(row * rules.face_lean) + jitter


## First column that holds a thing in this row.
func face(row: int) -> int:
	return _face[row]


## True when the mountain originally had a thing here.
func in_shape(at: Vector2i) -> bool:
	if at.y < 0 or at.y >= rules.rows or at.x >= rules.columns:
		return false
	return at.x >= _face[at.y]


## True when a thing is still here.
func is_solid(at: Vector2i) -> bool:
	return in_shape(at) and _gone[at.y * rules.columns + at.x] == 0


## True for air and for dug-out holes. The ground and what lies past the last column are not open.
func is_open(at: Vector2i) -> bool:
	if at.y < 0 or at.x >= rules.columns:
		return false
	return not is_solid(at)


## A thing can be taken when it touches open space on one of its four sides.
func is_reachable(at: Vector2i) -> bool:
	if not is_solid(at):
		return false
	for side: Vector2i in SIDES:
		if is_open(at + side):
			return true
	return false


## Removes the thing for good. False when there is none or it is buried.
func remove(at: Vector2i) -> bool:
	if not is_reachable(at):
		return false
	_gone[at.y * rules.columns + at.x] = 1
	removed_count += 1
	return true


## A repeatable random number for one cell; `salt` picks independent numbers.
func noise(at: Vector2i, salt: int) -> int:
	return hash(Vector4i(at.x, at.y, salt, rules.mountain_seed))


## The middle of a cell in the world.
func centre(at: Vector2i) -> Vector2:
	return Vector2(
		rules.face_x + (at.x + 0.5) * rules.cell, rules.ground_y - (at.y + 0.5) * rules.cell
	)


## The cell that contains a world point (it may be outside the mountain).
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(
		floori((point.x - rules.face_x) / rules.cell),
		floori((rules.ground_y - point.y) / rules.cell)
	)
