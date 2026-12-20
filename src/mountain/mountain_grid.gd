class_name MountainGrid
extends RefCounted
## What is in the mountain and the pit under it. Every column is a stack of things, so nothing can
## ever float: removing a thing drops the ones above it, and a side that is too steep slides. A cell
## is (column, row); row 0 lies on the ground, rows below 0 are the pit (spec 06 §4), which lies
## under every column of the mountain. Columns below 0 are the empty ground in front, where things
## can tumble to; their stacks start on the ground. Every thing has an id that it keeps wherever it
## falls. No drawing here.

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## The hits a big thing took in saves that do not say it.
const OLD_HEAVY_HITS: int = 12
## Keeps the low 32 bits of a number: `noise` works like 32-bit unsigned numbers in a shader.
const LOW_32: int = 0xFFFFFFFF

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
## How many things the untouched mountain and pit hold: the counter counts against this.
var total: int = 0
## The lowest row each column changed from in the last wave of sliding (`settle_step`).
var slid_from: Dictionary[int, int] = {}
## Heavy things that cracked in a long fall in the last wave of sliding (`settle_step`): the column
## each landed in.
var fell_cracked: Dictionary[int, int] = {}
## How many cracks each cracked heavy thing has (spec 07 §6), until it breaks.
var cracks: Dictionary[int, int] = {}
## Heavy things that broke: normal junk from then on, wherever they lie or are carried.
var broken: Dictionary[int, bool] = {}
## How deep the shaft is dug (spec 06 §4): the rows from this one up to the ground are open air in the
## shaft's columns, the last `shaft_columns` of the hard ground in front of the pit. 0: no shaft.
var shaft_bottom: int = 0

## Ids from the bottom up, one list per column, starting at column -rules.apron.
var _stacks: Array[PackedInt32Array] = []
## Columns that may be too steep against a neighbour.
var _unsettled: Dictionary[int, bool] = {}
## Where the front of each row was last found. Taking things out only moves a front further in,
## so it is where to start looking next time; a slide can move it out again (`settle_step`).
var _faces: Dictionary[int, int] = {}
## How many things at the bottom of each column still lie where they first lay: nothing below them
## was ever taken. Things only ever join a column on top, so these are its first ids, and a save
## needs only the ids above them.
var _kept: PackedInt32Array = []
## Things this mountain started with beyond its own shape (in `total`): a mountain from before the
## pit stood a little taller here and there in front (`OldSave`).
var _extra: int = 0

## For `ThingLook`: the number of each thing's picture once worked out (-1: not yet). It follows
## from the id alone (finds are never kept here), and working it out for every thing drawn made
## arriving at the near view slow (spec 07 §4).
var _picture_keys: PackedInt32Array = []


func _init(new_rules: MountainRules) -> void:
	rules = new_rules
	var tall: PackedInt32Array = _profile()
	for column: int in range(-rules.apron, rules.columns):
		var stack: PackedInt32Array = []
		if column >= 0:
			# The ids of a column from the pit's bottom up: one row's worth apart.
			var things: int = rules.pit_rows + tall[column]
			stack = PackedInt32Array(range(column, column + things * rules.columns, rules.columns))
		total += stack.size()
		_stacks.append(stack)
		_kept.append(stack.size())
	if rules.clock_column >= 0 and rules.clock_column < rules.columns:
		clock_id = id_at(Vector2i(rules.clock_column, height(rules.clock_column) - 1))


## The number of the picture of the thing with this id, as remembered by `remember_picture`; -1
## when not yet.
func picture_key(id: int) -> int:
	return -1 if _picture_keys.is_empty() else _picture_keys[id]


func remember_picture(id: int, key: int) -> void:
	if _picture_keys.is_empty():
		_picture_keys.resize(cells())
		_picture_keys.fill(-1)
	_picture_keys[id] = key


## The row the column's stack starts on: the pit's bottom under the mountain, the ground in front.
func floor_row(column: int) -> int:
	return -rules.pit_rows if column >= 0 else 0


