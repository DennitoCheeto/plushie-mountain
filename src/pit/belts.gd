class_name Belts
extends RefCounted
## The conveyor belts (spec 06 §5). Once one is bought, the builders lay a home belt on the
## ground from the top of the shaft to the press (`home_x` to `press_x`), and a second one beside
## it. Whatever comes up the shaft (`drop_home`) and whatever the ground's haulers leave at its end
## rides home on its own; at the press it comes off (`take_arrived`). A belt carries at most
## `per_second` things a second; what does not fit waits in a growing pile at its end.
## In era 3 belts also run along the levels, from near the work face to the shaft, where what they
## carry goes onto the lift (below) or the home belt (the ground). The builders put one up on a
## level where haulers carry loads, lengthen it as the face moves on and take it down once nobody
## uses it.
## Spec 07 §6: the first belt home comes in era 1, hand-cranked and slow; the Conveyor belt (era 2)
## puts a motor on it, and its next levels lay a second and a third. Wider belts carry two lanes.
## In era 3 the junk pipe runs from the deepest lift stop up the side of the shaft to the home belts'
## pile: it sucks up what waits at every lift stop on its way, past the lifts.
## Pure logic: what lies on a belt is whatever the caller dropped (the game drops drawings of
## things). `Main` runs it; `Conveyors` draws it.

## A saved belt has at most this many lanes (`PitRules.most_lanes` may be fewer).
const MOST_LANES: int = 10

## The builders add a lane or a belt home on this much ground left of where the home belts start.
const GROW_SITE: float = 160.0
## The machines whose new levels let what waits rush through (`Growth.rush`).
const RUSHERS: Array[StringName] = [&"belt", &"depth_belts", &"lift", &"pipe"]

var pit: Pit
var lifts: Lifts
var grid: MountainGrid
## Where the home belts end: over the press.
var press_x: float
## The home belts and the belts along the levels, in the order they were put up.
var all: Array[Belt] = []
## What waits at the start of the home belts, first dropped first (they share it).
var home_pile: Array = []
## True when no more may wait there (`PitRules.waiting_most`).
var home_full: bool:
	get:
		return home_pile.size() >= pit.rules.waiting_most

## True once the belts have a motor (the Conveyor belt, era 2); before, the one belt is cranked by
## hand and runs at `belt_crank_factor` of the speed.
var has_motor: bool:
	get:
		return pit.gear.machines.bonus(&"belts") > 0.0
## How much further the face is than the belt along it reaches, on the level where that is most
## (`short_by`); 0 while every belt along a level reaches its face.
var most_short: float:
	get:
		var most_missing: float = 0.0
		for belt: Belt in all:
			if not belt.home and belt.is_running():
				most_missing = maxf(most_missing, short_by(belt.level))
		return most_missing

## Things the home belts have brought to the press in all (the flow bar, `Flow`).
var brought: int = 0
## Things the belts along the levels have brought to the shaft in all (the Work page, `WorkLog`).
var brought_along: int = 0
## What shoots up the junk pipe, by the level it came in at: each stream moves as one, like the things
## on a belt, its mouth at 0 (from the bottom of the pit thousands are on their way, spec 08 §5).
var streams: Dictionary[int, BeltLane] = {}
## The same thing by thing, the level each came in at and how far along the pipe from there it is.
## Slow: for saving and tests.
var piped: Array:
	get:
		var all_things: Array = []
		for level: int in streams:
			all_things.append_array(streams[level].things())
		return all_things
var piped_from: PackedByteArray:
	get:
		var levels_of: PackedByteArray = []
		for level: int in streams:
			for i: int in streams[level].count():
				levels_of.append(level)
		return levels_of
var piped_at: PackedFloat32Array:
	get:
		var spots: PackedFloat32Array = []
		for level: int in streams:
			var length: float = BeltLane.length_of(pipe_path(level))
			for spot: float in streams[level].spots():
				spots.append(length - spot)
		return spots
## Things the pipe has brought up in all (the flow bar counts them with the lifts).
var pumped: int = 0
## Sets loads down beside the depth belts and catches what falls onto them (#183).
var loader: BeltLoader

## What came to the belts lately (the belt loader counts what it sets down there).
var intake: BeltIntake = BeltIntake.new()
## For how long each machine has been backed up without a break: the home belts are -1, a belt along a
## level its level, the lifts and pipe -2.
var _backed: Dictionary[int, float] = {}
## Things the pipe may still suck in (it sucks `pipe_rate` a second).
var _pipe_due: float = 0.0
## What came off the home belts at the press since the last `take_arrived`.
var _arrived: Array = []
## The levels where haulers carried loads since the last `tick`.
var _worked: Dictionary[int, bool] = {}


