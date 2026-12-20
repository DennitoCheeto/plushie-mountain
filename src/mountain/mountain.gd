class_name Mountain
extends Node2D
## Draws the mountain and lets things fall. Every thing in view has a pose that can simply move;
## `MountainGrid` says where it belongs, and it falls there. Things of one shape are drawn together
## in a `ThingBatch`. Zoomed far out, `FarMountain` draws the whole mountain as one coarse picture.

## A big slide began: a wave of at least `BIG_SLIDE_COLUMNS` columns slid at once; `at` is the top
## of the middle one. Said once until the mountain has settled again.
signal slid(at: Vector2)
## A heavy thing of this kind cracked at `at` (a hit, a stomp, a long fall); `broke` when that
## broke it into normal junk (spec 07 §6).
signal cracked(at: Vector2, kind: ThingKind, broke: bool)

## No cell: nothing is there.
const NONE: Vector2i = Vector2i(-99999, -99999)
## Things overlap; this many layers keep the order from looking like rows or sorted by shape.
const LAYERS: int = 4
## Cells around the view that are drawn too.
const MARGIN: int = 2
## Lower than any row: from the bottom of a column.
const FLOOR: int = -(1 << 30)
## How far a thing turns while it tumbles sideways.
const TUMBLE: float = 2.4
## A pose that draws nothing, for the thing in the player's hand.
const HIDDEN: Transform2D = Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
## Set on every loose drawing to the id of its thing.
const THING: StringName = &"thing"
## Darkens deeper things and lights the edge (spec 05 §8).
const SHADE: Shader = preload("res://src/mountain/shade.gdshader")
## A hit thing jumps: how many art pixels up it is in each step of its jump.
const JUMP: PackedInt32Array = [1, 2, 2, 1]
## A heavy thing shakes instead: art pixels to the side in each step.
const SHAKE: PackedInt32Array = [1, -1, 1, -1, 1, -1, 0]
## How long each step of a jump or a shake shows.
const JOLT_STEP_SECONDS: float = 0.05
## Arriving at the near view, the things in view are drawn a few columns at a time, at most this
## long each frame (microseconds); the far picture shows until all are drawn. Drawing a late
## game's 17,000 things at once froze the game for 0.7 s (spec 07 §4).
const FILL_USEC: int = 6000
## A wave of sliding this many columns wide or wider is a big slide (`slid`).
const BIG_SLIDE_COLUMNS: int = 8


## A thing in view: where it is drawn right now, and in which batch and slot.
class Drawn:
	var pose: Transform2D
	## The cell it lies in or is falling to.
	var cell: Vector2i
	var batch: ThingBatch
	var slot: int
	## It has had its try at bonking a gremlin.
	var spent: bool = false
	## How it is drawn where it lies (`ThingLook.look`).
	var look: Color


var grid: MountainGrid
## The part of the world the player can see; change it with `set_view`.
var view: Rect2 = Rect2(0, 0, 1920, 1080)
## The whole mountain as one coarse picture, shown instead of the things when zoomed out.
var far: FarMountain
## True while things are drawn one by one; false when zoomed out.
var detailed: bool = true

