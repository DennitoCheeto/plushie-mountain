class_name Lifts
extends RefCounted
## The lifts in the shaft (spec 06 §5). Once one is bought, the builders hang it in a well next to
## the ladders with a stop at every level (`Lift`), and put up a new stop for every new level.
## Haulers below drop their loads at their level's stop (`drop`); a lift fetches them, carries at most
## `load_limit` per trip up and tips them out at the top (`take_unloaded`). Bears ride it
## (`call_lift`, `lift_of`, `got_off`), and raccoons on a long way (`Gremlin._ride`). Pure logic: what it
## carries is whatever the caller dropped (the game drops drawings of things). `Pit` runs it; `Shaft`
## draws it.

## A platform never holds more than this, however often it grew (#183: it overflowed once).
const MOST_LOAD: float = 1_000_000.0

var pit: Pit
## The lifts, in the order they were put up (each in its own well, `Lift.spot`).
var all: Array[Lift] = []
## What waits at each level's lift stop (by level), first dropped first.
var piles: Dictionary[int, Array] = {}

## Things the lifts have tipped out at the top in all (the flow bar, `Flow`).
var lifted: int = 0
## No room at the top for what the lifts bring up: they stand there loaded until there is (`Shaft`),
## and go down only for riders.
var top_full: bool = false
## True when the last load tipped out at the top filled the platform: only then does a bigger platform
## help (#183: before, it grew while the lift's trips were the limit, until the load overflowed).
var ran_full: bool = false

## What the lifts tipped out at the top since the last `take_unloaded`: [thing, lift spot] each.
var _unloaded: Array = []
## Who waits for a lift (instance id): x the level it waits on, y the level it wants to go to.
var _calls: Dictionary[int, Vector2i] = {}
## Who of them, and of the riders, takes only a raccoon's place (`raccoons_a_rider` in one bear's).
var _small: Dictionary[int, bool] = {}
## Who stepped off a lift since it last asked (`got_off`), and on which level.
var _arrived: Dictionary[int, int] = {}


func _init(new_pit: Pit) -> void:
	pit = new_pit


## How many lifts were bought (the `lifts` bonus: The lift, and a second one).
func most() -> int:
	return mini(roundi(pit.gear.machines.bonus(&"lifts")), pit.rules.lift_spots)


## How many things a platform carries per trip (the `lift_load` bonus: Bigger platform), and bigger
## for every platform the builders added by themselves (`Growth.PLATFORM`, spec 08b §4).
func load_limit() -> int:
	var bought: float = pit.rules.lift_load + pit.gear.machines.bonus(&"lift_load")
	return roundi(minf(bought * pit.growth.factor(Growth.PLATFORM), MOST_LOAD))


## How many things a second all lifts that were bought carry up out of the pit, going to every open
## level as often (so the mean depth counts); 0 without a lift or a level below the ground.
func per_second() -> float:
	if most() == 0 or pit.levels() == 1:
		return 0.0
	var trip: float = 2.0 * pit.mean_depth() / speed() + 2.0 * pit.rules.lift_stop_seconds
	return most() * load_limit() / trip


## How many things wait at all lift stops together.
func waiting() -> int:
	var count: int = 0
	for level: int in piles:
		count += piles[level].size()
	return count


## How fast the lifts go, in pixels per second (the `lift_speed` factor: Fast winch).
func speed() -> float:
	return pit.rules.lift_speed * pit.gear.machines.factor(&"lift_speed")


## The world x of a lift well's left side: the first is dug right next to the ladders, the next
## left of it.
func left(spot: int) -> float:
	return pit.shaft_left() - (spot + 1) * pit.rules.lift_width


## The world x of the middle of a lift's platform.
func middle(spot: int) -> float:
	return left(spot) + pit.rules.lift_width / 2.0


## The world y of a lift's platform floor.
func floor_y(lift: Lift) -> float:
	return pit.depths.y_of(lift.at)


## Where on every level the loads wait for the lifts, and riders get on: the landing by the wells.
func drop_x() -> float:
	return pit.shaft_left() + pit.mountain.cell * 0.5


## True when a lift stops at this level (the ground counts once a lift stands).
func reaches(level: int) -> bool:
	return all.any(func(lift: Lift) -> bool: return lift.reaches(level))


## True while the builders have work on the lifts: one to put up, a stop for a new level, or a
## bigger platform or pump to add (spec 08b §4).
func needs_builders() -> bool:
	var growing: bool = pit.growth.is_growing(Growth.PLATFORM) or pit.growth.is_growing(Growth.PUMP)
	if all.size() < most() or growing:
		return true
	return all.any(
		func(lift: Lift) -> bool: return lift.build != Pit.Build.UP or lift.stops < pit.levels()
	)


## True when a lift stops at `level` and there is room for more at its stop (`waiting_most`).
func takes(level: int) -> bool:
	return waiting_at(level) < pit.rules.waiting_most and reaches(level)