func _init(new_pit: Pit, new_lifts: Lifts, new_grid: MountainGrid, new_press_x: float) -> void:
	pit = new_pit
	lifts = new_lifts
	grid = new_grid
	press_x = new_press_x
	loader = BeltLoader.new(self)
	pit.growth.grown.connect(_rush.unbind(1))
	pit.gear.machines.leveled.connect(_on_leveled)


func _on_leveled(id: StringName) -> void:
	if id in RUSHERS:
		_rush()


## A limit was lifted: the heaps waiting at the belts and lift stops rush through (spec 08b §3).
func _rush() -> void:
	pit.growth.rush(_waiting())


## How many things wait at all belts and lift stops together.
func _waiting() -> int:
	var count: int = home_pile.size() + lifts.waiting()
	for belt: Belt in all:
		count += belt.pile.size()
	return count


## How many home belts there are: the hand-cranked belt (era 1), or the Conveyor belt's levels (the
## `belts` bonus: one with a motor, a second, a third), and those the builders added by themselves
## (`Growth.BELT`, spec 08b §4).
func most() -> int:
	var count: int = roundi(pit.gear.machines.bonus(&"belts"))
	if pit.gear.machines.bonus(&"crank_belt") > 0.0:
		count = maxi(count, 1)
	if count > 0:
		count += pit.growth.of(Growth.BELT)
	return mini(count, pit.rules.belt_spots)


## How many lanes every belt has side by side (Wider belts: two), and one more for every lane the
## builders added by themselves (`Growth.LANE`), up to `PitRules.most_lanes`.
func lanes() -> int:
	var bought: int = 1 + roundi(pit.gear.machines.bonus(&"belt_lanes"))
	var most_wide: int = clampi(pit.rules.most_lanes, bought, MOST_LANES)
	return mini(bought + pit.growth.of(Growth.LANE), most_wide)


## True once there are belts along the levels (era 3).
func along_levels() -> bool:
	return pit.gear.machines.bonus(&"depth_belts") > 0.0


## How fast the belts run, in pixels per second (the `belt_speed` factor: Faster belts; slower
## while cranked by hand).
func speed() -> float:
	var crank: float = 1.0 if has_motor else pit.rules.belt_crank_factor
	return pit.rules.belt_speed * pit.gear.machines.factor(&"belt_speed") * crank


## How many things one belt carries a second, all its lanes: the limit you can see on its sign.
func per_second() -> float:
	return speed() / pit.rules.belt_gap * lanes()


## How many things all running home belts carry to the press a second (the flow bar's belt limit).
func home_per_second() -> float:
	var running: int = 0
	for belt: Belt in all:
		running += int(belt.home and belt.is_running())
	return running * per_second()


## How many things the junk pipe sucks up a second (the `pipe` bonus; 0: there is none), more for
## every stronger pump the builders put in by themselves (`Growth.PUMP`).
func pipe_rate() -> float:
	return pit.gear.machines.bonus(&"pipe") * pit.growth.factor(Growth.PUMP)


## The deepest level the junk pipe sucks from: the deepest the lifts stop at (what waits at a stop
## goes up the pipe and the lifts alike); -1 while there is no pipe or no such level.
func pipe_level() -> int:
	if pipe_rate() <= 0.0:
		return -1
	for level: int in range(pit.levels() - 1, 0, -1):
		if lifts.reaches(level):
			return level
	return -1


## The way something sucked in at `level`'s lift stop goes up the junk pipe, in world points:
## sideways into the tube at the side of the shaft, up it, high over the lift frames, and down over
## the home belts' pile (its mouth, the last point). Without `level`: the whole pipe, from
## `pipe_level`. Empty while there is no pipe.
func pipe_path(level: int = -1) -> PackedVector2Array:
	if level < 0:
		level = pipe_level()
	if level < 0:
		return PackedVector2Array()
	var cell: float = pit.mountain.cell
	var side: float = pit.shaft_left() + cell * 1.2
	var over: float = pit.level_y(0) - pit.rules.pipe_rise
	var mouth: float = home_x() + 2.0 * cell
	return PackedVector2Array(
		[
			Vector2(lifts.drop_x(), pit.level_y(level) - cell),
			Vector2(side, pit.level_y(level) - cell),
			Vector2(side, over),
			Vector2(mouth, over),
			Vector2(mouth, pit.level_y(0) - 2.0 * cell),
		]
	)