var _wall: ShadowWall
var _marks: CrackMarks
var _layers: Array[Node2D] = []
## The batches of each layer, by shape.
var _batches: Array[Dictionary] = []
var _drawn: Dictionary[int, Drawn] = {}
## Where each moving thing is heading, and how fast it falls.
var _goals: Dictionary[int, Transform2D] = {}
var _speeds: Dictionary[int, float] = {}
## This thing is in the player's hand, so it is not drawn here.
var _lifted: int = -1
var _wait: float = 0.0
## A big slide was said (`slid`) since the mountain last settled.
var _slide_said: bool = false
## The rows below this one are drawn in the columns in view.
var _top: int = 0
## How long each jumping or shaking thing has been at it.
var _jolts: Dictionary[int, float] = {}
## Columns whose things may lie deeper or shallower now, and each column's height when its
## neighbours' looks were last worked out.
var _reshade: Dictionary[int, bool] = {}
var _heights: Dictionary[int, int] = {}
## Columns that lost things since their drawings were last brought in line, with the lowest row
## that changed. A mega hit takes dozens of things from a few columns at once; lining each column
## up once per frame instead of once per thing kept such frames from stuttering.
var _dirty: Dictionary[int, int] = {}
## How many things each of those columns lost: so far at most can a drawing have dropped.
var _dropped: Dictionary[int, int] = {}
## The rows from this one up are drawn in the columns in view (the pit goes far below the view).
## Drawings are kept only inside the view's columns and rows: whatever drops out is undrawn.
var _bottom: int = 0
## Columns in view whose things are not all drawn yet, with the lowest row that waits (`FILL_USEC`).
var _unfilled: Dictionary[int, int] = {}
## Arriving from the far view: the far picture shows until everything in view is drawn.
var _arriving: bool = false
## Cracks were drawn last frame.
var _marks_shown: bool = false
## The circle `_cells_within` last worked out (x, y: its centre, z: its radius) and its cells.
var _circle: Vector3 = Vector3.INF
var _circle_cells: Array[Vector2i] = []


func _init(rules: MountainRules) -> void:
	grid = MountainGrid.new(rules)
	far = FarMountain.new(grid)
	far.visible = false
	add_child(far)
	_wall = ShadowWall.new(grid)
	# Nothing is drawn yet.
	_wall.last_column = _wall.first_column - 1
	add_child(_wall)
	var shading: ShaderMaterial = ShaderMaterial.new()
	shading.shader = SHADE
	shading.set_shader_parameter(&"shades", PixelArt.texture(PixelArt.SHADES))
	shading.set_shader_parameter(&"steps", float(PixelArt.SHADE_STEPS))
	for i: int in LAYERS:
		var layer: Node2D = Node2D.new()
		layer.material = shading
		add_child(layer)
		_layers.append(layer)
		_batches.append({})
	_marks = CrackMarks.new(self)
	add_child(_marks)


func _ready() -> void:
	_fill_view()
	fill_all()


func _process(delta: float) -> void:
	_fill_some()
	_flush()
	_slide(delta)
	_fall(delta)
	_relook()
	_jolt(delta)
	# Cracks follow their things every frame; once none are left, cleared one last time.
	if not grid.cracks.is_empty() or _marks_shown:
		_marks.queue_redraw()
		_marks_shown = not grid.cracks.is_empty()


## Shows this part of the world: thing by thing when `new_detailed`, else as the coarse picture.
func set_view(new_view: Rect2, new_detailed: bool) -> void:
	_flush()
	if new_view == view and new_detailed == detailed:
		return
	view = new_view
	detailed = new_detailed
	if is_inside_tree():
		_fill_view()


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


## What a fist pointed at `point` shakes before its punch: the nearest heavy thing within `radius`, so
## that a big circle hits the big things too (spec 08b §5); without one the thing drawn under the
## pointer, else the nearest one in the circle. Only what lies still and the fist gets at
## (`MountainGrid.is_in_fist_reach`); NONE when that is nothing.
func aim(point: Vector2, radius: float) -> Vector2i:
	var heavy: Vector2i = _heavy_near(point, radius)
	if heavy != NONE:
		return heavy
	var under: Vector2i = pick(point)
	if under != NONE and _can_grab(under):
		return under
	for at: Vector2i in _cells_within(point, radius):
		if _can_grab(at):
			return at
	return NONE


## The nearest heavy thing within `radius` of `point` that the fist gets at, or NONE. It only looks
## along the surface: a big circle is mostly filled with buried things.
func _heavy_near(point: Vector2, radius: float) -> Vector2i:
	var best: Vector2i = NONE
	var nearest: float = radius
	var from: Vector2i = grid.cell_at(point + Vector2(-radius, radius))
	var to: Vector2i = grid.cell_at(point + Vector2(radius, -radius))
	for column: int in range(from.x, to.x + 1):
		var lowest: int = grid.height(column)
		for side: int in [-2, -1, 1, 2]:
			lowest = mini(lowest, grid.height(column + side))
		if column <= 1 and from.y < 0:
			# Beside the shaft every row is open.
			lowest = mini(lowest, from.y)
		for row: int in range(maxi(from.y, lowest - 2), mini(to.y + 1, grid.height(column))):
			var at: Vector2i = Vector2i(column, row)
			var away: float = grid.centre(at).distance_to(point)
			if away <= nearest and grid.is_heavy(grid.id_at(at)) and _can_grab(at):
				best = at
				nearest = away
	return best


