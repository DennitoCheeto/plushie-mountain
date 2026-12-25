class_name CrewControl
extends RefCounted
## More say over the crew (spec 07 §10, choice 3A), from the Crew menu: send a raccoon away (its
## room is free, half its last price comes back, it waves and walks off). Pinning a number of a kind
## to a depth went in spec 08b §7: the game spreads the crew by itself, and old pins are dropped.

## A raccoon sent away waves this long, then walks off past the left end of the world.
const LEAVE_WAVE_SECONDS: float = 1.2
const LEAVE_PAST: float = Main.WORLD_MARGIN + 100.0
## The crew kinds of the menus, and what hires each.
const KIND_ITEMS: Dictionary[StringName, Upgrades.Item] = {
	&"smasher": Upgrades.Item.SMASHER,
	&"hauler": Upgrades.Item.HAULER,
	&"big_gremlin": Upgrades.Item.BIG,
	&"golem": Upgrades.Item.GOLEM,
}

var _main: Main


## Listens to `main`'s menus.
func _init(main: Main) -> void:
	_main = main
	var menus: Menus = main.menus
	menus.sent_away.connect(send_away)
	menus.work = main.work
	menus.how_many = how_many
	menus.short_job = short_job


## Sends one raccoon of the hires `item` away: its room is free, half its last price comes back,
## and it waves and walks off. Who goes: the last hired; never the first smasher or hauler. Gives
## the diamonds that came back, -1 when there was none to send away.
func send_away(item: Upgrades.Item) -> int:
	var kind: StringName = KIND_ITEMS.find_key(item)
	var workers: Array = crew_of(kind)
	if workers.size() <= 1 and (kind == &"smasher" or kind == &"hauler"):
		return -1
	var back: int = _main.upgrades.send_away(item, _main.stock)
	if back < 0:
		return -1
	var who: Gremlin = workers[-1]
	workers.erase(who)
	_main.bonks.gremlins.erase(who)
	who.send_away(_main.crew.home_x - LEAVE_PAST, LEAVE_WAVE_SECONDS)
	_main.sounds.bump(ThingKind.Stuff.WOOD, 0.5)
	_main._show_counts()
	return back


## Every worker of a crew kind (`Main`'s own arrays).
func crew_of(kind: StringName) -> Array:
	match kind:
		&"smasher":
			return _main.smashers
		&"hauler":
			return _main.haulers
		&"big_gremlin":
			return _main.bigs
		&"golem":
			return _main.golems
	return []


## How many there are of each worker and machine on the Work page (`WorkLog`); a lift and a belt
## count once they run.
func how_many() -> Dictionary[StringName, int]:
	var belts: Belts = _main.belts
	var have: Dictionary[StringName, int] = {
		&"catapult": _main.catapults.size(),
		&"digger": _main.diggers.size(),
		&"truck": _main.trucks.size(),
		&"pipe": int(belts.pipe_level() >= 0),
		&"lift": 0,
		&"belt": 0,
		&"level_belt": 0,
	}
	for kind: StringName in KIND_ITEMS:
		have[kind] = crew_of(kind).size()
	for lift: Lift in _main.lifts.all:
		have[&"lift"] += int(lift.build == Pit.Build.UP)
	for belt: Belt in belts.all:
		have[&"belt" if belt.home else &"level_belt"] += int(belt.is_running())
	return have


## Which job is short (spec 08c §6): piles at the faces that grow want haulers, faces with almost
## nothing lying have room for more smashers.
func short_job() -> String:
	if _main.guide.is_piling_up():
		return "Piles are growing"
	if _main.guide.is_cleared_up():
		return "Room for more smashers"
	return ""