## How far a belt along a level reaches from its left end (the `belt_reach` bonus: Longer belts).
func reach() -> float:
	return pit.rules.belt_reach + pit.gear.machines.bonus(&"belt_reach")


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
	return clampf(_to_face(level), 0.0, reach())


## How much further the face of `level` is than a belt along it reaches now: 0 when it reaches it, or
## so nearly that the builders would not lengthen it (`belt_extend_at`).
func short_by(level: int) -> float:
	var missing: float = _to_face(level) - reach()
	return missing if missing >= pit.rules.belt_extend_at else 0.0


## How long a belt along `level` has to be to end a little before the face.
func _to_face(level: int) -> float:
	return pit.face_x(grid, level) - pit.rules.belt_face_gap - level_left(level)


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


## True when as much waits at the end of `belt` as may (`PitRules.waiting_most`).
func is_full(belt: Belt) -> bool:
	return pile_of(belt).size() >= pit.rules.waiting_most


## The running belt on `level` whose end, where loads go on, is nearest to `x`; null for none.
## A belt along a level counts only while what it carries can go on (a lift stops there, or a home
## belt runs). The belts in `past` do not count.
func nearest(level: int, x: float, past: Array[Belt] = []) -> Belt:
	var best: Belt = null
	for belt: Belt in all:
		if belt.level != level or not belt.is_running() or belt in past:
			continue
		if not belt.home and not _leads_on(level):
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
		intake.came(belt, things.size())


## Leaves `things` at the start of the home belts, for the first with room to take.
func drop_home(things: Array) -> void:
	home_pile.append_array(things)
	intake.came_to(BeltIntake.HOME, things.size())


## Spec 08c §5: the belts run as fast and as wide as what comes to them needs, so that they look full;
## a heap at their start speeds them up until it is gone.
func _fit(delta: float) -> void:
	var rules: PitRules = pit.rules
	intake.tick(delta, rules.belt_fit_seconds)
	var homes: int = 0
	for belt: Belt in all:
		homes += int(belt.home and belt.is_running())
	var full: float = speed()
	for belt: Belt in all:
		var needed: float = intake.coming(belt) * rules.belt_fit_share
		needed += pile_of(belt).size() / rules.belt_drain_seconds
		if belt.home:
			needed /= maxi(homes, 1)
		# Wider before faster: another lane once the ones it has would run at more than half speed.
		var lanes_needed: float = needed * rules.belt_gap / maxf(full * 0.5, 1.0)
		var wide: int = clampi(ceili(lanes_needed), 1, lanes())
		# It does not narrow for every little dip.
		if wide < belt.wide and lanes_needed > belt.wide - 1.2:
			wide = mini(belt.wide, lanes())
		belt.wide = wide
		var wanted_speed: float = needed * rules.belt_gap / wide
		# However little comes, a long belt still brings it home in a while.
		var least: float = maxf(rules.belt_min_speed, belt.length() / rules.belt_ride_seconds)
		belt.speed = clampf(wanted_speed, minf(least, full), full)
		# A heap rushes home flat out (spec 08b §3).
		if not rules.belt_fits or pit.growth.is_rushing():
			belt.speed = full
			belt.wide = lanes()


## The pile at the end of `belt`, where things wait for room on it.
func pile_of(belt: Belt) -> Array:
	return home_pile if belt.home else belt.pile


## Everything that came off the home belts at the press since the last call; the caller counts it.
func take_arrived() -> Array:
	var arrived: Array = _arrived
	_arrived = []
	return arrived


## True while the builders have work on the belts: laying one, lengthening one or taking one down,
## or a lane or a belt home to add (spec 08b §4).
func needs_builders() -> bool:
	return all.any(_being_built) or _growing()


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
	if _growing():
		# A lane or a belt is added where the home belts start.
		spots.append(Vector2(home_x() - GROW_SITE, GROW_SITE))
	return spots


