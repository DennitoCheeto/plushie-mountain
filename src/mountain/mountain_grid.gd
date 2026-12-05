class_name MountainGrid
extends RefCounted
## What is in the mountain. Every column is a stack of things, so nothing can ever float: removing a
## thing drops the ones above it, and a side that is too steep slides. A cell is (column, row); row 0
## lies on the ground. Columns below 0 are the empty ground in front, where things can tumble to.
## Every thing has an id that it keeps wherever it falls. No drawing here.

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var rules: MountainRules
var removed_count: int = 0
## Things that are finds (`FindBook`), by id: the kind of find each one is. They stay in here while
## they lie around or are carried, so that their drawing stays a find, until they are home.
var finds: Dictionary[int, StringName] = {}
## The id of the grandfather clock (heavy), or -1 when this mountain has none.
var clock_id: int = -1
## Goes up whenever anything in the grid moves, so that answers worked out from it can be kept
## until then.
var changes: int = 0

## Ids from the ground up, one list per column, starting at column -rules.apron.
var _stacks: Array[PackedInt32Array] = []
## Columns that may be too steep against a neighbour.
var _unsettled: Dictionary[int, bool] = {}
## Where the front of each row was last found. Taking things out only moves a front further in,
## so it is where to start looking next time; a slide can move it out again and clears this.
var _faces: Dictionary[int, int] = {}


func _init(new_rules: MountainRules) -> void:
	rules = new_rules
	var tall: int = 0
	for column: int in range(-rules.apron, rules.columns):
		var stack: PackedInt32Array = []
		if column >= 0:
			# Often as steep as it can stand, so that digging sets things sliding.
			var critical: bool = noise(Vector2i(column, 0), 1) % 100 < rules.critical_percent
			tall = mini(tall + (rules.max_step if critical else rules.max_step - 1), rules.rows)
			for row: int in tall:
				stack.append(row * rules.columns + column)
		_stacks.append(stack)
	if rules.clock_column >= 0 and rules.clock_column < rules.columns:
		clock_id = id_at(Vector2i(rules.clock_column, height(rules.clock_column) - 1))


## How many things lie in this column. Past the last column the mountain goes on as a wall.
func height(column: int) -> int:
	if column >= rules.columns:
		return rules.rows
	if column < -rules.apron:
		return 0
	return _stacks[column + rules.apron].size()


## The id of the thing in this cell, or -1.
func id_at(at: Vector2i) -> int:
	return _stacks[at.x + rules.apron][at.y] if is_solid(at) else -1