## True when anything at all (buried too) lies within `radius` of `point`.
func has_any(point: Vector2, radius: float) -> bool:
	for at: Vector2i in _cells_in_circle(point, radius):
		if grid.is_solid(at):
			return true
	return grid.is_solid(grid.cell_at(point))


func _can_grab(at: Vector2i) -> bool:
	return grid.is_in_fist_reach(at) and is_resting(grid.id_at(at))


## Hides the thing while the hands hold it.
func lift(id: int) -> void:
	_flush()
	put_back()
	_lifted = id
	if _drawn.has(id):
		_drawn[id].batch.place(_drawn[id].slot, HIDDEN)


func put_back() -> void:
	if _drawn.has(_lifted):
		var drawn: Drawn = _drawn[_lifted]
		drawn.batch.place(drawn.slot, drawn.pose)
	_lifted = -1


## A loose drawing of the thing in this cell, lying just as it is drawn now.
func copy_of(at: Vector2i) -> MeshInstance2D:
	var id: int = grid.id_at(at)
	var node: MeshInstance2D = drawing_of(id)
	node.transform = _drawn[id].pose if _drawn.has(id) else ThingLook.pose(grid, id, at)
	return node


## A loose drawing of the thing with this id. It knows its id (`THING`) and its kind
## (`Debris.KIND`), so that the press knows its worth and a save can draw it again.
func drawing_of(id: int) -> MeshInstance2D:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.mesh = ThingLook.shape_of(grid, id).mesh()
	node.set_meta(THING, id)
	node.set_meta(Debris.KIND, ThingLook.kind_of(grid, id).id)
	return node


## Takes the thing out for good, and what lay on it starts to fall. False when it is buried (unless
## `even_buried`).
func remove(at: Vector2i, even_buried: bool = false) -> bool:
	var id: int = grid.id_at(at)
	if not grid.remove(at, even_buried):
		return false
	if _lifted == id:
		_lifted = -1
	_undraw(id)
	if _dirty.is_empty():
		_flush.call_deferred()
	_dirty[at.x] = mini(_dirty.get(at.x, at.y), at.y)
	_dropped[at.x] = _dropped.get(at.x, 0) + 1
	_wall.queue_redraw()
	return true


## Takes out what can be reached within `radius` of `centre`, nearest first, at most `most` things
## (taking one can bare the next). Each one's kind and a loose drawing of it go to `each`
## (kind: ThingKind, flyer: MeshInstance2D). Heavy things only come loose when `strong`; a `fist` also
## gets at what lies one thing behind those (`MountainGrid.is_in_fist_reach`). Returns how many came
## loose.
func loosen(
	centre: Vector2,
	radius: float,
	most: int,
	each: Callable,
	strong: bool = false,
	fist: bool = false
) -> int:
	# The cells within reach, nearest first, worked out once: looking through the whole circle again
	# for every thing taken froze the game for a moment with the quake fist.
	var spots: Array[Vector2i] = _cells_within(centre, radius).duplicate()
	for taken: int in most:
		var best: Vector2i = NONE
		var i: int = 0
		while i < spots.size():
			if not grid.is_solid(spots[i]):
				# Columns only get shorter here, so an empty cell stays empty.
				spots.remove_at(i)
			elif _comes_loose(spots[i], strong, fist):
				best = spots[i]
				break
			else:
				i += 1
		if best == NONE:
			return taken
		var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(best))
		var flyer: MeshInstance2D = copy_of(best)
		remove(best, fist)
		each.call(kind, flyer)
	return most


