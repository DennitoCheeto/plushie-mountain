class_name Mountain
extends Node2D
## The wall of things. Only the blocks on screen exist as meshes; they are built a few per frame
## and redrawn when something in them is removed.

## No cell: nothing is there.
const NONE: Vector2i = Vector2i(-1, -1)

var grid: MountainGrid
## The part of the world the player can see, and how far the camera is pulled back.
## Both are set by whoever moves the camera.
var view: Rect2 = Rect2(0, 0, 1920, 1080)
var zoom: float = 1.0

## Blocks on screen.
var _walls: Dictionary[Vector2i, MeshInstance2D] = {}
var _things: Dictionary[Vector2i, MeshInstance2D] = {}
var _simple: Dictionary[Vector2i, bool] = {}
var _wall_layer: Node2D = Node2D.new()
var _thing_layer: Node2D = Node2D.new()
## This thing is in the player's hand, so its block draws without it.
var _lifted: Vector2i = NONE


func _init(rules: MountainRules) -> void:
	grid = MountainGrid.new(rules)
	add_child(_wall_layer)
	_thing_layer.material = ThingMesh.felt()
	add_child(_thing_layer)


func _ready() -> void:
	refresh(0)


func _process(_delta: float) -> void:
	refresh(grid.rules.chunks_per_frame)


## Brings the blocks in line with the view; builds at most `budget` of them (0 = all).
func refresh(budget: int) -> void:
	var keep: Dictionary[Vector2i, bool] = {}
	var simple: bool = _wants_simple()
	var built: int = 0
	for chunk: Vector2i in _visible_chunks():
		keep[chunk] = true
		if _things.has(chunk) and _simple[chunk] == simple:
			continue
		if budget > 0 and built >= budget:
			continue
		built += 1
		_build(chunk, simple)
	for chunk: Vector2i in _things.keys():
		if not keep.has(chunk):
			_walls[chunk].queue_free()
			_things[chunk].queue_free()
			_walls.erase(chunk)
			_things.erase(chunk)
			_simple.erase(chunk)


func chunk_count() -> int:
	return _things.size()


## True when every block in view is built at the right detail.
func is_complete() -> bool:
	var simple: bool = _wants_simple()
	return _visible_chunks().all(
		func(chunk: Vector2i) -> bool: return _things.has(chunk) and _simple[chunk] == simple
	)


## Triangle corners drawn for the things right now.
func vertex_count() -> int:
	var total: int = 0
	for node: MeshInstance2D in _things.values():
		if node.mesh != null:
			total += (node.mesh as ArrayMesh).surface_get_array_len(0)
	return total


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


## Takes the thing out of its block's drawing while the hands hold it.
func lift(at: Vector2i) -> void:
	var before: Vector2i = _lifted
	_lifted = at
	_redraw(before)
	_redraw(at)


func put_back() -> void:
	lift(NONE)


## Takes the thing out for good. False when it is buried or already gone.
func remove(at: Vector2i) -> bool:
	if not grid.remove(at):
		return false
	if _lifted == at:
		_lifted = NONE
	# The neighbours are at the edge now, so their blocks lose shadow too.
	var stale: Dictionary[Vector2i, bool] = {chunk_of(at): true}
	for side: Vector2i in MountainGrid.SIDES:
		stale[chunk_of(at + side)] = true
	for chunk: Vector2i in stale:
		if _things.has(chunk):
			_fill(chunk)
	return true


func chunk_of(at: Vector2i) -> Vector2i:
	var side: float = grid.rules.chunk_cells
	return Vector2i(floori(at.x / side), floori(at.y / side))


func _wants_simple() -> bool:
	return zoom < grid.rules.simple_zoom


func _covers(at: Vector2i, point: Vector2) -> bool:
	var shape: ThingMesh = ChunkMesh.shape_of(grid, at, false)
	var local: Vector2 = ChunkMesh.pose(grid, at).affine_inverse() * point
	return ChunkMesh.kind_of(grid, at).covers(local / shape.scale_by)


## Redraws the block of a cell, if that block is on screen.
func _redraw(at: Vector2i) -> void:
	if at != NONE and _things.has(chunk_of(at)):
		_fill(chunk_of(at))


func _build(chunk: Vector2i, simple: bool) -> void:
	if not _things.has(chunk):
		_walls[chunk] = MeshInstance2D.new()
		_wall_layer.add_child(_walls[chunk])
		_things[chunk] = MeshInstance2D.new()
		_things[chunk].use_parent_material = true
		_thing_layer.add_child(_things[chunk])
	_simple[chunk] = simple
	_fill(chunk)


func _fill(chunk: Vector2i) -> void:
	_walls[chunk].mesh = ChunkMesh.wall(grid, chunk)
	_things[chunk].mesh = ChunkMesh.things(grid, chunk, _simple[chunk], _lifted)


## Blocks that overlap the view and hold part of the mountain.
func _visible_chunks() -> Array[Vector2i]:
	var rules: MountainRules = grid.rules
	# One cell of margin, because things overhang their cells.
	var seen: Rect2 = view.grow(rules.cell)
	var low: Vector2i = grid.cell_at(Vector2(seen.position.x, seen.end.y))
	var high: Vector2i = grid.cell_at(Vector2(seen.end.x, seen.position.y))
	var first: Vector2i = chunk_of(low.max(Vector2i.ZERO))
	var last: Vector2i = chunk_of(high.min(Vector2i(rules.columns - 1, rules.rows - 1)))
	var result: Array[Vector2i] = []
	for row: int in range(first.y, last.y + 1):
		# The face only leans right, so a block left of it in its bottom row is (nearly) all air.
		var face: int = grid.face(row * rules.chunk_cells) - rules.face_jitter
		for column: int in range(first.x, last.x + 1):
			if (column + 1) * rules.chunk_cells > face:
				result.append(Vector2i(column, row))
	return result