## Spec 08b §4, 08c §5: a machine that stays full grows by itself. The home belts get a lane (or,
## once they have all that fit, one more belt), so do the belts along the depths, the lifts a bigger
## platform and the junk pipe a stronger pump (taking turns while both carry from the lift stops). A
## belt or lift whose outlet is full waits for that.
func _grow_where_full(delta: float) -> void:
	var growth: Growth = pit.growth
	var home_waits: int = home_pile.size() if home_running() else 0
	if _stays_backed_up(-1, home_waits, home_per_second(), delta):
		growth.want(growth.belt_step(lanes(), most()))
	for belt: Belt in all:
		if belt.home:
			continue
		var waits: int = belt.pile.size() if belt.is_running() and _can_unload(belt) else 0
		var lane: bool = growth.belt_step(lanes(), most()) == Growth.LANE
		if _stays_backed_up(belt.level, waits, per_second(), delta) and lane:
			growth.want(Growth.LANE)
	var stops: int = 0 if lifts.top_full else lifts.waiting()
	if _stays_backed_up(-2, stops, lifts.per_second() + pipe_rate(), delta):
		# A bigger platform only helps a lift that goes up full (#183).
		var more_pump: bool = growth.of(Growth.PUMP) <= growth.of(Growth.PLATFORM)
		var pump: bool = pipe_rate() > 0.0 and (more_pump or not lifts.ran_full)
		if pump:
			growth.want(Growth.PUMP)
		elif lifts.ran_full:
			growth.want(Growth.PLATFORM)


## True once `waiting` things have been more than a machine that carries `rate` a second takes in
## `grow_waiting` seconds (or three quarters of all that may wait), for `grow_after` seconds. After
## that it counts anew: the next step waits as long again.
func _stays_backed_up(key: int, waiting: int, rate: float, delta: float) -> bool:
	var most_waiting: float = minf(rate * pit.rules.grow_waiting, pit.rules.waiting_most * 0.75)
	if rate <= 0.0 or waiting <= most_waiting:
		_backed[key] = 0.0
		return false
	_backed[key] = _backed.get(key, 0.0) + delta
	if _backed[key] < pit.rules.grow_after:
		return false
	_backed[key] = 0.0
	return true


## True while the builders add a lane or a belt home.
func _growing() -> bool:
	return pit.growth.is_growing(Growth.LANE) or pit.growth.is_growing(Growth.BELT)


## The builders lay the belts that were bought and the belts along the levels the haulers need; the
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
	if delta > 0.0:
		_fit(delta)
	var lay: float = pit.rules.belt_lay_speed * delta / pit.gear.tree.factor(&"build")
	for belt: Belt in all.duplicate():
		if belt.home:
			_lay_home(belt, lay)
		else:
			_lay_along(belt, lay, delta)
		if belt.is_running() or belt.count() > 0:
			_carry(belt, delta)
	_pump(delta)
	_grow_where_full(delta)
	pit.growth.tick_rush(delta, _waiting())
	pit.growth.tick(delta, pit.gear.tree.factor(&"build"))
	_worked.clear()


## The belts and what lies on and at them: "belts" holds [home, spot, level, build, left, right,
## unused, things, where each lies, pile, lane of each] each, "home_pile" what waits at the home
## belts, "pipe" what shoots up the junk pipe, "pipe_from" the level each came in at and "pipe_at"
## how far along; every thing as
## `id_of(thing)` gives it.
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
					Lifts.ids_of(belt.things(), id_of),
					belt.spots(),
					Lifts.ids_of(belt.pile, id_of),
					belt.lanes_used(),
				]
			)
		)
	return {
		"belts": saved,
		"home_pile": Lifts.ids_of(home_pile, id_of),
		"pipe": Lifts.ids_of(piped, id_of),
		"pipe_at": piped_at,
		"pipe_from": piped_from,
	}


## Takes over what `to_save` saved; `thing_of(id)` makes a thing again (null: it is skipped).
## Broken entries are skipped.
func load_save(data: Dictionary, thing_of: Callable) -> void:
	all.clear()
	var pile: Variant = data.get("home_pile", PackedInt32Array())
	home_pile = Lifts.things_of(pile if pile is PackedInt32Array else PackedInt32Array(), thing_of)
	_load_pipe(data, thing_of)
	for entry: Variant in data.get("belts", []):
		var values: Array = entry if entry is Array else []
		# Saves from before #118 have no lanes: everything lies in the first.
		if values.size() == 10:
			values = values + [PackedByteArray()]
		if values.size() != 11 or not values[7] is PackedInt32Array:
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
		var lanes_of: PackedByteArray = values[10] if values[10] is PackedByteArray else []
		for i: int in mini(ids.size(), spots.size()):
			var thing: Variant = thing_of.call(ids[i])
			if thing != null:
				var lane: int = mini(lanes_of[i], MOST_LANES - 1) if i < lanes_of.size() else 0
				belt.put(thing, clampf(spots[i], 0.0, belt.length()), lane)
		belt.pile = Lifts.things_of(values[9], thing_of)
		all.append(belt)


