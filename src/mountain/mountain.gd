class_name Mountain
extends Node2D
## Draws the mountain and lets things fall. Every thing in view is its own small drawing that can
## simply move; `MountainGrid` says where it belongs, and it falls there.

## No cell: nothing is there.
const NONE: Vector2i = Vector2i(-99999, -99999)
## Things overlap; this many layers keep the order from looking like rows.
const LAYERS: int = 4
## Cells around the view that are drawn too.
const MARGIN: int = 2
## How far a thing turns while it tumbles sideways.
const TUMBLE: float = 2.4

var grid: MountainGrid
## The part of the world the player can see; set it before adding the mountain to the tree.
var view: Rect2 = Rect2(0, 0, 1920, 1080)

var _wall: ShadowWall
var _layers: Array[Node2D] = []
var _sprites: Dictionary[int, MeshInstance2D] = {}
## Where each moving thing is heading, and how fast it falls.
var _goals: Dictionary[int, Transform2D] = {}
var _speeds: Dictionary[int, float] = {}
## This thing is in the player's hand, so it is not drawn here.
var _lifted: int = -1
var _wait: float = 0.0


func _init(rules: MountainRules) -> void:
	grid = MountainGrid.new(rules)
	_wall = ShadowWall.new(grid)
	add_child(_wall)
	for i: int in LAYERS:
		var layer: Node2D = Node2D.new()
		layer.material = ThingMesh.felt()
		add_child(layer)
		_layers.append(layer)


func _ready() -> void:
	_wall.first_column = maxi(grid.cell_at(view.position).x - MARGIN, -grid.rules.apron)
	_wall.last_column = mini(grid.cell_at(view.end).x + MARGIN, grid.rules.columns - 1)
	for column: int in range(_wall.first_column, _wall.last_column + 1):
		_sync(column, false)


func _process(delta: float) -> void:
	_slide(delta)
	_fall(delta)


## The thing the player means when pointing at `point`: the one in that cell if it can be taken,
## else a reachable neighbour drawn over that spot, else the buried thing there, else NONE.
func pick(point: Vector2) -> Vector2i:
	var here: Vector2i = grid.cell_at(point)
	if grid.is_reachable(here):
		return here
	for row: int in [0, 1, -1]:
		for column: int in [0, 1, -1]:
			var at: Vector2i = here + Vector2i(column, row)
			if grid.is_reachable(at) and _covers(at, point):
				return at
	return here if grid.is_solid(here) else NONE


## Hides the thing while the hands hold it.
func lift(id: int) -> void:
	put_back()
	_lifted = id
	if _sprites.has(id):
		_sprites[id].visible = false


func put_back() -> void:
	if _sprites.has(_lifted):
		_sprites[_lifted].visible = true
	_lifted = -1


## A loose drawing of the thing in this cell, lying just as it is drawn now.
func copy_of(at: Vector2i) -> MeshInstance2D:
	var id: int = grid.id_at(at)
	var node: MeshInstance2D = MeshInstance2D.new()
	node.mesh = ThingLook.shape_of(grid, id).mesh()
	node.material = ThingMesh.felt()
	node.transform = _sprites[id].transform if _sprites.has(id) else ThingLook.pose(grid, id, at)
	return node


## Takes the thing out for good, and what lay on it starts to fall. False when it is buried.
func remove(at: Vector2i) -> bool:
	var id: int = grid.id_at(at)
	if not grid.remove(at):
		return false
	if _lifted == id:
		_lifted = -1
	if _sprites.has(id):
		_sprites[id].queue_free()
		_sprites.erase(id)
		_goals.erase(id)
		_speeds.erase(id)
	_sync(at.x, true)
	_wall.queue_redraw()
	return true


## False while the thing is still on its way down.
func is_resting(id: int) -> bool:
	return not _goals.has(id)


## True when nothing slides or falls any more.
func is_still() -> bool:
	return grid.is_settled() and _goals.is_empty()


func moving_count() -> int:
	return _goals.size()


## A thing of the mountain falling at least `min_speed` fast onto `at` (its middle above, within
## `reach`), that has not had its try at bonking yet; or null.
func falling_at(at: Vector2, reach: float, min_speed: float) -> MeshInstance2D:
	for id: int in _goals:
		var node: MeshInstance2D = _sprites[id]
		if _speeds[id] < min_speed or node.has_meta(Bonks.SPENT):
			continue
		if node.position.y <= at.y and node.position.distance_to(at) <= reach:
			return node
	return null


## The drawing of a thing, or null when it was never in view.
func sprite(id: int) -> MeshInstance2D:
	return _sprites.get(id)


## Lets the next wave of sliding happen when its time has come.
func _slide(delta: float) -> void:
	if grid.is_settled():
		_wait = 0.0
		return
	_wait += delta
	if _wait < grid.rules.slide_seconds:
		return
	_wait = 0.0
	var changed: PackedInt32Array = grid.settle_step()
	for column: int in changed:
		_sync(column, true)
	if not changed.is_empty():
		_wall.queue_redraw()


func _fall(delta: float) -> void:
	for id: int in _goals.keys():
		var node: MeshInstance2D = _sprites[id]
		var goal: Transform2D = _goals[id]
		var speed: float = _speeds[id] + grid.rules.gravity * delta
		var left: float = goal.origin.y - node.position.y
		if speed * delta >= left:
			node.position = goal.origin
			node.rotation = goal.get_rotation()
			_goals.erase(id)
			_speeds.erase(id)
			continue
		var share: float = speed * delta / left
		node.position = node.position.lerp(goal.origin, share)
		node.rotation = lerpf(node.rotation, goal.get_rotation(), share)
		_speeds[id] = speed


## Brings the drawings of one column in line with the grid. With `falling`, they move there.
func _sync(column: int, falling: bool) -> void:
	# Things only ever move down, so what lies above the view needs no drawing yet.
	var top: int = mini(grid.height(column), grid.cell_at(view.position).y + MARGIN + 1)
	var in_view: bool = column >= _wall.first_column and column <= _wall.last_column
	for row: int in top:
		var at: Vector2i = Vector2i(column, row)
		var id: int = grid.id_at(at)
		var goal: Transform2D = ThingLook.pose(grid, id, at)
		if not _sprites.has(id):
			if not in_view:
				continue
			# A thing that comes into view drops in from just above.
			var above: Vector2 = Vector2(0, -grid.rules.cell) if falling else Vector2.ZERO
			_add_sprite(id, Transform2D(goal.get_rotation(), goal.origin + above))
		var node: MeshInstance2D = _sprites[id]
		var heading: Vector2 = _goals[id].origin if _goals.has(id) else node.position
		if heading.is_equal_approx(goal.origin):
			continue
		node.rotation -= signf(roundf(goal.origin.x - heading.x)) * TUMBLE
		_goals[id] = goal
		if not _speeds.has(id):
			_speeds[id] = 0.0


func _add_sprite(id: int, pose: Transform2D) -> void:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.mesh = ThingLook.shape_of(grid, id).mesh()
	node.use_parent_material = true
	node.position = pose.origin
	node.rotation = pose.get_rotation()
	node.visible = id != _lifted
	_layers[grid.noise(grid.origin(id), 7) % LAYERS].add_child(node)
	_sprites[id] = node


func _covers(at: Vector2i, point: Vector2) -> bool:
	var id: int = grid.id_at(at)
	var local: Vector2 = ThingLook.pose(grid, id, at).affine_inverse() * point
	return ThingLook.kind_of(grid, id).covers(local / ThingLook.shape_of(grid, id).scale_by)
