class_name Belts
extends RefCounted
## The conveyor belts (spec 06 §5). Once the tree has one, the builders lay a home belt on the
## ground from the top of the shaft to the press (`home_x` to `press_x`), and a second one beside
## it. Whatever comes up the shaft (`drop_home`) and whatever the ground's haulers leave at its end
## rides home on its own; at the press it comes off (`take_arrived`). A belt carries at most
## `per_second` things a second; what does not fit waits in a growing pile at its end.
## In era 3 belts also run along the levels, from near the work face to the shaft, where what they
## carry goes onto the lift (below) or the home belt (the ground). The builders put one up on a
## level where haulers carry loads, lengthen it as the face moves on and take it down once nobody
## uses it. Pure logic: what lies on a belt is whatever the caller dropped (the game drops drawings
## of things). `Main` runs it; `Conveyors` draws it.

var pit: Pit
var lifts: Lifts
var grid: MountainGrid
## Where the home belts end: over the press.
var press_x: float
## The home belts and the belts along the levels, in the order they were put up.
var all: Array[Belt] = []
## What waits at the start of the home belts, first dropped first (they share it).
var home_pile: Array = []

## Things the home belts have brought to the press in all (the flow bar, `Flow`).
var brought: int = 0

## What came off the home belts at the press since the last `take_arrived`.
var _arrived: Array = []
## The levels where haulers carried loads since the last `tick`.
var _worked: Dictionary[int, bool] = {}


func _init(new_pit: Pit, new_lifts: Lifts, new_grid: MountainGrid, new_press_x: float) -> void:
	pit = new_pit
	lifts = new_lifts
	grid = new_grid
	press_x = new_press_x


## How many home belts the tree allows (the `belts` bonus: Conveyor belt, and a second one).
func most() -> int:
	return mini(roundi(pit.gear.tree.bonus(&"belts")), pit.rules.belt_spots)


## True once the tree has belts along the levels (era 3).
func along_levels() -> bool:
	return pit.gear.tree.bonus(&"level_belts") > 0.0


## How fast the belts run, in pixels per second (the `belt_speed` factor: Faster belts).
func speed() -> float:
	return pit.rules.belt_speed * pit.gear.tree.factor(&"belt_speed")


## How many things one belt carries a second: the limit you can see on its sign.
func per_second() -> float:
	return speed() / pit.rules.belt_gap


## How far a belt along a level reaches from the shaft (the `belt_reach` bonus: Longer belts).
func reach() -> float:
	return pit.rules.belt_reach + pit.gear.tree.bonus(&"belt_reach")


## The world x where the home belts start: on the ground left of every lift well, with room for the
## pile at their start in between. What the lifts bring up goes there.
func home_x() -> float:
	return lifts.left(pit.rules.lift_spots - 1) - 3.0 * pit.mountain.cell


## Where a belt along `level` ends on the left: at the home belts on the ground, at the lift stop
## below.
func level_left(level: int) -> float:
	return home_x() if level == 0 else lifts.drop_x()


## How long a belt along `level` should be: to a little before the face, at most `reach`.
func wanted(level: int) -> float:
	var to: float = pit.face_x(grid, level) - pit.rules.belt_face_gap
	return clampf(to - level_left(level), 0.0, reach())


## The home belt in `spot`, or null.
func home_belt(spot: int) -> Belt:
	for belt: Belt in all:
		if belt.home and belt.spot == spot:
			return belt
	return null


## The belt along `level`, or null.
func level_belt(level: int) -> Belt:
	for belt: Belt in all:
		if not belt.home and belt.level == level:
			return belt
	return null


## True while a home belt runs: what comes up the shaft rides home.
func home_running() -> bool:
	return all.any(func(belt: Belt) -> bool: return belt.home and belt.is_running())


## A hauler on `level` carries a load (so a belt there would help); called every frame it does.
func note(level: int) -> void:
	_worked[level] = true


## The running belt on `level` whose end, where loads go on, is nearest to `x`; null for none.
## A belt along a level counts only while what it carries can go on (a lift stops there, or a home
## belt runs).
func nearest(level: int, x: float) -> Belt:
	var best: Belt = null
	for belt: Belt in all:
		if belt.level != level or not belt.is_running() or not _can_unload(belt):
			continue
		if best == null or absf(belt.right - x) < absf(best.right - x):
			best = belt
	return best


