class_name Pit
extends RefCounted
## The quarry in the pit (spec 06 §4, §5): the levels the crew works on, the shaft that joins them
## and the ladders in it. Level 0 is the ground; each level bought lies `level_rows` deeper, the last
## ones `giant_rows` (spec 08 §5, `Depths`), and opens once the builders have dug the shaft down to it.
## The builders put up another ladder when raccoons have to wait for one, up to as many as
## `most_ladders`, and take down one nobody climbs any more (never the first). The lifts beside the
## ladders are `Lifts`. No drawing here (`Shaft` draws it).

## A ladder is standing, being put up, or being taken down.
enum Build { UP, PUTTING_UP, TAKING_DOWN }

## The machine whose levels dig the shaft deeper (data/machines.tres).
const SHAFT: StringName = &"shaft"


## One ladder in the shaft, from the ground down to the deepest open level.
class Ladder:
	## Which of the shaft's spots it stands in (0 by the ground's edge).
	var spot: int
	var build: Build = Build.UP
	## How much of it stands (0..1).
	var share: float = 1.0
	## Seconds since anyone climbed it.
	var unused: float = 0.0
	## The instance ids of who is on it now.
	var climbers: Array[int] = []


var rules: PitRules
var mountain: MountainRules
var gear: Upgrades
## Where the floors of the levels lie.
var depths: Depths
## Oldest first; the first one stands in the shaft for good once it is dug.
var ladders: Array[Ladder] = []
## What the builders added to the belts, lifts and pipe by themselves (spec 08b §4).
var growth: Growth

## Someone found every ladder full since the last `tick`.
var _waiting: bool = false


func _init(new_rules: PitRules, new_mountain: MountainRules, new_gear: Upgrades) -> void:
	rules = new_rules
	mountain = new_mountain
	gear = new_gear
	depths = Depths.new(rules, mountain)
	growth = Growth.new(rules)


## How many levels are open, the ground included: one more for every level node that stands
## (the tree's `levels` bonus).
func levels() -> int:
	return levels_of(gear)


## The same for whoever holds only the `Upgrades`.
static func levels_of(upgrades: Upgrades) -> int:
	return 1 + roundi(upgrades.machines.bonus(&"depths"))


## The row a level's floor lies on: the crew stands on the things below it and digs from it up.
func level_row(level: int) -> int:
	return depths.row(level)


## The world y of a level's floor (the ground line for level 0).
func level_y(level: int) -> float:
	return depths.floor_y(level)


## How far a level's floor lies below the one before, in world units.
func spacing(level: int = 1) -> float:
	return depths.spacing(level)


## The mean depth of the open levels below the ground, in world units (0 while there are none).
func mean_depth() -> float:
	var deep: float = 0.0
	for level: int in range(1, levels()):
		deep += depths.below(level)
	return deep / maxi(levels() - 1, 1)


## The open level whose floor is nearest to this world y.
func level_at(y: float) -> int:
	return clampi(roundi(depths.levels_down(y)), 0, levels() - 1)


## The open level whose floor is the first one at or below this world y: where a thing that comes
## loose there lands.
func level_under(y: float) -> int:
	return clampi(ceili(depths.levels_down(y - mountain.cell * 0.1)), 0, levels() - 1)


## The world x of the shaft's sides: it is dug into the hard ground just in front of the pit.
func shaft_left() -> float:
	return mountain.face_x - mini(mountain.shaft_columns, mountain.apron) * mountain.cell


func shaft_right() -> float:
	return mountain.face_x


## Nothing on a level below the ground goes further left than this (the shaft's far wall).
func left_edge(level: int) -> float:
	return -INF if level == 0 else shaft_left() + mountain.cell * 0.25


## Nothing loose on a level lies further right than this: its work face, where its floor ends. On the
## ground too (spec 08b §6): the heap lies in front of the mountain, never over it.
func right_edge(grid: MountainGrid, level: int) -> float:
	return INF if grid == null else face_x(grid, level) - mountain.cell * 0.5