func _comes_loose(at: Vector2i, strong: bool, fist: bool) -> bool:
	if not fist:
		return grid.can_take(at, strong)
	return grid.is_in_fist_reach(at) and (strong or not grid.is_heavy(grid.id_at(at)))


## The cells of a piece of the wall (a golem's stomp, spec 08 §4): `tall` rows from `floor_row` up, in
## each the `wide` columns from its front on. Those nearest the foot come first.
func wall_piece(floor_row: int, tall: int, wide: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var fronts: PackedInt32Array = []
	for row: int in range(floor_row, mini(floor_row + tall, grid.rules.rows)):
		fronts.append(grid.face(row))
	for column: int in wide:
		for i: int in fronts.size():
			var at: Vector2i = Vector2i(fronts[i] + column, floor_row + i)
			if grid.is_solid(at):
				cells.append(at)
	return cells


## Brings down the light things in `cells` (of a `wall_piece`), the first `most` of them, buried or
## not; what lies above drops. Each goes to `each`, as in `loosen`. Returns how many.
func break_down(cells: Array[Vector2i], most: int, each: Callable) -> int:
	var light: Array[Vector2i] = cells.filter(
		func(at: Vector2i) -> bool: return grid.is_solid(at) and not grid.is_heavy(grid.id_at(at))
	)
	light = light.slice(0, maxi(0, most))
	# From the top down: taking one moves only what lies above it.
	light.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y)
	for at: Vector2i in light:
		var kind: ThingKind = ThingLook.kind_of(grid, grid.id_at(at))
		var flyer: MeshInstance2D = copy_of(at)
		remove(at, true)
		each.call(kind, flyer)
	return light.size()


## The cells whose middle lies within `radius` of `centre`, nearest first; of two just as near,
## the one higher up first, then the one further in (as it always was). The last circle is kept, as
## a punch asks for the same one to aim and to loosen: read only for the caller.
func _cells_within(centre: Vector2, radius: float) -> Array[Vector2i]:
	var circle: Vector3 = Vector3(centre.x, centre.y, radius)
	if circle == _circle:
		return _circle_cells
	# Sorted by distance, then row, then column, by the engine: a sorting function of our own was
	# most of what a punch cost (#124).
	var keys: PackedVector3Array = []
	for at: Vector2i in _cells_in_circle(centre, radius):
		keys.append(Vector3(grid.centre(at).distance_to(centre), -at.y, -at.x))
	keys.sort()
	var spots: Array[Vector2i] = []
	for key: Vector3 in keys:
		spots.append(Vector2i(roundi(-key.z), roundi(-key.y)))
	_circle = circle
	_circle_cells = spots
	return spots


## The same cells in no order that matters.
func _cells_in_circle(centre: Vector2, radius: float) -> Array[Vector2i]:
	var cells: int = ceili(radius / grid.rules.cell)
	var middle: Vector2i = grid.cell_at(centre)
	var spots: Array[Vector2i] = []
	for row: int in range(middle.y - cells, middle.y + cells + 1):
		for column: int in range(middle.x - cells, middle.x + cells + 1):
			var at: Vector2i = Vector2i(column, row)
			if grid.centre(at).distance_to(centre) <= radius:
				spots.append(at)
	return spots


## Leaves `hits` cracks in the heavy thing in this cell (spec 07 §6). True when that breaks it: it
## is normal junk from now on, drawn as such where it lies. Nothing happens to light things.
func crack(at: Vector2i, hits: int) -> bool:
	_flush()
	var id: int = grid.id_at(at)
	if not grid.is_heavy(id):
		return false
	var kind: ThingKind = ThingLook.big_kind_of(grid, id)
	var broke: bool = grid.crack(id, hits)
	if broke:
		_redraw(id)
	elif _drawn.has(id) and not _goals.has(id):
		_jolts[id] = 0.0
	cracked.emit(grid.centre(at), kind, broke)
	return broke


## The thing in this cell is a find of this kind from now on, and is drawn as one.
func make_find(at: Vector2i, kind: StringName) -> void:
	_flush()
	var id: int = grid.id_at(at)
	grid.finds[id] = kind
	far.mark(at.x)
	_redraw(id)


