class_name WorkLog
extends RefCounted
## Who really did what (spec 08 §4, the Work page): how many things each kind of worker, your fist and
## every machine knocked loose and carried, in all and in the last minute. It listens to the workers
## itself (`watch_worker`, `watch_rest`), so no other code counts anything. A thing counts as
## carried once by everyone who brought it to the end of their stretch (a hauler to the belt, the belt to
## the press), never for a load that was dropped on the way. The totals are saved.

enum List { LOOSE, CARRIED }

## Everyone who can be in each list, in the order the page shows them, and what it calls them.
const LOOSE_KINDS: Dictionary[StringName, String] = {
	&"smasher": "Smashers",
	&"hauler": "Haulers",
	&"big_gremlin": "Bears",
	&"golem": "Junk golems",
	&"catapult": "Catapults",
	&"fist": "Your fist",
}
const CARRIED_KINDS: Dictionary[StringName, String] = {
	&"hauler": "Haulers",
	&"smasher": "Smashers",
	&"big_gremlin": "Bears",
	&"golem": "Junk golems",
	&"digger": "Diggers",
	&"truck": "Junk trucks",
	&"level_belt": "Depth belts",
	&"lift": "Lifts",
	&"pipe": "Junk pipe",
	&"belt": "Belts home",
	&"fist": "Your fist",
}
## "The last minute", in seconds.
const MINUTE: int = 60
const SAVE_KEYS: Dictionary[List, String] = {List.LOOSE: "loose", List.CARRIED: "carried"}

## Per list, how many things each kind did in all.
var _totals: Array[Dictionary] = [{}, {}]
## Copies of `_totals`, one a second, the oldest (about a minute ago) first.
var _a_second_each: Array[Array] = []
var _since: float = 0.0
## The machines count for themselves, from 0 at every start: what each had counted at the last look.
var _seen: Dictionary[StringName, int] = {}


func _init() -> void:
	_remember()


## Everyone who can be in `list` and what the page calls them.
static func kinds_in(list: List) -> Dictionary[StringName, String]:
	return LOOSE_KINDS if list == List.LOOSE else CARRIED_KINDS


## True for work a kind does only now and then: haulers carry and help to dig, the others dig and help
## to carry.
static func is_side_job(list: List, kind: StringName) -> bool:
	if list == List.LOOSE:
		return kind == &"hauler"
	return kind != &"hauler" and LOOSE_KINDS.has(kind)


func add(list: List, kind: StringName, count: int = 1) -> void:
	if count > 0:
		_totals[list][kind] = total(list, kind) + count


## How many things `kind` did in all.
func total(list: List, kind: StringName) -> int:
	return _totals[list].get(kind, 0)


## How many things `kind` did in the last minute (since the game was started when that is less).
func last_minute(list: List, kind: StringName) -> int:
	return total(list, kind) - (_a_second_each[0][list] as Dictionary).get(kind, 0)


## Everything in a list together.
func all_total(list: List) -> int:
	return _sum(list, total)


func all_last_minute(list: List) -> int:
	return _sum(list, last_minute)


## What one of `kind` did in the last minute, with `have` of them; 0 when there are none.
func each(list: List, kind: StringName, have: int) -> float:
	return 0.0 if have <= 0 else float(last_minute(list, kind)) / have


## The kind that did the most per head in the last minute; &"" while fewer than two kinds worked, as
## there is nothing to compare. `have`: how many of each kind there are (your fist is no head).
func best(list: List, have: Dictionary[StringName, int]) -> StringName:
	var found: StringName = &""
	var working: int = 0
	for kind: StringName in kinds_in(list):
		var mine: float = each(list, kind, have.get(kind, 0))
		if mine <= 0.0:
			continue
		working += 1
		if found == &"" or mine > each(list, found, have[found]):
			found = kind
	return found if working > 1 else &""


## Counts what this raccoon or golem knocks loose and carries from now on.
func watch_worker(who: Gremlin) -> void:
	var kind: StringName = &"smasher"
	if who is BigGremlin:
		kind = &"big_gremlin"
	elif who is Hauler:
		kind = &"hauler"
	elif who is Golem:
		kind = &"golem"
	if who is Carrier:
		who.connect(&"knocked", _on_knocked.bind(kind))
	if who is Carrier:
		(who as Carrier).dropped_off.connect(_on_dropped_off.bind(kind))


## Counts what your fist (a find you click out of the mountain too) and the vehicles do from now on.
func watch_rest(hands: Hands, finds: Finds, fleet: Fleet) -> void:
	hands.pulled.connect(_on_knocked.bind(&"fist"))
	hands.threw.connect(_on_dropped_off.bind(&"fist"))
	finds.dug_out.connect(add.bind(List.LOOSE, &"fist"))
	fleet.knocked.connect(
		func(_kind: ThingKind, _flyer: MeshInstance2D, _land_x: float) -> void:
			add(List.LOOSE, &"catapult")
	)
	fleet.dropped_off.connect(_on_dropped_off)


## `delta` seconds passed: takes over what the lifts, belts and the pipe counted, and once a second
## remembers the totals for the last minute.
func tick(delta: float, lifts: Lifts, belts: Belts) -> void:
	_follow(&"lift", lifts.lifted)
	_follow(&"belt", belts.brought)
	_follow(&"level_belt", belts.brought_along)
	_follow(&"pipe", belts.pumped)
	_since += delta
	while _since >= 1.0:
		_since -= 1.0
		_remember()


## The totals; the last minute starts again with the game.
func to_save() -> Dictionary:
	var saved: Dictionary = {}
	for list: List in SAVE_KEYS:
		saved[SAVE_KEYS[list]] = _totals[list].duplicate()
	return saved


## Takes over saved totals; a save from before the Work page has none and starts counting from now.
func load_save(data: Dictionary) -> void:
	for list: List in SAVE_KEYS:
		_totals[list].clear()
		var saved: Variant = data.get(SAVE_KEYS[list], {})
		if not saved is Dictionary:
			continue
		for kind: StringName in kinds_in(list):
			var count: Variant = (saved as Dictionary).get(kind, 0)
			if count is int and count > 0:
				_totals[list][kind] = count
	_a_second_each.clear()
	_remember()


func _on_knocked(_kind: ThingKind, _flyer: MeshInstance2D, who: StringName) -> void:
	add(List.LOOSE, who)


func _on_dropped_off(count: int, who: StringName) -> void:
	add(List.CARRIED, who, count)


func _follow(kind: StringName, counted: int) -> void:
	add(List.CARRIED, kind, counted - _seen.get(kind, 0))
	_seen[kind] = counted


func _remember() -> void:
	_a_second_each.append([_totals[List.LOOSE].duplicate(), _totals[List.CARRIED].duplicate()])
	# One more than the seconds of a minute: the oldest is then a whole minute old.
	if _a_second_each.size() > MINUTE + 1:
		_a_second_each.pop_front()


func _sum(list: List, of: Callable) -> int:
	var sum: int = 0
	for kind: StringName in kinds_in(list):
		sum += of.call(list, kind) as int
	return sum