## The row the shaft is dug down to (0: not dug): the deepest open level.
func shaft_bottom() -> int:
	return level_row(levels() - 1)


## How deep the shaft shows right now, in world y: the deepest open level, and further down while
## the builders dig it to the next one.
func shaft_y() -> float:
	return depths.y_of(levels() - 1 + maxf(digging(), 0.0))


## The world x of a level's work face: the first thing still lying on its floor row.
func face_x(grid: MountainGrid, level: int) -> float:
	return mountain.face_x + grid.face(level_row(level)) * mountain.cell


## How far the shaft is dug towards the next level (0..1), or -1 when nobody digs.
func digging() -> float:
	return gear.machines.progress(SHAFT)


## True once there is a shaft: a level below the ground is open or being dug.
func is_dug() -> bool:
	return levels() > 1 or digging() >= 0.0


## True while the builders have work at the shaft: digging it deeper, a ladder going up or down.
func needs_builders() -> bool:
	if digging() >= 0.0:
		return true
	for ladder: Ladder in ladders:
		if ladder.build != Build.UP:
			return true
	return false


## How many ladders may stand at once (the `ladders` bonus: More ladders).
func most_ladders() -> int:
	return mini(1 + roundi(gear.machines.bonus(&"ladders")), rules.ladder_spots)


## The world x of a ladder spot.
func spot_x(spot: int) -> float:
	var width: float = shaft_right() - shaft_left()
	return shaft_left() + (spot + 0.5) * width / rules.ladder_spots


## Raccoons climb this fast, in pixels per second (the `climb` factor: Quick climbing), never faster
## than the top speed (`ShopRules.climb_top`, spec 07 §7; past it their loads grow instead).
func climb_speed() -> float:
	return rules.climb_speed * minf(gear.machines.factor(&"climb"), gear.rules.climb_top)


## Ladders standing (not being put up or taken down).
func standing() -> int:
	return ladders.filter(func(each: Ladder) -> bool: return each.build == Build.UP).size()


## How many raccoons fit on one ladder: more on a longer one.
func climbers_each() -> int:
	var longer: float = float(-shaft_bottom()) / rules.ladder_rows
	return roundi(rules.ladder_climbers * maxf(longer, 1.0))


## Gets `who` onto the ladder with the most room: its world x, or NAN when every ladder is full
## (then the builders may put up another one).
func enter(who: int) -> float:
	var best: Ladder = null
	var most: int = climbers_each()
	for ladder: Ladder in ladders:
		if ladder.build != Build.UP or ladder.climbers.size() >= most:
			continue
		if best == null or ladder.climbers.size() < best.climbers.size():
			best = ladder
	if best == null:
		_waiting = true
		return NAN
	best.climbers.append(who)
	best.unused = 0.0
	return spot_x(best.spot)


## `who` stepped off its ladder.
func leave(who: int) -> void:
	for ladder: Ladder in ladders:
		ladder.climbers.erase(who)


## The builders work on the ladders for `delta` seconds: the first ladder comes with the shaft,
## another goes up when someone had to wait, and one nobody climbs comes down.
func tick(delta: float) -> void:
	if ladders.is_empty() and (levels() > 1 or digging() >= 0.0):
		var first: Ladder = Ladder.new()
		first.spot = 0
		ladders.append(first)
	var work: float = delta / (rules.ladder_build_seconds * gear.tree.factor(&"build"))
	var gone: Array[Ladder] = []
	for i: int in ladders.size():
		var ladder: Ladder = ladders[i]
		match ladder.build:
			Build.PUTTING_UP:
				ladder.share = minf(1.0, ladder.share + work)
				if ladder.share >= 1.0:
					ladder.build = Build.UP
					ladder.unused = 0.0
			Build.TAKING_DOWN:
				ladder.share -= 2.0 * work
				if ladder.share <= 0.0:
					gone.append(ladder)
			Build.UP:
				ladder.unused = 0.0 if not ladder.climbers.is_empty() else ladder.unused + delta
				if i > 0 and ladder.unused >= rules.ladder_idle_seconds:
					ladder.build = Build.TAKING_DOWN
	for ladder: Ladder in gone:
		ladders.erase(ladder)
	if _waiting and ladders.size() < most_ladders() and not _putting_up():
		var ladder: Ladder = Ladder.new()
		ladder.spot = _free_spot()
		ladder.build = Build.PUTTING_UP
		ladder.share = 0.0
		ladders.append(ladder)
	_waiting = false