## Draws the thing again as it is now (it became a find, or broke into junk), where it was.
func _redraw(id: int) -> void:
	if not _drawn.has(id):
		return
	var old: Drawn = _drawn[id]
	var goal: Variant = _goals.get(id)
	var speed: Variant = _speeds.get(id)
	_undraw(id)
	var again: Drawn = _draw_thing(id, old.pose)
	again.cell = old.cell
	again.spent = old.spent
	_set_look(id, again)
	if goal != null:
		_goals[id] = goal
		_speeds[id] = speed


## False while the thing is still on its way down.
func is_resting(id: int) -> bool:
	_flush()
	return not _goals.has(id)


## True when nothing slides or falls any more.
func is_still() -> bool:
	_flush()
	return grid.is_settled() and _goals.is_empty()


func moving_count() -> int:
	_flush()
	return _goals.size()


## How many things are drawn one by one right now.
func drawn_count() -> int:
	_flush()
	return _drawn.size()


## True when the thing is drawn one by one (it is in view and the view is zoomed in).
func is_drawn(id: int) -> bool:
	_flush()
	return _drawn.has(id)


## True when the thing is drawn and not hidden in the player's hand.
func is_shown(id: int) -> bool:
	_flush()
	return _drawn.has(id) and id != _lifted


## Where the thing is drawn right now; only for drawn things.
func drawn_pose(id: int) -> Transform2D:
	_flush()
	return _drawn[id].pose


## Ids of things falling at least `min_speed` fast that have not had their try at bonking.
func falling(min_speed: float) -> PackedInt32Array:
	_flush()
	var found: PackedInt32Array = []
	for id: int in _goals:
		if _speeds[id] >= min_speed and not _drawn[id].spent:
			found.append(id)
	return found


## The falling thing has had its try at bonking.
func spend(id: int) -> void:
	if _drawn.has(id):
		_drawn[id].spent = true


## The things lying within `radius` of `centre` feel a hit: each jumps a little, a heavy one
## shakes.
func jolt(centre: Vector2, radius: float) -> void:
	_flush()
	for at: Vector2i in _cells_in_circle(centre, radius):
		var id: int = grid.id_at(at)
		if _drawn.has(id) and not _goals.has(id) and id != _lifted:
			_jolts[id] = 0.0


## True while the thing jumps or shakes from a hit.
func is_jolting(id: int) -> bool:
	return _jolts.has(id)


## How the thing is drawn where it lies: see `ThingLook.look`. Only for drawn things.
func look_of(id: int) -> Color:
	_flush()
	_relook()
	return _drawn[id].look


## Lets the next wave of sliding happen when its time has come.
func _slide(delta: float) -> void:
	if grid.is_settled():
		_wait = 0.0
		_slide_said = false
		return
	_wait += delta
	if _wait < grid.rules.slide_seconds:
		return
	_wait = 0.0
	var changed: PackedInt32Array = grid.settle_step()
	for id: int in grid.fell_cracked:
		var broke: bool = not grid.is_heavy(id)
		if broke:
			_redraw(id)
		var column: int = grid.fell_cracked[id]
		var landed: Vector2 = grid.centre(Vector2i(column, grid.height(column) - 1))
		cracked.emit(landed, ThingLook.big_kind_of(grid, id), broke)
	for column: int in changed:
		_sync(column, true, grid.slid_from.get(column, grid.floor_row(column)))
	if not changed.is_empty():
		_wall.queue_redraw()
	if changed.size() >= BIG_SLIDE_COLUMNS and not _slide_said:
		_slide_said = true
		var middle: int = changed[floori(changed.size() / 2.0)]
		slid.emit(grid.centre(Vector2i(middle, grid.height(middle))))