## Leaves `things` at the end of `belt` (the home belts share the pile at their start).
func put(belt: Belt, things: Array) -> void:
	if belt.home:
		drop_home(things)
	else:
		belt.pile.append_array(things)
		belt.unused = 0.0


## Leaves `things` at the start of the home belts, for the first with room to take.
func drop_home(things: Array) -> void:
	home_pile.append_array(things)


## The pile at the end of `belt`, where things wait for room on it.
func pile_of(belt: Belt) -> Array:
	return home_pile if belt.home else belt.pile


## Everything that came off the home belts at the press since the last call; the caller counts it.
func take_arrived() -> Array:
	var arrived: Array = _arrived
	_arrived = []
	return arrived


## True while the builders have work on the belts: laying one, lengthening one or taking one down.
func needs_builders() -> bool:
	return all.any(_being_built)


## Where the builders work on the belts, on the ground: [x, width] each. A belt below the ground is
## built from the top of the shaft.
func sites() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for belt: Belt in all:
		if not _being_built(belt):
			continue
		if belt.level > 0:
			var from: float = lifts.left(maxi(lifts.all.size(), 1) - 1)
			spots.append(Vector2(from, pit.shaft_right() - from))
		else:
			var end: float = belt.left if belt.home else belt.right
			spots.append(Vector2(end - 60.0, 120.0))
	return spots


## The builders lay the belts the tree allows and the belts along the levels the haulers need; the
## belts carry what lies on them.
func tick(delta: float) -> void:
	while all.filter(func(belt: Belt) -> bool: return belt.home).size() < most():
		_add_home()
	if along_levels():
		for level: int in _worked:
			if level < pit.levels() and level_belt(level) == null and _worth_a_belt(level):
				var added: Belt = Belt.new()
				added.level = level
				added.left = level_left(level)
				added.right = added.left
				all.append(added)
	var lay: float = pit.rules.belt_lay_speed * delta / pit.gear.tree.factor(&"build")
	for belt: Belt in all.duplicate():
		if belt.home:
			_lay_home(belt, lay)
		else:
			_lay_along(belt, lay, delta)
		if belt.is_running() or not belt.things.is_empty():
			_carry(belt, delta)
	_worked.clear()


## The belts and what lies on and at them: "belts" holds [home, spot, level, build, left, right,
## unused, things, where each lies, pile] each, "home_pile" what waits at the home belts; every
## thing as `id_of(thing)` gives it.
func to_save(id_of: Callable) -> Dictionary:
	var saved: Array = []
	for belt: Belt in all:
		(
			saved
			. append(
				[
					belt.home,
					belt.spot,
					belt.level,
					belt.build,
					belt.left,
					belt.right,
					belt.unused,
					Lifts.ids_of(belt.things, id_of),
					belt.at.duplicate(),
					Lifts.ids_of(belt.pile, id_of),
				]
			)
		)
	return {"belts": saved, "home_pile": Lifts.ids_of(home_pile, id_of)}


## Takes over what `to_save` saved; `thing_of(id)` makes a thing again (null: it is skipped).
## Broken entries are skipped.
func load_save(data: Dictionary, thing_of: Callable) -> void:
	all.clear()
	var pile: Variant = data.get("home_pile", PackedInt32Array())
	home_pile = Lifts.things_of(pile if pile is PackedInt32Array else PackedInt32Array(), thing_of)
	for entry: Variant in data.get("belts", []):
		var values: Array = entry if entry is Array else []
		if values.size() != 10 or not values[7] is PackedInt32Array:
			continue
		if not values[8] is PackedFloat32Array or not values[9] is PackedInt32Array:
			continue
		var belt: Belt = Belt.new()
		belt.home = bool(values[0])
		belt.spot = clampi(int(values[1]), 0, pit.rules.belt_spots - 1)
		belt.level = clampi(int(values[2]), 0, pit.levels() - 1)
		if (home_belt(belt.spot) if belt.home else level_belt(belt.level)) != null:
			continue
		belt.build = clampi(int(values[3]), Pit.Build.UP, Pit.Build.TAKING_DOWN) as Pit.Build
		belt.left = float(values[4])
		belt.right = maxf(float(values[5]), belt.left)
		belt.unused = maxf(float(values[6]), 0.0)
		var ids: PackedInt32Array = values[7]
		var spots: PackedFloat32Array = values[8]
		for i: int in mini(ids.size(), spots.size()):
			var thing: Variant = thing_of.call(ids[i])
			if thing != null:
				belt.things.append(thing)
				belt.at.append(clampf(spots[i], 0.0, belt.length()))
		belt.pile = Lifts.things_of(values[9], thing_of)
		all.append(belt)