## What can be taken on a level: how many of the rows its smashers aim at hold something they can
## take (spec 06 §4: more smashers where the most can be taken).
func work_at(grid: MountainGrid, level: int, reach_rows: int) -> float:
	var work: float = 0.0
	for row: int in range(level_row(level), level_row(level) + reach_rows):
		if Smasher.cell_in_row(grid, row) != Mountain.NONE:
			work += 1.0
	return work


## Shares `count` workers over the levels in proportion to `weights` (the largest remainders get
## the ones left over). With no weight anywhere, all go to level 0.
static func share(weights: PackedFloat32Array, count: int) -> PackedInt32Array:
	var shares: PackedInt32Array = []
	shares.resize(weights.size())
	shares.fill(0)
	var total: float = 0.0
	for weight: float in weights:
		total += maxf(weight, 0.0)
	if weights.is_empty():
		return shares
	if total <= 0.0:
		shares[0] = count
		return shares
	var left: int = count
	var rests: Array[Vector2] = []
	for i: int in weights.size():
		var exact: float = count * maxf(weights[i], 0.0) / total
		shares[i] = floori(exact)
		left -= shares[i]
		rests.append(Vector2(exact - shares[i], -i))
	rests.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a > b)
	for i: int in left:
		shares[-int(rests[i].y)] += 1
	return shares


## Up to `most` moves (x: from level, y: to level) that bring the counts `now` towards `wanted`:
## each from the level with the most too many to the one with the most too few. A level that lacks no
## more than `slack` of what it should have gets nobody.
static func moves(
	now: PackedInt32Array, wanted: PackedInt32Array, most: int, slack: float = 0.0
) -> Array[Vector2i]:
	var counts: PackedInt32Array = now.duplicate()
	var found: Array[Vector2i] = []
	for i: int in most:
		var from: int = -1
		var to: int = -1
		for level: int in counts.size():
			var off: int = counts[level] - wanted[level]
			if off > 0 and (from < 0 or off > counts[from] - wanted[from]):
				from = level
			if off < -slack * wanted[level] and (to < 0 or off < counts[to] - wanted[to]):
				to = level
		if from < 0 or to < 0:
			break
		counts[from] -= 1
		counts[to] += 1
		found.append(Vector2i(from, to))
	return found


## The ladders: [spot, build, share, unused] each, oldest first. Who climbs is not saved: a
## loaded raccoon starts its climb again.
func to_save() -> Array:
	var saved: Array = []
	for ladder: Ladder in ladders:
		saved.append([ladder.spot, ladder.build, ladder.share, ladder.unused])
	return saved


## Takes over what `to_save` saved; broken entries are skipped.
func load_save(data: Array) -> void:
	ladders.clear()
	var taken: Dictionary[int, bool] = {}
	for entry: Variant in data:
		var values: Array = entry if entry is Array else []
		if values.size() != 4:
			continue
		var ladder: Ladder = Ladder.new()
		ladder.spot = int(values[0])
		ladder.build = clampi(int(values[1]), 0, Build.size() - 1) as Build
		ladder.share = clampf(float(values[2]), 0.0, 1.0)
		ladder.unused = maxf(float(values[3]), 0.0)
		if ladder.spot < 0 or ladder.spot >= rules.ladder_spots or taken.has(ladder.spot):
			continue
		taken[ladder.spot] = true
		ladders.append(ladder)


func _putting_up() -> bool:
	for ladder: Ladder in ladders:
		if ladder.build == Build.PUTTING_UP:
			return true
	return false


## The first spot of the shaft without a ladder.
func _free_spot() -> int:
	var spot: int = 0
	while ladders.any(func(each: Ladder) -> bool: return each.spot == spot):
		spot += 1
	return spot