func _fall(delta: float) -> void:
	for id: int in _goals.keys():
		var drawn: Drawn = _drawn[id]
		var goal: Transform2D = _goals[id]
		var speed: float = _speeds[id] + grid.rules.gravity * delta
		var left: float = goal.origin.y - drawn.pose.origin.y
		if speed * delta >= left:
			drawn.pose = goal
			_goals.erase(id)
			_speeds.erase(id)
		else:
			var share: float = speed * delta / left
			drawn.pose = Transform2D(
				lerpf(drawn.pose.get_rotation(), goal.get_rotation(), share),
				drawn.pose.origin.lerp(goal.origin, share)
			)
			_speeds[id] = speed
		if id != _lifted:
			drawn.batch.place(drawn.slot, _on_pixels(drawn.pose))


## A falling pose as pixel art shows it: turned by whole quarter turns (it tumbles in steps), on
## whole art pixels.
static func _on_pixels(pose: Transform2D) -> Transform2D:
	var turn: float = snappedf(pose.get_rotation(), PI / 2.0)
	return Transform2D(turn, pose.origin.snapped(Vector2.ONE * PixelArt.ART))


## Moves the jumping and shaking things on, and puts them back down when they are done.
func _jolt(delta: float) -> void:
	for id: int in _jolts.keys():
		var drawn: Drawn = _drawn.get(id)
		var age: float = _jolts[id] + delta
		var steps: int = SHAKE.size() if grid.is_heavy(id) else JUMP.size()
		if drawn == null or _goals.has(id) or id == _lifted or age >= steps * JOLT_STEP_SECONDS:
			_jolts.erase(id)
			if drawn != null and not _goals.has(id) and id != _lifted:
				drawn.batch.place(drawn.slot, drawn.pose)
			continue
		_jolts[id] = age
		drawn.batch.place(drawn.slot, shown_pose(id))


## Where the thing is drawn right now: on whole pixels and quarter turns while it falls, up or to
## the side while it jumps or shakes. Only for drawn things.
func shown_pose(id: int) -> Transform2D:
	var drawn: Drawn = _drawn[id]
	if _goals.has(id):
		return _on_pixels(drawn.pose)
	if not _jolts.has(id):
		return drawn.pose
	var step: int = mini(floori(_jolts[id] / JOLT_STEP_SECONDS), SHAKE.size() - 1)
	var offset: Vector2 = Vector2(0, -JUMP[mini(step, JUMP.size() - 1)])
	if grid.is_heavy(id):
		offset = Vector2(SHAKE[step], 0)
	return drawn.pose.translated(offset * PixelArt.ART)


## Works out again how the things lie in and around the columns that changed (deeper is darker,
## the edge is lit). Only the rows near the surface can change: deeper down every thing lies as
## deep as `ThingLook.DEPTH_STEPS` counts.
func _relook() -> void:
	if _reshade.is_empty():
		return
	var reach: int = ThingLook.DEPTH_STEPS.size()
	var columns: Dictionary[int, bool] = {}
	for changed: int in _reshade:
		for side: int in range(-reach, reach + 1):
			columns[changed + side] = true
	_reshade.clear()
	for column: int in columns:
		if column < _wall.first_column or column > _wall.last_column:
			_heights.erase(column)
			continue
		var lowest: int = grid.height(column)
		for side: int in range(-reach, reach + 1):
			var known: int = _heights.get(column + side, grid.height(column + side))
			lowest = mini(lowest, mini(known, grid.height(column + side)))
		var top: int = mini(grid.height(column), grid.cell_at(view.position).y + MARGIN + 1)
		var from_row: int = maxi(maxi(_bottom, grid.floor_row(column)), lowest - reach - 1)
		for row: int in range(from_row, top):
			var id: int = grid.id_at(Vector2i(column, row))
			var drawn: Drawn = _drawn.get(id)
			if drawn != null:
				_set_look(id, drawn)
	for column: int in columns:
		_heights[column] = grid.height(column)


func _set_look(id: int, drawn: Drawn) -> void:
	var look: Color = ThingLook.look(grid, id, drawn.cell)
	if look != drawn.look:
		drawn.look = look
		drawn.batch.set_look(drawn.slot, look)


## Brings the drawings of the columns that lost things in line with the grid.
func _flush() -> void:
	if _dirty.is_empty():
		return
	var columns: Dictionary[int, int] = _dirty
	var dropped: Dictionary[int, int] = _dropped
	_dirty = {}
	_dropped = {}
	for column: int in columns:
		_sync(column, true, columns[column], dropped[column])