## The first row above the column's top thing (its floor when it is empty). Past the last column
## the mountain goes on as a wall.
func height(column: int) -> int:
	if column >= rules.columns:
		return rules.rows
	if column < -rules.apron:
		return 0
	return floor_row(column) + _stacks[column + rules.apron].size()


## The column's ids from its floor up (a copy).
func stack_of(column: int) -> PackedInt32Array:
	return _stacks[column + rules.apron]


## The id of the thing in this cell, or -1.
func id_at(at: Vector2i) -> int:
	if not is_solid(at):
		return -1
	return _stacks[at.x + rules.apron][at.y - floor_row(at.x)]


## How many ids there can be: one for every cell of the mountain and the pit.
func cells() -> int:
	return rules.columns * (rules.rows + rules.pit_rows)


## Where the thing with this id first lay: its look comes from there.
func origin(id: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(id % rules.columns, id / rules.columns - rules.pit_rows)


## Things in the mountain right now.
func count() -> int:
	var things: int = 0
	for stack: PackedInt32Array in _stacks:
		things += stack.size()
	return things


## First column that holds a thing in this row.
func face(row: int) -> int:
	for column: int in range(_faces.get(row, -rules.apron), rules.columns):
		if is_solid(Vector2i(column, row)):
			_faces[row] = column
			return column
	return rules.columns


func is_solid(at: Vector2i) -> bool:
	return (
		at.x >= -rules.apron
		and at.x < rules.columns
		and at.y >= floor_row(at.x)
		and at.y < height(at.x)
	)


## True for air. The ground (and the pit's walls and bottom) and what lies past the last column are
## not open; the shaft dug into the ground is.
func is_open(at: Vector2i) -> bool:
	if _in_shaft(at):
		return true
	return at.y >= floor_row(at.x) and at.x < rules.columns and not is_solid(at)


## True for a cell of the shaft that is dug out: under the ground, in front of the pit.
func _in_shaft(at: Vector2i) -> bool:
	return at.y < 0 and at.y >= shaft_bottom and _is_shaft_column(at.x)


func _is_shaft_column(column: int) -> bool:
	return column < 0 and column >= -mini(rules.shaft_columns, rules.apron)


## How many things lie between the thing at `at` and open air, the shortest way (diagonal steps
## count as one), at most `most`: 0 when it touches air. Columns are stacks without holes, so the
## heights of the columns around are enough. Past the last column counts as solid, the ground too.
func depth(at: Vector2i, most: int) -> int:
	var nearest: int = most
	# `height` written out: this runs for every thing drawn (spec 07 §4).
	var apron: int = rules.apron
	for side: int in range(-most - 1, most + 2):
		var column: int = at.x + side
		if column >= rules.columns:
			continue
		var tall: int = 0
		if column >= -apron:
			tall = _stacks[column + apron].size() - (rules.pit_rows if column >= 0 else 0)
		var steps: int = maxi(absi(side), tall - at.y)
		if shaft_bottom < 0 and _is_shaft_column(column):
			# The shaft is open from its bottom up to the ground, beside the pit.
			var rows: int = (
				maxi(shaft_bottom - at.y, at.y + 1) if at.y >= 0 or at.y < shaft_bottom else 0
			)
			steps = mini(steps, maxi(absi(side), rows))
		nearest = mini(nearest, steps - 1)
		if nearest <= 0:
			return 0
	return maxi(nearest, 0)


## True for a heavy thing (`ThingBook.heavy`) that has not broken yet: hits only crack it until
## it breaks into normal junk (spec 07 §6). Like a thing's look, being heavy follows from where
## the thing first lay; only cracks and breaks are saved. A find is never heavy; the grandfather
## clock always is. The pit holds more, the deeper.
func is_heavy(id: int) -> bool:
	return _was_heavy(id) and not broken.has(id)


## True for a heavy thing, broken or not.
func _was_heavy(id: int) -> bool:
	if is_clock(id):
		return true
	if id < 0 or finds.has(id):
		return false
	var from: Vector2i = origin(id)
	return from.x >= rules.heavy_first_column and noise(from, 9) % 1000 < heavy_per_mille(from.y)


## How many cracks the heavy thing takes before it breaks.
func _hits_of(id: int) -> int:
	return rules.clock_hits if is_clock(id) else rules.heavy_hits


## How far the heavy thing is cracked through (0 to 1).
func crack_share(id: int) -> float:
	return clampf(float(cracks.get(id, 0)) / maxi(1, _hits_of(id)), 0.0, 1.0)


## Leaves `hits` cracks in the heavy thing; true when that breaks it (it is normal junk from now
## on). Nothing happens to a thing that is not heavy.
func crack(id: int, hits: int) -> bool:
	if not is_heavy(id) or hits <= 0:
		return false
	changes += 1
	var now: int = cracks.get(id, 0) + hits
	if now < _hits_of(id):
		cracks[id] = now
		return false
	cracks.erase(id)
	broken[id] = true
	if not _picture_keys.is_empty():
		# Its picture is normal junk now.
		_picture_keys[id] = -1
	return true


## How many things in a thousand are heavy in this row.
func heavy_per_mille(row: int) -> int:
	if row >= 0 or rules.pit_rows == 0:
		return rules.heavy_per_mille
	@warning_ignore("integer_division")
	return rules.heavy_per_mille + rules.pit_heavy_per_mille * -row / rules.pit_rows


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


## True when your fist gets at the thing in this cell: it touches open space, or only one thing lies
## between (a punch reaches two things deep into a wall, spec 08b §5). Columns have no holes, so their
## heights are enough.
func is_in_fist_reach(at: Vector2i) -> bool:
	if not is_solid(at):
		return false
	for side: int in range(-2, 3):
		var column: int = at.x + side
		if column >= rules.columns:
			continue
		if absi(side) + maxi(0, height(column) - at.y) <= 2 or _in_shaft(Vector2i(column, at.y)):
			return true
	return false


## Removes the thing for good; the things above drop by one. False when there is none or it is
## buried (unless `even_buried`: a clicked find comes out from anywhere).
func remove(at: Vector2i, even_buried: bool = false) -> bool:
	if not (is_solid(at) if even_buried else is_reachable(at)):
		return false
	var index: int = at.y - floor_row(at.x)
	_stacks[at.x + rules.apron].remove_at(index)
	_kept[at.x + rules.apron] = mini(_kept[at.x + rules.apron], index)
	changes += 1
	removed_count += 1
	_disturb(at.x, _unsettled)
	return true


## True when no side may be too steep.
func is_settled() -> bool:
	return _unsettled.is_empty()


## One wave of sliding: each too steep column lets things off its top tumble one column down, more of
## them the steeper it is, so that fast digging never leaves a cliff standing for long. Where a wall much
## taller than its neighbour is left (`MountainRules.crumble_step`), it crumbles on in the same wave.
## Returns the columns that changed.
func settle_step() -> PackedInt32Array:
	slid_from.clear()
	fell_cracked = {}
	var waiting: Array[int] = []
	waiting.assign(_unsettled.keys())
	var next: Dictionary[int, bool] = {}
	var changed: Dictionary[int, bool] = {}
	_slide_wave(waiting, next, changed)
	for again: int in rules.crumble_waves:
		waiting.assign(next.keys().filter(_is_wall))
		if waiting.is_empty():
			break
		_slide_wave(waiting, next, changed)
	_unsettled = next
	return PackedInt32Array(changed.keys())


## True when the column slides and stands more than `MountainRules.crumble_step` higher than where to.
func _is_wall(column: int) -> bool:
	return height(column) - height(_slide_target(column)) > rules.crumble_step


## The too steep ones of the columns `waiting` slide once. Those to look at again go into `next`, those
## that changed into `changed`.
func _slide_wave(
	waiting: Array[int], next: Dictionary[int, bool], changed: Dictionary[int, bool]
) -> void:
	waiting.sort()
	for column: int in waiting:
		var to: int = _slide_target(column)
		if to == column:
			continue
		var excess: int = height(column) - height(to) - rules.max_step
		slid_from[to] = mini(slid_from.get(to, height(to)), height(to))
		var top: int = height(to)
		var from_stack: PackedInt32Array = _stacks[column + rules.apron]
		for i: int in mini(ceili(excess / 2.0), from_stack.size()):
			var last: int = from_stack.size() - 1
			# A heavy thing falling a long way cracks when it lands (spec 07 §6).
			var fall: int = floor_row(column) + last - height(to)
			if fall >= rules.fall_crack_rows and is_heavy(from_stack[last]):
				crack(from_stack[last], rules.fall_cracks)
				fell_cracked[from_stack[last]] = to
			_stacks[to + rules.apron].append(from_stack[last])
			from_stack.remove_at(last)
			_kept[column + rules.apron] = mini(_kept[column + rules.apron], last)
			changes += 1
		_stacks[column + rules.apron] = from_stack
		slid_from[column] = mini(slid_from.get(column, height(column)), height(column))
		# What landed on `to` may be the new front of its rows; every other front stays or moves in.
		for row: int in range(top, height(to)):
			if _faces.get(row, to) > to:
				_faces[row] = to
		for moved: int in [column, to]:
			changed[moved] = true
			_disturb(moved, next)


## Everything needed to build this grid again. A column keeps its first things where they were
## until someone digs below them, so each column is saved as how many of those are still there
## plus the ids above them: small, even for a mountain of millions.
func to_save() -> Dictionary:
	var kept: PackedInt32Array = []
	var tail_sizes: PackedInt32Array = []
	var tails: PackedInt32Array = []
	for i: int in _stacks.size():
		var stack: PackedInt32Array = _stacks[i]
		var untouched: int = _kept[i]
		kept.append(untouched)
		tail_sizes.append(stack.size() - untouched)
		tails.append_array(stack.slice(untouched))
	var unsettled: PackedInt32Array = []
	for column: int in _unsettled:
		unsettled.append(column)
	var find_ids: PackedInt32Array = []
	var find_kinds: PackedStringArray = []
	for id: int in finds:
		find_ids.append(id)
		find_kinds.append(finds[id])
	var crack_ids: PackedInt32Array = []
	var crack_hits: PackedInt32Array = []
	for id: int in cracks:
		crack_ids.append(id)
		crack_hits.append(cracks[id])
	var broken_ids: PackedInt32Array = []
	for id: int in broken:
		broken_ids.append(id)
	return {
		"crack_ids": crack_ids,
		"crack_hits": crack_hits,
		"heavy_hits": rules.heavy_hits,
		"broken": broken_ids,
		"kept": kept,
		"tail_sizes": tail_sizes,
		"tails": tails,
		"removed": removed_count,
		"unsettled": unsettled,
		"find_ids": find_ids,
		"find_kinds": find_kinds,
		"clock": clock_id,
		"extra": _extra,
	}


## Takes over a grid saved by `to_save`. False (and nothing changes) when it does not fit this
## mountain's size, or comes from a game before the pit.
func load_save(data: Dictionary) -> bool:
	var kept: PackedInt32Array = data.get("kept", PackedInt32Array())
	var tail_sizes: PackedInt32Array = data.get("tail_sizes", PackedInt32Array())
	var tails: PackedInt32Array = data.get("tails", PackedInt32Array())
	if kept.size() != _stacks.size() or tail_sizes.size() != _stacks.size():
		return false
	var deepest: int = rules.rows + rules.pit_rows
	var all_tails: int = 0
	for i: int in kept.size():
		var room: int = deepest if i >= rules.apron else rules.rows
		if kept[i] < 0 or tail_sizes[i] < 0 or kept[i] + tail_sizes[i] > room:
			return false
		if i < rules.apron and kept[i] > 0:
			return false
		all_tails += tail_sizes[i]
	if all_tails != tails.size():
		return false
	var next: int = 0
	for i: int in kept.size():
		var column: int = i - rules.apron
		var stack: PackedInt32Array = []
		if kept[i] > 0:
			stack = PackedInt32Array(range(column, column + kept[i] * rules.columns, rules.columns))
		stack.append_array(tails.slice(next, next + tail_sizes[i]))
		next += tail_sizes[i]
		_stacks[i] = stack
		_kept[i] = kept[i]
	removed_count = data.get("removed", 0)
	var extra: int = maxi(0, data.get("extra", 0))
	total += extra - _extra
	_extra = extra
	var clock: int = data.get("clock", clock_id)
	if clock >= -1 and clock < cells():
		clock_id = clock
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
		if find_ids[i] >= 0 and find_ids[i] < cells():
			finds[find_ids[i]] = StringName(find_kinds[i])
	# Saves from before spec 07 have no cracks: nothing cracked yet.
	cracks.clear()
	broken.clear()
	var crack_ids: PackedInt32Array = data.get("crack_ids", PackedInt32Array())
	var crack_hits: PackedInt32Array = data.get("crack_hits", PackedInt32Array())
	# Before spec 08b a big thing took 12 hits: every crack counts for as much of it as it did then.
	var saved_hits: int = maxi(1, data.get("heavy_hits", OLD_HEAVY_HITS))
	for i: int in mini(crack_ids.size(), crack_hits.size()):
		if crack_ids[i] >= 0 and crack_ids[i] < cells() and crack_hits[i] > 0:
			cracks[crack_ids[i]] = ceili(float(crack_hits[i]) * rules.heavy_hits / saved_hits)
	for id: int in data.get("broken", PackedInt32Array()) as PackedInt32Array:
		if id >= 0 and id < cells():
			broken[id] = true
	_picture_keys.clear()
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
				return Vector2i(column, floor_row(column) + at)
			if step == 0:
				break
	return Vector2i(-1, -1)


## A repeatable random number (0 to 2^32 - 1) for one cell; `salt` picks independent numbers.
## Plain 32-bit sums and products, so that `far.gdshader` works out exactly the same numbers: keep
## the two in step. Every product stays below 2^63.
func noise(at: Vector2i, salt: int) -> int:
	return MountainGrid.noise_of(at.x, at.y, salt, rules.mountain_seed)


static func noise_of(x: int, y: int, salt: int, seed_number: int) -> int:
	var h: int = x * 374761393 + y * 668265263 + salt * 1103515245 + seed_number * 1597334677
	h &= LOW_32
	h = ((h ^ (h >> 15)) * 739982445) & LOW_32
	h = ((h ^ (h >> 12)) * 695872825) & LOW_32
	return h ^ (h >> 15)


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


## How tall each column of the untouched mountain stands above the ground. It rises from the foot,
## often as steep as it can stand so that digging sets things sliding, and falls away again at the
## back, so that every thing of it is there to dig.
func _profile() -> PackedInt32Array:
	var front: PackedInt32Array = _ramp(1)
	var back: PackedInt32Array = _ramp(3)
	var tall: PackedInt32Array = []
	tall.resize(rules.columns)
	for column: int in rules.columns:
		tall[column] = mini(front[column], back[rules.columns - 1 - column])
	return tall


## Heights rising from the first column, each up to `max_step` above the one before, `salt` picking
## which steps are that steep.
func _ramp(salt: int) -> PackedInt32Array:
	var heights: PackedInt32Array = []
	var tall: int = 0
	for column: int in rules.columns:
		var critical: bool = noise(Vector2i(column, 0), salt) % 100 < rules.critical_percent
		tall = mini(tall + (rules.max_step if critical else rules.max_step - 1), rules.rows)
		heights.append(tall)
	return heights


## The neighbour that this column's top thing slides to, or the column itself.
func _slide_target(column: int) -> int:
	# Only what lies on a column slides: the hard ground in front of the pit never does.
	if _stacks[column + rules.apron].is_empty():
		return column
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