## Leaves `things` at the lift stop of `level`, for a lift to carry up.
func drop(level: int, things: Array) -> void:
	piles.get_or_add(level, []).append_array(things)


## How many things wait at the lift stop of `level`.
func waiting_at(level: int) -> int:
	return piles.get(level, []).size()


## Everything the lifts tipped out at the top since the last call, [thing, the spot of the lift]
## each; the caller lays it down.
func take_unloaded() -> Array:
	var unloaded: Array = _unloaded
	_unloaded = []
	return unloaded


## `who` waits on level `from` for a lift to level `to`; the first lift that stops there with room
## takes it along (then `lift_of` is that lift). A `small` rider (a raccoon) leaves room for others.
func call_lift(who: int, from: int, to: int, small: bool = false) -> void:
	if lift_of(who) == null and not _arrived.has(who):
		_calls[who] = Vector2i(from, to)
		if small:
			_small[who] = true


## `who` does not want to ride any more: no lift takes it along now.
func cancel(who: int) -> void:
	_calls.erase(who)
	if lift_of(who) == null:
		_small.erase(who)


## True when `who` still fits on the platform next to its riders.
func _has_place(lift: Lift, who: int) -> bool:
	var taken: int = 0
	for rider: int in lift.riders:
		taken += 1 if _small.has(rider) else pit.rules.raccoons_a_rider
	var needs: int = 1 if _small.has(who) else pit.rules.raccoons_a_rider
	return taken + needs <= pit.rules.lift_riders * pit.rules.raccoons_a_rider


## The lift `who` rides, or null.
func lift_of(who: int) -> Lift:
	for lift: Lift in all:
		if lift.riders.has(who):
			return lift
	return null


## True when a lift took `who` along: it rides, or stepped off and has not asked where (`got_off`).
func took(who: int) -> bool:
	return _arrived.has(who) or lift_of(who) != null


## The level `who` stepped off a lift on, once (then it is forgotten), or -1.
func got_off(who: int) -> int:
	var level: int = _arrived.get(who, -1)
	_arrived.erase(who)
	return level


## The builders put up the lifts that were bought once there is a shaft, and a stop on each for every
## new level; the lifts run their trips.
func tick(delta: float) -> void:
	if pit.levels() > 1 or pit.digging() >= 0.0:
		while all.size() < most():
			var added: Lift = Lift.new()
			added.spot = all.size()
			all.append(added)
	var work: float = delta / pit.gear.tree.factor(&"build")
	for lift: Lift in all:
		if lift.build != Pit.Build.UP:
			lift.share = minf(1.0, lift.share + work / pit.rules.lift_build_seconds)
			if lift.share >= 1.0:
				lift.build = Pit.Build.UP
				lift.stops = pit.levels()
			continue
		if lift.stops < pit.levels():
			lift.stop_share += work / pit.rules.stop_build_seconds
			if lift.stop_share >= 1.0:
				lift.stops += 1
				lift.stop_share = 0.0
		_run(lift, delta)


## The lifts and the piles at their stops: "lifts" holds [spot, build, share, stops, stop_share, at,
## target, wait, load] each, "piles" [level, things] each, every thing as `id_of(thing)` gives it.
## Who rides is not saved: a loaded bear calls a lift again from the level it got on at.
func to_save(id_of: Callable) -> Dictionary:
	var saved_lifts: Array = []
	for lift: Lift in all:
		saved_lifts.append(
			[
				lift.spot,
				lift.build,
				lift.share,
				lift.stops,
				lift.stop_share,
				lift.at,
				lift.target,
				lift.wait,
				ids_of(lift.load, id_of)
			]
		)
	var saved_piles: Array = []
	for level: int in piles:
		saved_piles.append([level, ids_of(piles[level], id_of)])
	return {"lifts": saved_lifts, "piles": saved_piles}


## Takes over what `to_save` saved; `thing_of(id)` makes a thing again (null: it is skipped).
## Broken entries are skipped.
func load_save(data: Dictionary, thing_of: Callable) -> void:
	all.clear()
	piles.clear()
	var taken: Dictionary[int, bool] = {}
	for entry: Variant in data.get("lifts", []):
		var values: Array = entry if entry is Array else []
		if values.size() != 9 or not values[8] is PackedInt32Array:
			continue
		var lift: Lift = Lift.new()
		lift.spot = int(values[0])
		if lift.spot < 0 or lift.spot >= pit.rules.lift_spots or taken.has(lift.spot):
			continue
		taken[lift.spot] = true
		lift.build = Pit.Build.UP if int(values[1]) == Pit.Build.UP else Pit.Build.PUTTING_UP
		lift.share = clampf(float(values[2]), 0.0, 1.0)
		lift.stops = clampi(int(values[3]), 0, pit.levels())
		lift.stop_share = clampf(float(values[4]), 0.0, 1.0)
		var deepest: int = maxi(lift.stops - 1, 0)
		lift.at = clampf(float(values[5]), 0.0, float(deepest))
		lift.target = clampi(int(values[6]), 0, deepest)
		lift.wait = maxf(float(values[7]), 0.0)
		lift.load = things_of(values[8], thing_of)
		all.append(lift)
	for entry: Variant in data.get("piles", []):
		var values: Array = entry if entry is Array else []
		if values.size() == 2 and values[1] is PackedInt32Array and int(values[0]) > 0:
			drop(int(values[0]), things_of(values[1], thing_of))