## Brings the drawings of one column in line with the grid, from `from_row` up (what lies below did
## not change). With `falling`, they move there. `dropped` says how many things the column lost
## (-1: none lost, things only slid in or came into view).
func _sync(column: int, falling: bool, from_row: int = FLOOR, dropped: int = -1) -> void:
	far.mark(column)
	_reshade[column] = true
	var lowest: int = maxi(from_row, grid.floor_row(column))
	var in_view: bool = column >= _wall.first_column and column <= _wall.last_column
	if not in_view:
		# Nothing is drawn out of view but what just slid in from a column in view; losing things
		# brings nothing in.
		if dropped < 0:
			for row: int in range(lowest, grid.height(column)):
				_undraw(grid.id_at(Vector2i(column, row)))
		return
	if dropped >= 0:
		# Drawings were all in view; they dropped at most this far.
		lowest = maxi(lowest, _bottom - dropped)
	# Things only ever move down, so what lies above the view needs no drawing yet.
	var top: int = mini(grid.height(column), grid.cell_at(view.position).y + MARGIN + 1)
	for row: int in range(lowest, top):
		var at: Vector2i = Vector2i(column, row)
		var id: int = grid.id_at(at)
		if row < _bottom:
			_undraw(id)
			continue
		var drawn: Drawn = _drawn.get(id)
		if drawn != null and drawn.cell == at:
			continue
		var goal: Transform2D = ThingLook.pose(grid, id, at)
		if drawn == null:
			# A thing that comes into view drops in from just above.
			var above: Vector2 = Vector2(0, -grid.rules.cell) if falling else Vector2.ZERO
			drawn = _draw_thing(id, Transform2D(goal.get_rotation(), goal.origin + above))
		drawn.cell = at
		_set_look(id, drawn)
		var heading: Vector2 = _goals[id].origin if _goals.has(id) else drawn.pose.origin
		if heading.is_equal_approx(goal.origin):
			continue
		var turn: float = -signf(roundf(goal.origin.x - heading.x)) * TUMBLE
		drawn.pose = Transform2D(drawn.pose.get_rotation() + turn, drawn.pose.origin)
		_goals[id] = goal
		if not _speeds.has(id):
			_speeds[id] = 0.0


func _draw_thing(id: int, pose: Transform2D) -> Drawn:
	var shape: ThingMesh = ThingLook.shape_of(grid, id)
	# A find or a heavy thing lies on top of its neighbours, so that it is seen.
	var on_top: bool = grid.finds.has(id) or grid.is_heavy(id)
	var layer: int = LAYERS - 1 if on_top else grid.noise(grid.origin(id), 7) % LAYERS
	var batches: Dictionary = _batches[layer]
	var key: int = shape.get_instance_id()
	if not batches.has(key):
		var batch: ThingBatch = ThingBatch.new(shape.mesh())
		_layers[layer].add_child(batch)
		batches[key] = batch
	var drawn: Drawn = Drawn.new()
	drawn.pose = pose
	drawn.batch = batches[key]
	drawn.slot = drawn.batch.add(id, HIDDEN if id == _lifted else _on_pixels(pose))
	# Not a look any thing can have, so that the first real one is always set.
	drawn.look = Color(-1, -1, -1, -1)
	_drawn[id] = drawn
	return drawn


## The thing is no longer drawn one by one.
func _undraw(id: int) -> void:
	if not _drawn.has(id):
		return
	var drawn: Drawn = _drawn[id]
	var moved: int = drawn.batch.remove(drawn.slot)
	if moved >= 0:
		_drawn[moved].slot = drawn.slot
	_drawn.erase(id)
	_goals.erase(id)
	_speeds.erase(id)
	_jolts.erase(id)


func _covers(at: Vector2i, point: Vector2) -> bool:
	var id: int = grid.id_at(at)
	var local: Vector2 = ThingLook.pose(grid, id, at).affine_inverse() * point
	return ThingLook.kind_of(grid, id).covers(local / ThingLook.shape_of(grid, id).scale_by)


