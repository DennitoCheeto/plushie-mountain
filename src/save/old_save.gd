class_name OldSave
extends RefCounted
## Turns a save from before the pit (spec 04 and 05) into one of the big world (spec 06 §11). The old
## mountain was 400 columns of up to 120 things with no pit; the big one starts at the same place
## with cells of the same size, so an old thing's cell is the same spot in the big mountain. Each old
## column, as it was dug and slid, goes on top of the pit under it, with what the big mountain has
## above the old one's first top; the columns behind are untouched. Every old thing id becomes the id
## of its cell in the big mountain, so what lies around, what is carried, the waiting find and the
## grandfather clock stay what they were, and the counter, the mountain and the rest still add up:
## what was removed still counts.

## The old mountain's height limit (`MountainRules.rows` before the pit).
const ROWS: int = 120


## True for a save whose mountain is in the old form (all ids by column, no pit).
static func is_old(saved: Dictionary) -> bool:
	var mountain: Variant = saved.get("mountain")
	return mountain is Dictionary and (mountain as Dictionary).has("heights")


## A copy of `saved` in today's form, for the untouched big mountain `grid`. Unchanged when it is
## not an old save or does not fit (then the big mountain starts untouched, the rest stays).
static func converted(saved: Dictionary, grid: MountainGrid) -> Dictionary:
	if not is_old(saved):
		return saved
	var old: Dictionary = saved["mountain"]
	var heights: PackedInt32Array = old.get("heights", PackedInt32Array())
	var ids: PackedInt32Array = old.get("ids", PackedInt32Array())
	var columns: int = heights.size() - grid.rules.apron
	var mountain: Dictionary = {}
	if columns > 0 and columns <= grid.rules.columns and _sum(heights) == ids.size():
		mountain = _mountain(old, columns, grid)
	if mountain.is_empty():
		push_warning("The old mountain cannot be read; the big mountain starts untouched.")
		return saved
	var moved: Callable = OldSave.new_id.bind(columns, grid.rules)
	var result: Dictionary = saved.duplicate(true)
	result["mountain"] = mountain
	var loose: Dictionary = result.get("loose", {})
	if loose.has("ids"):
		loose["ids"] = _moved(loose["ids"], moved)
	for key: String in ["loads", "truck_loads", "digger_loads"]:
		var lists: Array = result.get(key, [])
		for i: int in lists.size():
			lists[i] = _moved(lists[i], moved)
	return result


## The big mountain's id of the old thing `id` (the same cell), or -1 when it was no old thing.
static func new_id(id: int, columns: int, rules: MountainRules) -> int:
	if id < 0 or id >= columns * ROWS:
		return -1
	@warning_ignore("integer_division")
	var row: int = id / columns
	return (row + rules.pit_rows) * rules.columns + id % columns


## How tall each old column first stood, worked out as the old game did: from the first column
## up, each up to `max_step` above the one before, with the old game's random numbers.
static func first_heights(columns: int, rules: MountainRules) -> PackedInt32Array:
	var first: PackedInt32Array = []
	var tall: int = 0
	for column: int in columns:
		var number: int = hash(Vector4i(column, 0, 1, rules.mountain_seed))
		var critical: bool = number % 100 < rules.critical_percent
		tall = mini(tall + (rules.max_step if critical else rules.max_step - 1), ROWS)
		first.append(tall)
	return first


## The old mountain as `MountainGrid.to_save` writes the big one; empty when it does not fit.
static func _mountain(old: Dictionary, columns: int, grid: MountainGrid) -> Dictionary:
	var rules: MountainRules = grid.rules
	var first: PackedInt32Array = first_heights(columns, rules)
	var heights: PackedInt32Array = old["heights"]
	var ids: PackedInt32Array = old["ids"]
	var kept: PackedInt32Array = []
	var tail_sizes: PackedInt32Array = []
	var tails: PackedInt32Array = []
	var extra: int = 0
	var next: int = 0
	for i: int in rules.columns + rules.apron:
		var column: int = i - rules.apron
		var big: int = grid.height(column) if column >= 0 else 0
		if column >= columns:
			kept.append(rules.pit_rows + big)
			tail_sizes.append(0)
			continue
		var stack: PackedInt32Array = ids.slice(next, next + heights[i])
		next += heights[i]
		var untouched: int = 0
		if column >= 0:
			while untouched < stack.size() and stack[untouched] == untouched * columns + column:
				untouched += 1
			if untouched > first[column]:
				return {}
			extra += maxi(0, first[column] - big)
			if untouched == stack.size() and untouched == first[column] and big >= untouched:
				# Never dug: the whole big column stands.
				kept.append(rules.pit_rows + big)
				tail_sizes.append(0)
				continue
		var tail: PackedInt32Array = []
		for id: int in stack.slice(untouched):
			tail.append(new_id(id, columns, rules))
		# What the big mountain has above the old one's first top.
		for row: int in range(first[column] if column >= 0 else 0, big):
			tail.append((row + rules.pit_rows) * rules.columns + column)
		kept.append(rules.pit_rows + untouched if column >= 0 else 0)
		tail_sizes.append(tail.size())
		tails.append_array(tail)
	var find_ids: PackedInt32Array = []
	for id: int in old.get("find_ids", PackedInt32Array()) as PackedInt32Array:
		find_ids.append(new_id(id, columns, rules))
	var clock: int = -1
	if rules.clock_column >= 0 and rules.clock_column < columns:
		clock = new_id(
			(first[rules.clock_column] - 1) * columns + rules.clock_column, columns, rules
		)
	return {
		"kept": kept,
		"tail_sizes": tail_sizes,
		"tails": tails,
		"removed": old.get("removed", 0),
		"unsettled": old.get("unsettled", PackedInt32Array()),
		"find_ids": find_ids,
		"find_kinds": old.get("find_kinds", PackedStringArray()),
		"clock": clock,
		"extra": extra,
	}


static func _moved(old_ids: PackedInt32Array, moved: Callable) -> PackedInt32Array:
	var result: PackedInt32Array = []
	for id: int in old_ids:
		var id_now: int = moved.call(id)
		if id_now >= 0:
			result.append(id_now)
	return result


static func _sum(numbers: PackedInt32Array) -> int:
	var all: int = 0
	for each: int in numbers:
		all += each
	return all