## One lift for `delta` seconds: it goes to its stop, stands there loading and unloading, then
## picks where to go next.
func _run(lift: Lift, delta: float) -> void:
	if lift.at != float(lift.target):
		var stop: float = pit.level_y(lift.target)
		var y: float = move_toward(floor_y(lift), stop, speed() * delta)
		lift.at = float(lift.target) if is_equal_approx(y, stop) else pit.depths.levels_down(y)
		if lift.at == float(lift.target):
			_swap(lift)
			lift.wait = pit.rules.lift_stop_seconds
		return
	lift.wait = maxf(0.0, lift.wait - delta)
	if lift.wait > 0.0:
		return
	var next: int = _next_stop(lift)
	if next != lift.target:
		lift.target = next
	elif _swap(lift):
		lift.wait = pit.rules.lift_stop_seconds


## Where a lift standing at its stop goes next: riders to where they go; a load up to the top
## (after taking more here and at the stops on the way while there is room); else to a rider waiting,
## or to the biggest pile no other lift is going for. Its own stop when there is nothing to do.
func _next_stop(lift: Lift) -> int:
	if not lift.riders.is_empty():
		return lift.riders.values()[0]
	var here: int = lift.target
	var stuck: bool = top_full and here == 0 and not lift.load.is_empty()
	if not lift.load.is_empty() and not stuck:
		return _loaded_stop(lift, here)
	for call: Vector2i in _calls.values():
		if lift.reaches(call.x) and lift.reaches(call.y):
			return call.x
	if stuck:
		return here
	var best: int = here
	var most_waiting: int = waiting_at(here) if here > 0 else 0
	for level: int in range(1, lift.stops):
		var waiting: int = waiting_at(level)
		# Of equal piles the deepest: on its way up it takes the others along (#183).
		var more: bool = waiting > most_waiting or (waiting == most_waiting and level > best)
		if waiting > 0 and more and not _bound_for(level, lift):
			best = level
			most_waiting = waiting
	return best


## Where a loaded lift at `here` goes: on, while there is room on the platform, to where more waits on its
## way up (#183, A6), else to the top. It never stays for what trickles in while it stands (#240: a belt
## feeding its stop kept it parked for minutes while the other stops filled up).
func _loaded_stop(lift: Lift, here: int) -> int:
	if lift.load.size() >= load_limit():
		return 0
	for level: int in range(here - 1, 0, -1):
		if waiting_at(level) > 0 and not _bound_for(level, lift):
			return level
	return 0


## True when a lift other than `lift` goes to or stands at `level`.
func _bound_for(level: int, lift: Lift) -> bool:
	return all.any(func(other: Lift) -> bool: return other != lift and other.target == level)


## At its stop: at the top it tips out its load; riders for here step off; riders waiting here get
## on while there is room; it takes what waits here while there is room. True when anything moved.
func _swap(lift: Lift) -> bool:
	var level: int = lift.target
	var moved: bool = false
	if level == 0 and not lift.load.is_empty() and not top_full:
		ran_full = lift.load.size() >= load_limit()
		for thing: Variant in lift.load:
			_unloaded.append([thing, lift.spot])
			lifted += 1
		lift.load.clear()
		moved = true
	for who: int in lift.riders.keys():
		if lift.riders[who] == level:
			lift.riders.erase(who)
			_small.erase(who)
			_arrived[who] = level
			moved = true
	for who: int in _calls.keys():
		var call: Vector2i = _calls[who]
		if call.x != level or not lift.reaches(call.y) or not _has_place(lift, who):
			continue
		_calls.erase(who)
		lift.riders[who] = call.y
		moved = true
	var room: int = load_limit() - lift.load.size()
	if level > 0 and room > 0 and waiting_at(level) > 0:
		var pile: Array = piles[level]
		lift.load.append_array(pile.slice(0, room))
		piles[level] = pile.slice(room)
		moved = true
	return moved


## The ids of `things` as `id_of(thing)` gives them (for saving; `Belts` too).
static func ids_of(things: Array, id_of: Callable) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for thing: Variant in things:
		ids.append(id_of.call(thing))
	return ids


## The things `thing_of(id)` makes again from saved ids, skipping the ones it cannot (null).
static func things_of(ids: PackedInt32Array, thing_of: Callable) -> Array:
	var things: Array = []
	for id: int in ids:
		var thing: Variant = thing_of.call(id)
		if thing != null:
			things.append(thing)
	return things