## A new home belt in the next free spot, laid from the top of the shaft towards the press.
func _add_home() -> void:
	var added: Belt = Belt.new()
	added.home = true
	while home_belt(added.spot) != null:
		added.spot += 1
	added.right = home_x()
	added.left = added.right
	all.append(added)


## A home belt is laid towards the press, and runs once it gets there.
func _lay_home(belt: Belt, lay: float) -> void:
	if belt.build == Pit.Build.UP:
		return
	belt.left = maxf(press_x, belt.left - lay)
	if belt.left <= press_x:
		belt.build = Pit.Build.UP


## A belt along a level runs once it is long enough, is lengthened as the face moves on and is
## taken down when nobody used it for long; once it is gone, what was on it is handed on.
func _lay_along(belt: Belt, lay: float, delta: float) -> void:
	var used: bool = _worked.has(belt.level)
	belt.unused = 0.0 if used else belt.unused + delta
	var idle: bool = belt.unused >= pit.rules.belt_idle_seconds or belt.level >= pit.levels()
	if belt.build == Pit.Build.TAKING_DOWN:
		if used and belt.level < pit.levels():
			belt.build = Pit.Build.PUTTING_UP
		else:
			belt.right = maxf(belt.left, belt.right - 2.0 * lay)
			if belt.right <= belt.left:
				all.erase(belt)
			return
	if idle and belt.things.is_empty() and belt.pile.is_empty():
		belt.build = Pit.Build.TAKING_DOWN
		return
	var goal: float = wanted(belt.level)
	if belt.build == Pit.Build.UP and goal - belt.length() >= pit.rules.belt_extend_at:
		belt.extending = true
	if belt.build == Pit.Build.PUTTING_UP or belt.extending:
		belt.right = minf(belt.left + maxf(goal, belt.length()), belt.right + lay)
		belt.extending = belt.extending and belt.length() < goal
	if (
		belt.build == Pit.Build.PUTTING_UP
		and belt.length() >= minf(pit.rules.belt_min_length, goal)
	):
		belt.build = Pit.Build.UP
		belt.extending = belt.length() < goal


## Moves what lies on a belt; what comes off at a home belt's end arrives at the press, at a level
## belt's end it goes onto the lift there or the home belt.
func _carry(belt: Belt, delta: float) -> void:
	var from: Array = pile_of(belt) if belt.is_running() else []
	var off: Array = belt.advance(speed() * delta, pit.rules.belt_gap, _can_unload(belt), from)
	if off.is_empty():
		return
	if belt.home:
		_arrived.append_array(off)
		brought += off.size()
	elif belt.level == 0:
		drop_home(off)
	else:
		lifts.drop(belt.level, off)


## True when what reaches the left end of `belt` can come off: at the press always, onto a home belt
## while one runs, onto the lift while it stops at the level.
func _can_unload(belt: Belt) -> bool:
	return belt.home or _outlet(belt.level)


## True when what a belt along `level` carries can go on at the shaft: onto a running home belt (the
## ground) or the lift (below).
func _outlet(level: int) -> bool:
	return home_running() if level == 0 else lifts.reaches(level)


## True when a belt along `level` would help: what it carries can go on at the shaft, and it would
## reach at least `belt_min_length` past the shaft (on the ground the walk over the lift wells alone
## is not worth one).
func _worth_a_belt(level: int) -> bool:
	var past: float = wanted(level) - (pit.shaft_right() - level_left(level))
	return _outlet(level) and past >= pit.rules.belt_min_length


## True while the builders lay, lengthen or take down `belt`.
func _being_built(belt: Belt) -> bool:
	return belt.build != Pit.Build.UP or belt.extending