## Draws what came into view and drops the drawings that left it. Only the columns and rows at the
## edges that moved are touched, so that moving the view stays cheap with thousands of things drawn.
func _fill_view() -> void:
	var was_far: bool = _wall.last_column < _wall.first_column
	var old_first: int = _wall.first_column
	var old_last: int = _wall.last_column
	var old_top: int = _top
	var old_bottom: int = _bottom
	_wall.first_column = maxi(grid.cell_at(view.position).x - MARGIN, -grid.rules.apron)
	_wall.last_column = mini(grid.cell_at(view.end).x + MARGIN, grid.rules.columns - 1)
	_top = grid.cell_at(view.position).y + MARGIN + 1
	_bottom = grid.cell_at(view.end).y - MARGIN
	_wall.bottom_row = _bottom
	if not detailed:
		# An empty range: no column is drawn thing by thing.
		_wall.last_column = _wall.first_column - 1
		_drop_all()
		_show_detail()
		return
	if was_far:
		# Everything in view is new: drawn over the next frames, the far picture shows till then.
		_arriving = true
		for column: int in range(_wall.first_column, _wall.last_column + 1):
			_queue(column, _bottom)
		_fill_some()
		_show_detail()
		_wall.queue_redraw()
		return
	for column: int in range(old_first, old_last + 1):
		if column < _wall.first_column or column > _wall.last_column:
			_unfilled.erase(column)
			_undraw_rows(column, old_bottom, old_top)
			continue
		if _top < old_top:
			_undraw_rows(column, _top, old_top)
		if _bottom > old_bottom:
			_undraw_rows(column, old_bottom, _bottom)
	for column: int in range(_wall.first_column, _wall.last_column + 1):
		var was_in: bool = column >= old_first and column <= old_last
		# Drawn over this and the next frames: a zoom slide shows thousands more things at once.
		if not was_in:
			_queue(column, _bottom)
		elif _bottom < old_bottom:
			_queue(column, _bottom)
		elif _top > old_top:
			_queue(column, old_top)
	_wall.queue_redraw()
	_fill_some()
	_show_detail()


## True while things in view are still waiting to be drawn.
func is_filling() -> bool:
	return not _unfilled.is_empty()


## Draws at once what is still waiting to be drawn in view.
func fill_all() -> void:
	for column: int in _unfilled:
		_sync(column, false, _unfilled[column])
	_unfilled.clear()
	_show_detail()


func _queue(column: int, from_row: int) -> void:
	_unfilled[column] = mini(_unfilled.get(column, from_row), from_row)


## Draws waiting columns until `FILL_USEC` is spent.
func _fill_some() -> void:
	if _unfilled.is_empty():
		return
	var start: int = Time.get_ticks_usec()
	for column: int in _unfilled.keys():
		var from_row: int = _unfilled[column]
		_unfilled.erase(column)
		_sync(column, false, from_row)
		if Time.get_ticks_usec() - start > FILL_USEC:
			break
	_show_detail()


## The things one by one; arriving from the far view, the far picture until they are all drawn.
func _show_detail() -> void:
	if _unfilled.is_empty():
		_arriving = false
	var ready: bool = detailed and not _arriving
	far.visible = not ready
	_wall.visible = ready
	for layer: Node2D in _layers:
		layer.visible = ready


## No thing is drawn one by one any more: all at once, as leaving the near view drops thousands.
func _drop_all() -> void:
	for batches: Dictionary in _batches:
		for batch: ThingBatch in batches.values():
			batch.clear()
	_drawn.clear()
	_goals.clear()
	_speeds.clear()
	_jolts.clear()
	_unfilled.clear()


## Drops the drawings of this column in the rows from `from_row` up to `to_row`.
func _undraw_rows(column: int, from_row: int, to_row: int) -> void:
	for row: int in range(
		maxi(from_row, grid.floor_row(column)), mini(to_row, grid.height(column))
	):
		_undraw(grid.id_at(Vector2i(column, row)))