## Takes over what shot up the junk pipe when it was saved; missing in older saves.
func _load_pipe(data: Dictionary, thing_of: Callable) -> void:
	streams.clear()
	var ids: Variant = data.get("pipe", PackedInt32Array())
	var spots: Variant = data.get("pipe_at", PackedFloat32Array())
	var levels_of: Variant = data.get("pipe_from", PackedByteArray())
	if not ids is PackedInt32Array or not spots is PackedFloat32Array:
		return
	if not levels_of is PackedByteArray:
		return
	for i: int in mini(ids.size(), mini(spots.size(), levels_of.size())):
		var thing: Variant = thing_of.call(ids[i])
		if thing != null:
			suck_in(thing, clampi(levels_of[i], 1, maxi(pit.levels() - 1, 1)), maxf(spots[i], 0.0))


## Puts a thing into the junk pipe at `level`, `along` pixels up it, behind all that came in there.
func suck_in(thing: Variant, level: int, along: float = 0.0) -> void:
	var stream: BeltLane = streams.get_or_add(level, BeltLane.new())
	stream.put(thing, BeltLane.length_of(pipe_path(level)) - along)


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
	if idle and belt.count() == 0 and belt.pile.is_empty():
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
	var step: float = belt.speed * pit.growth.pace() * delta
	belt.run += step
	var off: Array = belt.advance(step, pit.rules.belt_gap, _can_unload(belt), from, belt.wide)
	if off.is_empty():
		return
	if belt.home:
		_arrived.append_array(off)
		brought += off.size()
		return
	brought_along += off.size()
	if belt.level == 0:
		drop_home(off)
	else:
		lifts.drop(belt.level, off)


## The junk pipe moves what is in it up; what reaches its mouth falls onto the home belts' pile. It
## sucks in `pipe_rate` things a second while a home belt runs, each from the lift stop on its way
## where the most wait.
func _pump(delta: float) -> void:
	var up: Array = []
	for level: int in streams:
		streams[level].move(pit.rules.pipe_speed * pit.growth.pace() * delta, 0.0, true, up)
	if not up.is_empty():
		drop_home(up)
		pumped += up.size()
	var deepest: int = pipe_level()
	if deepest < 0 or not home_running():
		_pipe_due = 0.0
		return
	if home_full:
		return
	var rate: float = pipe_rate() * pit.growth.pace()
	# Never more than a moment's worth at once: empty stops do not save up suction.
	_pipe_due = minf(_pipe_due + rate * delta, maxf(1.0, rate * 0.1))
	while _pipe_due >= 1.0:
		var level: int = _fullest_stop(deepest)
		if level < 0:
			break
		_pipe_due -= 1.0
		# Spaced along the pipe by when in this moment each was sucked in.
		suck_in(
			lifts.piles[level].pop_front(), level, _pipe_due / pipe_rate() * pit.rules.pipe_speed
		)


## The lift stop from `deepest` up to level 1 where the most things wait (the deepest of equals);
## -1 when nothing waits at any.
func _fullest_stop(deepest: int) -> int:
	var best: int = -1
	for level: int in range(deepest, 0, -1):
		if lifts.waiting_at(level) > (0 if best < 0 else lifts.waiting_at(best)):
			best = level
	return best


## True when what reaches the left end of `belt` can come off: at the press always, onto a home belt
## while one runs, onto the lift while it stops at the level; both only while there is room for more.
func _can_unload(belt: Belt) -> bool:
	if belt.home:
		return true
	var full: bool = home_full if belt.level == 0 else not lifts.takes(belt.level)
	return _leads_on(belt.level) and not full


## True when a belt along `level` ends where its things go on: at a running home belt (the ground) or
## a lift stop (below).
func _leads_on(level: int) -> bool:
	return home_running() if level == 0 else lifts.reaches(level)


## True when a belt along `level` would help: what it carries can go on at the shaft, and it would
## reach at least `belt_min_length` past the shaft (on the ground the walk over the lift wells alone
## is not worth one).
func _worth_a_belt(level: int) -> bool:
	var past: float = wanted(level) - (pit.shaft_right() - level_left(level))
	return _leads_on(level) and past >= pit.rules.belt_min_length


## True while the builders lay, lengthen or take down `belt`.
func _being_built(belt: Belt) -> bool:
	return belt.build != Pit.Build.UP or belt.extending