## Where the thing with this id first lay: its look comes from there.
func origin(id: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(id % rules.columns, id / rules.columns)


## Things in the mountain right now.
func count() -> int:
	var total: int = 0
	for stack: PackedInt32Array in _stacks:
		total += stack.size()
	return total


## First column that holds a thing in this row.
func face(row: int) -> int:
	for column: int in range(_faces.get(row, -rules.apron), rules.columns):
		if _stacks[column + rules.apron].size() > row:
			_faces[row] = column
			return column
	return rules.columns


func is_solid(at: Vector2i) -> bool:
	return at.y >= 0 and at.x >= -rules.apron and at.x < rules.columns and at.y < height(at.x)


## True for air. The ground and what lies past the last column are not open.
func is_open(at: Vector2i) -> bool:
	return at.y >= 0 and at.x < rules.columns and not is_solid(at)


## How many things lie between the thing at `at` and open air, the shortest way (diagonal steps
## count as one), at most `most`: 0 when it touches air. Columns are stacks without holes, so the
## heights of the columns around are enough. Past the last column counts as solid, the ground too.
func depth(at: Vector2i, most: int) -> int:
	var nearest: int = most
	for side: int in range(-most - 1, most + 2):
		var column: int = at.x + side
		if column >= rules.columns:
			continue
		var steps: int = maxi(absi(side), height(column) - at.y)
		nearest = mini(nearest, steps - 1)
	return maxi(nearest, 0)


## True for a heavy thing (`ThingBook.heavy`): only a big gremlin, a drill or a golem breaks it
## loose. Like a thing's look, it follows from where the thing first lay, so it needs no saving.
## A find is never heavy; the grandfather clock always is.
func is_heavy(id: int) -> bool:
	if is_clock(id):
		return true
	if id < 0 or finds.has(id):
		return false
	var from: Vector2i = origin(id)
	return from.x >= rules.heavy_first_column and noise(from, 9) % 1000 < rules.heavy_per_mille


## True for the grandfather clock.
func is_clock(id: int) -> bool:
	return id >= 0 and id == clock_id


## True when the thing in this cell can be taken by someone who is `strong` (or not) enough.
func can_take(at: Vector2i, strong: bool) -> bool:
	return is_reachable(at) and (strong or not is_heavy(id_at(at)))


## A thing can be taken when it touches open space on one of its four sides.
func is_reachable(at: Vector2i) -> bool:
	if not is_solid(at):
		return false
	for side: Vector2i in SIDES:
		if is_open(at + side):
			return true
	return false


## Removes the thing for good; the things above drop by one. False when there is none or it is
## buried (unless `even_buried`: a clicked find comes out from anywhere).
func remove(at: Vector2i, even_buried: bool = false) -> bool:
	if not (is_solid(at) if even_buried else is_reachable(at)):
		return false
	_stacks[at.x + rules.apron].remove_at(at.y)
	changes += 1
	removed_count += 1
	_disturb(at.x, _unsettled)
	return true


## True when no side may be too steep.
func is_settled() -> bool:
	return _unsettled.is_empty()


## One wave of sliding: each too steep column lets things off its top tumble one column down, more of
## them the steeper it is, so that fast digging never leaves a cliff standing for long.
## Returns the columns that changed.
func settle_step() -> PackedInt32Array:
	var waiting: Array[int] = []
	waiting.assign(_unsettled.keys())
	waiting.sort()
	var next: Dictionary[int, bool] = {}
	var changed: Dictionary[int, bool] = {}
	for column: int in waiting:
		var to: int = _slide_target(column)
		if to == column:
			continue
		var excess: int = height(column) - height(to) - rules.max_step
		for i: int in ceili(excess / 2.0):
			var last: int = height(column) - 1
			_stacks[to + rules.apron].append(_stacks[column + rules.apron][last])
			_stacks[column + rules.apron].remove_at(last)
			changes += 1
		_faces.clear()
		for moved: int in [column, to]:
			changed[moved] = true
			_disturb(moved, next)
	_unsettled = next
	return PackedInt32Array(changed.keys())


## Everything needed to build this grid again: how tall each column is, the ids from the first
## column's bottom up, what was removed and the columns that may still slide.
func to_save() -> Dictionary:
	var heights: PackedInt32Array = []
	var ids: PackedInt32Array = []
	for stack: PackedInt32Array in _stacks:
		heights.append(stack.size())
		ids.append_array(stack)
	var unsettled: PackedInt32Array = []
	for column: int in _unsettled:
		unsettled.append(column)
	var find_ids: PackedInt32Array = []
	var find_kinds: PackedStringArray = []
	for id: int in finds:
		find_ids.append(id)
		find_kinds.append(finds[id])
	return {
		"heights": heights,
		"ids": ids,
		"removed": removed_count,
		"unsettled": unsettled,
		"find_ids": find_ids,
		"find_kinds": find_kinds,
	}


## Takes over a grid saved by `to_save`. False (and nothing changes) when it does not fit this
## mountain's size.
func load_save(data: Dictionary) -> bool:
	var heights: PackedInt32Array = data.get("heights", PackedInt32Array())
	var ids: PackedInt32Array = data.get("ids", PackedInt32Array())
	if heights.size() != _stacks.size():
		return false
	var total: int = 0
	for tall: int in heights:
		if tall < 0 or tall > rules.rows:
			return false
		total += tall
	if total != ids.size():
		return false
	var next: int = 0
	for i: int in heights.size():
		_stacks[i] = ids.slice(next, next + heights[i])
		next += heights[i]
	removed_count = data.get("removed", 0)
	_faces.clear()
	changes += 1
	_unsettled.clear()
	for column: int in data.get("unsettled", PackedInt32Array()) as PackedInt32Array:
		if column >= -rules.apron and column < rules.columns:
			_unsettled[column] = true
	finds.clear()
	var find_ids: PackedInt32Array = data.get("find_ids", PackedInt32Array())
	var find_kinds: PackedStringArray = data.get("find_kinds", PackedStringArray())
	for i: int in mini(find_ids.size(), find_kinds.size()):
		if find_ids[i] >= 0 and find_ids[i] < rules.columns * rules.rows:
			finds[find_ids[i]] = StringName(find_kinds[i])
	return true


## The cell the thing with this id lies in, or (-1, -1) when it is not in the mountain. Things only
## ever move a column at a time, so the search starts at `near` and works outwards.
func locate(id: int, near: int) -> Vector2i:
	for step: int in rules.columns + rules.apron:
		for column: int in [near - step, near + step]:
			if column < -rules.apron or column >= rules.columns:
				continue
			var at: int = _stacks[column + rules.apron].find(id)
			if at >= 0:
				return Vector2i(column, at)
			if step == 0:
				break
	return Vector2i(-1, -1)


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


## The neighbour that this column's top thing slides to, or the column itself.
func _slide_target(column: int) -> int:
	for to: int in [column - 1, column + 1]:
		if to < -rules.apron or to >= rules.columns:
			continue
		if height(column) - height(to) > rules.max_step:
			return to
	return column


## A column changed: it and its neighbours need a look.
func _disturb(column: int, into: Dictionary[int, bool]) -> void:
	for near: int in [column - 1, column, column + 1]:
		if near >= -rules.apron and near < rules.columns:
			into[near] = true
