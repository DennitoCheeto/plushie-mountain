class_name CrewControl
extends RefCounted
## More say over the crew (spec 07 §10, choice 3A), from the Crew menu: send a raccoon away (its
## room is free, half its last price comes back, it waves and walks off) and pin a number of a
## kind to a level (`pins`; the `Foreman` keeps them there and spreads the rest).

## A raccoon sent away waves this long, then walks off past the left end of the world.
const LEAVE_WAVE_SECONDS: float = 1.2
const LEAVE_PAST: float = Main.WORLD_MARGIN + 100.0
## The crew kinds of the menus and the pins, and what hires each.
const KIND_ITEMS: Dictionary[StringName, Upgrades.Item] = {
	&"smasher": Upgrades.Item.SMASHER,
	&"hauler": Upgrades.Item.HAULER,
	&"big_gremlin": Upgrades.Item.BIG,
	&"golem": Upgrades.Item.GOLEM,
}

## How many of a kind the player pinned to each level; saved as `"pins"`.
var pins: CrewPins = CrewPins.new()
var _main: Main


## Takes the pins from a save (`"pins"`) and listens to `main`'s menus.
func _init(main: Main, saved_pins: Dictionary) -> void:
	_main = main
	pins.load_save(saved_pins)
	var menus: Menus = main.menus
	menus.sent_away.connect(send_away)
	menus.pin_changed.connect(change_pin)
	menus.pins = pins
	menus.crew_on_levels = crew_on_levels
	menus.work = main.work
	menus.how_many = how_many
	menus.reaches = func(level: int) -> bool: return level == 0 or main.lifts.reaches(level)


## Sends one raccoon of the hires `item` away: its room is free, half its last price comes back,
## and it waves and walks off. Who goes: the last hired that is not pinned (else the last hired);
## never the first smasher or hauler. Gives the diamonds that came back, -1 when there was none to
## send away.
func send_away(item: Upgrades.Item) -> int:
	var kind: StringName = KIND_ITEMS.find_key(item)
	var workers: Array = crew_of(kind)
	if workers.size() <= 1 and (kind == &"smasher" or kind == &"hauler"):
		return -1
	var back: int = _main.upgrades.send_away(item, _main.stock)
	if back < 0:
		return -1
	var who: Gremlin = workers[-1]
	for i: int in range(workers.size() - 1, 0, -1):
		var worker: Gremlin = workers[i]
		if worker.pinned < 0:
			who = worker
			break
	workers.erase(who)
	_main.bonks.gremlins.erase(who)
	who.send_away(_main.crew.home_x - LEAVE_PAST, LEAVE_WAVE_SECONDS)
	pins.fit(kind, workers.size())
	_main.sounds.bump(ThingKind.Stuff.WOOD, 0.5)
	_main._show_counts()
	return back


## Pins one more (`by` 1) or one less (-1) of `kind` to `level`; the crew moves at once. False
## when that is not possible (none left to pin, none pinned there, a bear where no lift stops).
func change_pin(kind: StringName, level: int, by: int) -> bool:
	var lifts: Lifts = _main.lifts
	if level >= _main.pit.levels():
		return false
	if kind == &"big_gremlin" and level > 0 and not lifts.reaches(level):
		return false
	if not pins.change(kind, level, by, crew_of(kind).size()):
		return false
	_main.spread_crew()
	_main.menus.refresh()
	return true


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


## How many of `kind` work on each open level (where they are going).
func crew_on_levels(kind: StringName) -> PackedInt32Array:
	var counts: PackedInt32Array = []
	counts.resize(_main.pit.levels())
	counts.fill(0)
	for worker: Gremlin in crew_of(kind):
		counts[clampi(worker.goal, 0, counts.size() - 1)] += 1
	return counts
