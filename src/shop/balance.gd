class_name Balance
extends RefCounted
## A rough model of the economy: how fast diamonds come in for the crew and gear bought so far, and
## a player who always buys the cheapest next thing. The balance check plays it through the data to
## prove the next purchase is never far away (spec 04 §9), that the tree never comes in heaps (spec 07
## §7), and that every purchase pays off (spec 08b §8: `_purchase` "gain" and "opens").
##
## A thing passes four stages on its way to the press, each with its own limit (`Stage`): it is
## knocked loose, carried (walking, and climbing out of the pit while there is no lift), lifted out
## of the pit, and sent home on the belt. Every level of the quarry gives the same share. The
## slowest stage is the bottleneck, and what it lets through is what the press is paid for. The
## faces move back as things are carried away, so walks grow unless belts and lifts shorten them.
##
## Spec 08 (#143): it can play with a busy fist (`busy_fist`), it can play on with nothing left to
## buy until the whole mountain is gone, and every snapshot measures what `BalanceTargets` asks for.

## The stages a thing passes; the slowest is the bottleneck.
enum Stage { DIG, HAUL, LIFT, BELT }

## The jobs (`_jobs`) only the fist does.
const FIST_JOBS: Array[StringName] = [&"fist", &"fist_reach", &"breath", &"rest"]
const PIT_RULES: PitRules = preload("res://data/pit_rules.tres")
const GUIDE_RULES: GuideRules = preload("res://data/guide_rules.tres")

## Share of the time a smasher really smashes (bonks, walking back to its spot).
const SMASH_SHARE: float = 0.8
## The pile lies about this far from the work face, towards home.
const PILE_BEFORE_FACE: float = 150.0
## `play` takes a `snapshot` this often, in seconds.
const SNAPSHOT_SECONDS: float = 60.0
## Tree nodes and machine levels that cost at most this many seconds of income count as coming
## within reach together.
const PACE_SECONDS: float = 30.0
## With nothing left to buy or build, `play` takes steps this long, in seconds.
const PLAY_ON_STEP: float = 5.0
## The slope at the faces follows what the crew carried home over about this long, in seconds.
const SLIDE_SECONDS: float = 60.0
## A golem walks along the pile to the next bundle for this long, in seconds.
const TO_NEXT_BUNDLE: float = 2.4
## A machine that carries less than this share of what the crew brings holds junk back (a little less
## is only the moment before it grows).
const HELD_SHARE: float = 0.98

var crew: CrewRules
var mountain: MountainRules
var camp: CampRules
var gear: Upgrades
var pit: Pit
var lifts: Lifts
var belts: Belts
var guide: GuideRules
var stamina: Stamina
## The player punches all the time as well, and lets the fist rest whenever it is tired: the
## smashers it stands in for carry.
var busy_fist: bool = false
## Things carried home so far during `play`: the quarry's faces move back by them.
var removed: float = 0.0
## Things a second carried home lately during `play` (over `SLIDE_SECONDS`): as many have to slide down
## to the faces, and the more they are, the steeper the mountain stands there (`_slope`).
var sliding: float = 0.0
## When each building last stood during `play`, by node id, and each depth, by its step's, in seconds.
var finished_at: Dictionary[String, float] = {}
## `snapshot` once a minute during `play`, the first at its start.
var snapshots: Array[Dictionary] = []
## When `play` bought the last thing there is, the last of the tree, dug out all that the open
## levels reach, and had the whole mountain home, in seconds; -1 while it has not.
var bought_out_at: float = -1.0
var tree_done_at: float = -1.0
var reach_end_at: float = -1.0
var empty_at: float = -1.0
## How many times its price in smashers a golem was worth when the first one could be bought during
## `play` (`_golem_worth`); -1 before.
var first_golem: float = -1.0
## The longest the belts, lifts or junk pipe carried less than the crew brought during `play`, in
## seconds (spec 08b §4: they grow by themselves), and when that stretch began.
var longest_held: float = 0.0
var held_from: float = -1.0

## Purchases of `play` the builders still put up, by name: where they are in what `play` gives back.
var _built_later: Dictionary[String, int] = {}
## Seconds until `_grow` looks again whether a machine is too small.
var _grow_check: float = 0.0
## How long the machines carry less than the crew brings now, in seconds.
var _held_for: float = 0.0
## Set when something was bought or built: prices and what is open may have changed.
var _prices_changed: bool = true
## The last `face_back`, and the things removed, the rows below the ground and the slope it is for.
var _back: float = 0.0
var _back_for: Vector3 = Vector3(-1.0, -1.0, -1.0)


func _init(
	new_crew: CrewRules,
	new_mountain: MountainRules,
	new_camp: CampRules,
	new_gear: Upgrades,
	new_pit: PitRules = PIT_RULES,
	new_guide: GuideRules = GUIDE_RULES
) -> void:
	crew = new_crew
	mountain = new_mountain
	camp = new_camp
	gear = new_gear
	pit = Pit.new(new_pit, mountain, gear)
	lifts = Lifts.new(pit)
	belts = Belts.new(pit, lifts, null, crew.home_x)
	guide = new_guide
	stamina = Stamina.new(gear)


func smashers() -> int:
	return 1 + gear.level(Upgrades.Item.SMASHER)


func haulers() -> int:
	return 1 + gear.level(Upgrades.Item.HAULER)


## How many levels are worked, the ground included.
func levels() -> int:
	return pit.levels()


## How far a hauler walks from the pile to the press at the start.
func road() -> float:
	return mountain.face_x - PILE_BEFORE_FACE - crew.home_x


## The mean rise of the untouched mountain's sides, in rows a column.
func _mean_rise() -> float:
	return mountain.max_step - 1 + mountain.critical_percent / 100.0


## Things in the untouched mountain above the ground: it rises to `rows` on both sides.
func _hill_total() -> float:
	return mountain.rows * (mountain.columns - mountain.rows / _mean_rise())


## Things in the whole untouched mountain, the pit included.
func total() -> float:
	return _hill_total() + float(mountain.pit_rows) * mountain.columns


## Things the crew can get at with the levels open now: all above the ground, and the pit down to
## the deepest level's floor.
func reachable() -> float:
	return _hill_total() + _deep_rows() * mountain.columns


## How many rows of the pit lie above the deepest open level's floor.
func _deep_rows() -> float:
	return -pit.shaft_bottom()


## How far the quarry's faces have moved back, in world units: at most to the mountain's far end.
func face_back() -> float:
	var wanted: Vector3 = Vector3(removed, _deep_rows(), _slope())
	if wanted != _back_for:
		_back_for = wanted
		_back = _columns_back(removed, wanted.y, wanted.z) * mountain.cell
	return _back


## How steep the mountain stands above the faces while the crew digs, in rows a column (the mean from
## the foot to the top). Left alone it settles at `max_step`; but a column only lets go of half of
## what it stands too tall every `slide_seconds` (`MountainGrid.settle_step`), so to bring down
## `sliding` things a second it stands steeper, most at the foot, where all of them come by.
func _slope() -> float:
	var rest: float = mountain.max_step
	var hill: float = sliding * mountain.rows / (mountain.rows + _deep_rows())
	var steeper: float = 2.0 * mountain.slide_seconds * hill
	if steeper < 0.001:
		return rest
	# A wall higher than `crumble_step` slides `waves` times as often: there the steps stay that high
	# until even that is not enough. Summed up from the top (0) to the foot (`steeper`).
	var wall: float = maxf(mountain.crumble_step, rest)
	var waves: float = 1.0 + mountain.crumble_waves
	var columns: float = log((rest + minf(steeper, wall - rest)) / rest)
	columns += maxf(0.0, minf(steeper, waves * (wall - rest)) - (wall - rest)) / wall
	if steeper > waves * (wall - rest):
		columns += waves * log((rest + steeper / waves) / wall)
	return steeper / columns


## How many columns the faces move back for `gone` things with `deep` rows of the pit open. The
## mountain stands at a slope of `steep` rows a column (`_slope`), its untouched side is less steep,
## so taking things from its foot moves the whole slope back: at first a small wedge, then, once the
## slope reaches the top, the mountain's full height a column, and at the far side what is left is a
## triangle. Below the ground every column gives `deep`.
func _columns_back(gone: float, deep: float, steep: float) -> float:
	var mean: float = _mean_rise()
	var tall: float = mountain.rows
	# The wedge holds wedge * s² things after `s` columns, until the slope reaches the top.
	var wedge: float = mean * steep / (2.0 * (steep - mean))
	var at_top: float = tall / mean - tall / steep
	if gone <= (wedge * at_top + deep) * at_top:
		return (-deep + sqrt(deep * deep + 4.0 * wedge * gone)) / (2.0 * wedge)
	# The last triangle holds last * b² things when it is `b` columns wide.
	var last: float = mean * steep / (2.0 * (steep + mean))
	var width: float = tall / mean + tall / steep
	var left: float = _hill_total() + deep * mountain.columns - gone
	if left >= (last * width + deep) * width:
		return (gone + wedge * at_top * at_top) / (tall + deep)
	left = maxf(left, 0.0)
	return mountain.columns - (-deep + sqrt(deep * deep + 4.0 * last * left)) / (2.0 * last)


## Where the pile lies on every level.
func pile_x() -> float:
	return mountain.face_x + face_back() - PILE_BEFORE_FACE


func walk_speed() -> float:
	return crew.walk_speed * gear.walk_factor()


## Things one hauler carries per trip.
func carried() -> int:
	return gear.carry(crew.carry)


## Seconds one hauler loads per trip.
func _load_seconds() -> float:
	return crew.load_seconds * gear.load_time


func has_home_belt() -> bool:
	return belts.most() > 0


func has_lift() -> bool:
	return lifts.most() > 0


## Where the haulers on the ground leave their loads: the belt home, or the press.
func home_drop_x() -> float:
	return belts.home_x() if has_home_belt() else crew.home_x


## The right end of the belt along a level (era 3), or NAN when there is none: it reaches to just
## before the face, but at most as far as the tree allows, and only once it is long enough.
func _level_belt_end(level: int) -> float:
	if not belts.along_levels() or (level > 0 and not has_lift()):
		return NAN
	var left: float = belts.level_left(level)
	var face: float = mountain.face_x + face_back()
	var right: float = minf(face - pit.rules.belt_face_gap, left + belts.reach())
	return right if right - left >= pit.rules.belt_min_length else NAN


## One hauler's round trip for a load from `level`, in seconds: there and back, picking up a full
## load and, from below, climbing or the walk to the lift. A load the lift brings up while there
## is no belt home is carried home again by a hauler on the ground: that walk counts too.
func trip_seconds(level: int = 0) -> float:
	var pickup: float = _load_seconds()
	var from: float = pile_x()
	var belt_end: float = _level_belt_end(level)
	if not is_nan(belt_end):
		return _walk(from, minf(from, belt_end)) + pickup
	if level == 0:
		return _road_walk(from, home_drop_x()) + pickup
	if has_lift():
		var trip: float = _walk(from, lifts.drop_x()) + pickup
		if not has_home_belt():
			trip += _road_walk(lifts.left(0), home_drop_x()) + pickup
		return trip
	return _walk(from, _shaft_x()) + _climb(level) + _road_walk(_shaft_x(), home_drop_x()) + pickup


func _shaft_x() -> float:
	return (pit.shaft_left() + pit.shaft_right()) / 2.0


## Up the ladders from `level` and down again, in seconds.
func _climb(level: int) -> float:
	return 2.0 * pit.depths.below(level) / pit.climb_speed()


## The walk from the pile to where its loads are left, one way, in seconds, on the level where it is
## longest: the belt, or while there is none the lift, the shaft or the press.
func walk_to_belt() -> float:
	var from: float = pile_x()
	var longest: float = 0.0
	for level: int in levels():
		var to: float = home_drop_x()
		var belt_end: float = _level_belt_end(level)
		if not is_nan(belt_end):
			to = minf(from, belt_end)
		elif level > 0:
			to = lifts.drop_x() if has_lift() else pit.shaft_right()
		longest = maxf(longest, absf(from - to) / walk_speed())
	return longest


## How many haulers it takes to carry what one smasher knocks loose (spec 08 §4), without the help
## of trucks and spare smashers.
func haulers_per_smasher() -> float:
	return _one_smasher_rate() * _mean_trip() / carried()


## A hauler's round trip, the mean over the levels.
func _mean_trip() -> float:
	var trips: float = 0.0
	for level: int in levels():
		trips += trip_seconds(level)
	return trips / levels()


## Things all haulers and trucks bring to the press, the lift or a belt per second. Every level
## gives the same share; trucks only load on the ground, the haulers carry the rest. Smashers and bears
## whose digging is not needed (their faces' piles are big, spec 08b §4) carry too, a little less than a
## hauler; a busy fist fills the piles for them, or grabs out of them itself (`_fist_dig_share`). Golems
## whose stomps are not needed pack the piles (`_packing`). What falls straight onto a belt at the face
## (`caught_share`) needs no carrying.
func haul_rate() -> float:
	var left: float = 1.0 - caught_share()
	var alone: float = _haul_rate(haulers())
	var grabbed: float = _grab_rate() * (1.0 - _fist_dig_share())
	var crew_dug: float = smash_rate() * left
	var dug: float = dig_rate() * left
	if alone + grabbed >= dug:
		# The haulers with nothing to carry dig: all that comes loose is carried home.
		return dig_rate() + _paw_rate()
	if crew_dug <= 0.0:
		return (alone + grabbed) / left
	var packed: float = _packing(alone + grabbed, dug)
	var helpers: float = smashers() * _helper_carries(1.0)
	helpers += gear.level(Upgrades.Item.BIG) * _helper_carries(crew.big_walk_factor)
	var none_help: float = minf(_with_bundles(alone, packed) + grabbed, dug)
	var all_help: float = _with_bundles(_haul_rate(haulers() + helpers), packed) + grabbed
	# Who carries does not dig: so many help that the rest knocks loose just what is carried.
	var share: float = (dug - none_help) / (all_help - none_help + crew_dug)
	return minf(lerpf(none_help, all_help, clampf(share, 0.0, 1.0)), dug) / left


## Spec 08b §4 (A4): the share of what comes loose that falls straight onto a belt at the face,
## `PitRules.belt_catch` on every level whose belt along it reaches its face.
func caught_share() -> float:
	if pit.rules.belt_catch <= 0.0:
		return 0.0
	var reaching: int = 0
	for level: int in levels():
		var right: float = _level_belt_end(level)
		var face: float = mountain.face_x + face_back()
		var gap: float = pit.rules.belt_face_gap + pit.rules.belt_extend_at
		reaching += int(not is_nan(right) and right >= face - gap)
	return pit.rules.belt_catch * reaching / levels()


## Things a second that golems pack into bundles, which a hauler takes along without loading (spec 08
## §4), while the haulers alone carry `alone` of the `dug` things a second.
func _packing(alone: float, dug: float) -> float:
	var spare: float = gear.level(Upgrades.Item.GOLEM) * (1.0 - alone / dug) * SMASH_SHARE
	return spare * carried() / _pack_seconds()


## What carriers who bring `bare` things a second bring when `packed` of them lie there in bundles: a
## bundle saves them the time to load it, and in that time they carry more. At most everything is packed.
func _with_bundles(bare: float, packed: float) -> float:
	var saved: float = _load_seconds() / _mean_trip()
	return bare + minf(packed * saved, bare * saved / maxf(1.0 - saved, 0.01))


## Seconds a golem takes for one bundle.
func _pack_seconds() -> float:
	return crew.pack_seconds * gear.tree.factor(&"pack") + TO_NEXT_BUNDLE


## What a smasher or bear who helps out carries a second next to a hauler: a smaller load, loaded as
## fast, and a slower walk (a bear `pace` times as fast as a smasher).
func _helper_carries(pace: float) -> float:
	var share: float = float(gear.carry(crew.carry, crew.helper_load)) / carried()
	var trip: float = _mean_trip()
	var loading: float = _load_seconds()
	var mine: float = (trip - loading) / (crew.smasher_carry_pace * pace) + loading * share
	return share * trip / mine


func _haul_rate(carriers: float) -> float:
	var count: int = levels()
	var ground: float = trip_seconds(0) / carried()
	var trucks: float = truck_rate()
	if count == 1:
		return carriers / ground + trucks
	var below: float = 0.0
	for level: int in range(1, count):
		below += trip_seconds(level) / carried()
	if trucks * below > carriers:
		# The trucks take everything on the ground; the haulers all work below.
		return count * carriers / below
	return count * (carriers + trucks * ground) / (ground + below)


## Things all trucks bring home per second: there and back, loading a full bed (the driver, and
## the diggers, each filling one truck at a time) and tipping it.
func truck_rate() -> float:
	var trucks: int = gear.level(Upgrades.Item.TRUCK)
	if trucks == 0:
		return 0.0
	var bed: float = gear.rules.truck_bed(gear.level(Upgrades.Item.TRUCK_LEVEL))
	var loading: float = 1.0 / crew.truck_load_seconds
	var diggers: int = mini(gear.level(Upgrades.Item.DIGGER), trucks)
	loading += (
		float(diggers)
		/ trucks
		* gear.rules.digger_bucket(gear.level(Upgrades.Item.DIGGER_LEVEL))
		/ crew.scoop_seconds
	)
	var speed: float = gear.rules.truck_speed(gear.level(Upgrades.Item.TRUCK_LEVEL))
	var trip: float = 2.0 * (pile_x() - crew.home_x) / speed + bed / loading + crew.tip_seconds
	return trucks * bed / trip


## Things that come up out of the pit per second: on the lifts, or on haulers' backs up the
## ladders (each ladder holds `ladder_climbers`, going up and coming down). Lifts and climbers go
## to every level as often, so the mean depth counts.
func _lift_rate() -> float:
	if levels() == 1:
		return INF
	if has_lift():
		return lifts.per_second()
	return _ladder_rate()


## Things a second that come up on haulers' backs, when every ladder is full.
func _ladder_rate() -> float:
	var climbers: int = pit.most_ladders() * pit.climbers_each()
	return climbers * carried() / _mean_climb()


## Up the ladders and down again, in seconds: the mean over the levels below the ground.
func _mean_climb() -> float:
	return 2.0 * pit.mean_depth() / pit.climb_speed()


## Things a second the lifts (or ladders) and the junk pipe (era 3) let up the shaft, the whole
## quarry counted: both carry what every level below the ground gives.
func _up_the_shaft_rate() -> float:
	var count: int = levels()
	if count == 1:
		return INF
	var piped: float = belts.pipe_rate() if has_lift() else 0.0
	return (_lift_rate() + piped) * count / (count - 1)


## Things all belts carry per second (INF when there are none: then the haulers walk).
func belt_rate() -> float:
	var rate: float = INF
	if has_home_belt():
		rate = belts.most() * belts.per_second()
	if belts.along_levels() and has_lift():
		rate = minf(rate, levels() * belts.per_second())
	return rate


## Things all smashers, big gremlins, junk golems and catapults knock loose per second. Only as
## many smashers as the faces have room for count (`GuideRules.crowd_per_row` on each row they
## reach): the rest is the "too many raccoons, too little room" hint.
func smash_rate() -> float:
	var room: float = guide.crowd_per_row * crew.reach_rows * levels()
	var working: float = minf(smashers(), room)
	var bigs: float = gear.level(Upgrades.Item.BIG) * gear.big_things(crew.big_things_per_hit)
	bigs /= _swing_seconds() * crew.big_swing_factor
	var flung: float = _flung_rate()
	var golems: float = gear.level(Upgrades.Item.GOLEM) * _one_golem_rate()
	return working * _one_smasher_rate() + golems + (bigs + flung) * SMASH_SHARE


## Things all catapults fling loose per second.
func _flung_rate() -> float:
	var catapults: int = gear.level(Upgrades.Item.CATAPULT)
	if catapults == 0:
		return 0.0
	var numbers: Dictionary = gear.rules.catapult_at(gear.level(Upgrades.Item.CATAPULT_LEVEL))
	var flung: float = catapults * float(numbers["things"])
	return flung / Catapult.cycle_seconds(crew, numbers["reload"])


func _swing_seconds() -> float:
	return (crew.windup_seconds + crew.leap_seconds + crew.back_seconds) * gear.tool_time_factor()


## Things one smasher with room to work knocks loose per second.
func _one_smasher_rate() -> float:
	var per_hit: float = gear.things_per_hit(crew.things_per_hit)
	per_hit *= 1.0 + gear.mega_chance() * (gear.tree.rules.mega_hit_times - 1)
	return per_hit / _swing_seconds() * SMASH_SHARE


## Things one golem with room to work brings down per second.
func _one_golem_rate() -> float:
	return Golem.most_for(crew, gear) / crew.stomp_seconds * SMASH_SHARE


## What a golem knocks loose next to the smashers its price would hire now (spec 08 §4): 1 when it
## does just as much.
func _golem_worth() -> float:
	var left: float = gear.price(Upgrades.Item.GOLEM)
	var hired: float = 0.0
	while left > 0.0:
		var next: int = gear._hire_price(
			Upgrades.Item.SMASHER, gear.level(Upgrades.Item.SMASHER) + floori(hired)
		)
		hired += minf(1.0, left / next)
		left -= next
	return _one_golem_rate() / (_one_smasher_rate() * hired)


## Things a second haulers with nothing to carry knock loose with their bare paws (spec 08b §4): as many of
## them dig as it takes for the others to carry all of it home.
func _paw_rate() -> float:
	var left: float = 1.0 - caught_share()
	var alone: float = _haul_rate(haulers())
	var spare: float = alone - dig_rate() * left
	if spare <= 0.0:
		return 0.0
	var paws: float = _one_smasher_rate() * crew.paw_share
	return paws * minf(spare / (paws * left + alone / haulers()), haulers())


## Things a second that come loose: the crew's work, and the fist's when it is busy.
func dig_rate() -> float:
	return smash_rate() + (_fist_rate() * _fist_dig_share() if busy_fist else 0.0)


## Things a second a busy fist throws home when it only grabs (spec 08b §5, choice 2A): 0 while there is
## no belt to throw onto.
func _grab_rate() -> float:
	if not busy_fist or not has_home_belt():
		return 0.0
	return _fist_rate() * gear.rules.grab_times / gear.rules.grab_pull


## The share of its time a busy fist punches the mountain; the rest it grabs from the piles. The best
## player does whatever there is too little of, so that all that comes loose is carried home.
func _fist_dig_share() -> float:
	var grabs: float = _grab_rate()
	if grabs <= 0.0:
		return 1.0
	var left: float = 1.0 - caught_share()
	var spare: float = _haul_rate(haulers()) + grabs - smash_rate() * left
	return clampf(spare / (_fist_rate() * left + grabs), 0.0, 1.0)


## How many things a second each stage could let through to the press, the whole quarry counted:
## the lift only carries the levels below, the belt home not what the trucks bring.
## When one of them takes less than the haulers bring, loads wait there until no more may
## (`PitRules.waiting_most`), and the rest goes past it on foot: up the ladders, or all the way home.
func rates() -> Dictionary[Stage, float]:
	var count: int = levels()
	var hauled: float = haul_rate()
	var short: float = _mean_trip()
	var lifted: float = _up_the_shaft_rate()
	if has_lift() and hauled > lifted:
		var climbed: float = (hauled - lifted) * short / (short + _mean_climb())
		lifted += minf(climbed, _ladder_rate() * count / maxi(count - 1, 1))
	var belted: float = belt_rate()
	if is_finite(belted) and has_home_belt():
		# The trucks bring the ground's share home past the belt, as far as they can.
		var trucks: float = truck_rate()
		if count == 1 or (belted + trucks) / count >= trucks:
			belted += trucks
		else:
			belted = belted * count / (count - 1)
		if hauled > belted:
			belted += (hauled - belted) * short / (short + _road_walk(home_drop_x(), crew.home_x))
	return {
		Stage.DIG: dig_rate() + _paw_rate(),
		Stage.HAUL: hauled,
		Stage.LIFT: lifted,
		Stage.BELT: belted,
	}


## The slowest stage.
func bottleneck() -> Stage:
	return _slowest_of(rates())


func _slowest_of(all: Dictionary[Stage, float]) -> Stage:
	var slowest: Stage = Stage.DIG
	for stage: Stage in all:
		if all[stage] < all[slowest]:
			slowest = stage
	return slowest


## Things that reach the press per second: what the slowest stage lets through.
func flow() -> float:
	return rates().values().min()


## What one thing is worth on average, before the press.
func _mean_worth() -> float:
	var total: float = 0.0
	var kinds: Array[ThingKind] = ThingBook.junk()
	for kind: ThingKind in kinds:
		total += camp.worth_of(kind.id)
	return total / kinds.size()


## Diamonds per second: what gets through every stage, through the press.
func income() -> float:
	return flow() * _worth_home()


## Diamonds one thing brings on average, through the press.
func _worth_home() -> float:
	return _mean_worth() * gear.press_factor()


## Things a second a rested fist knocks loose, each punch taking as many as it can.
func _rested_rate() -> float:
	return gear.fist_most() / (mountain.pull_seconds * gear.pull_factor())


## Things a second a tired fist knocks loose: what is left when it is held down without a break.
func _tired_rate() -> float:
	return (
		stamina.tired_most() / (mountain.pull_seconds * gear.pull_factor() * gear.rules.tired_pull)
	)


## Things a second the fist of the best player there can be knocks loose (`busy_fist`): full punches
## until it is tired, then a rest until it has all its stamina back, again and again.
func _fist_rate() -> float:
	var full: float = stamina.full_seconds()
	return maxf(_rested_rate() * full / (full + stamina.rest_seconds()), _tired_rate())


## The crew's share of what is knocked loose next to a fist that is held down all the time (spec 08
## §4).
func crew_share() -> float:
	var crew_dug: float = smash_rate()
	return crew_dug / (crew_dug + _tired_rate())


## The crew's share next to the best player there can be (`busy_fist`).
func _share_next_to_best() -> float:
	var crew_dug: float = smash_rate()
	return crew_dug / (crew_dug + _fist_rate())


## The tree nodes and machine levels that can be bought now and cost at most `seconds` of income:
## they all come within reach within that long of each other (spec 07 §7, "the tree comes in heaps").
func _cheap_nodes(seconds: float) -> Array[StringName]:
	var most: float = income() * seconds
	var cheap: Array[StringName] = []
	for id: StringName in gear.tree.next_ids():
		if gear.tree.price(id) <= most:
			cheap.append(id)
	for id: StringName in gear.machines.next_ids():
		if gear.machines.price(id) <= most:
			cheap.append(gear.machines.next_step(id).id)
	return cheap


## Everything that could be bought next, by its name: hires, carts, skill tree nodes, and each
## machine's next level (`MachineStep.id`).
func next_purchases() -> Dictionary[String, int]:
	var next: Dictionary[String, int] = {}
	for item: Upgrades.Item in Upgrades.Item.values():
		if gear.is_open(item) and not gear.is_maxed(item):
			next[Upgrades.Item.keys()[item]] = gear.price(item)
	for id: StringName in gear.tree.next_ids():
		next[String(id)] = gear.tree.price(id)
	for id: StringName in gear.machines.next_ids():
		next[String(gear.machines.next_step(id).id)] = gear.machines.price(id)
	return next


## How much dearer each price of a paced play is than the one before, at least.
const PACED_STEP: float = 1.002

## Set to work out prices (`tools/calibrate.gd`): the cheapest next thing is bought at
## `pace.call(purchases so far)` seconds, and its "price" is what was earned since the one before.
var pace: Callable = Callable()
## With `pace`: what a paced play buys next out of `next_purchases()`, instead of the cheapest.
var choose: Callable = Callable()
## With `pace`: no price is under this; each is a little over the one before.
var paced_floor: float = 5.0
## With `pace`: told what was bought, and when.
var taken: Callable = Callable()


## Plays until nothing is left to buy (with `whole`: until the whole mountain is home) or `limit`
## seconds have passed, always buying the cheapest next thing as soon as it can be paid. When all
## that the open levels reach is gone (`reach_end_at`), a `whole` play goes on from the far end as if
## there were a deeper level. Each purchase: {"at", "name", "price", "wait" (seconds since the
## purchase before), "income" (diamonds per second after it), "limit" (the slowest stage's name after
## it), "cheap" (`_cheap_nodes` of `PACE_SECONDS` after it), "gain" and "opens" (`_payoff`: for
## something the builders put up first, measured the moment it stands; "gain" -1 until then)}.
func play(limit: float, step: float = 0.25, whole: bool = false) -> Array[Dictionary]:
	var bought: Array[Dictionary] = []
	var stock: Stock = Stock.new()
	var money: float = 0.0
	var last: float = 0.0
	var time: float = 0.0
	var all: float = total()
	# The first load arrives after one walk home.
	var first_load: float = road() / crew.walk_speed
	var next: Dictionary[String, int] = {}
	var cheapest: String = ""
	var note: Callable = func() -> void: _prices_changed = true
	gear.changed.connect(note)
	_prices_changed = true
	while time < limit:
		if _prices_changed:
			_prices_changed = false
			next = next_purchases()
			if first_golem < 0.0 and next.has("GOLEM"):
				first_golem = _golem_worth()
			cheapest = choose.call(next) if choose.is_valid() else _cheapest_of(next)
		if next.is_empty() and not gear.tree.is_building() and not gear.machines.is_building():
			if bought_out_at < 0.0:
				bought_out_at = time
			if not whole or empty_at >= 0.0:
				break
			step = maxf(step, PLAY_ON_STEP)
		# With the mountain gone nothing comes in any more: what cannot be paid now never can.
		var owed: float = paced_floor if pace.is_valid() else float(next.get(cheapest, 0))
		if empty_at >= 0.0 and money < owed:
			break
		if cheapest != "" and _is_due(money, next[cheapest], bought.size(), time):
			var price: int = next[cheapest]
			stock.diamonds = maxi(floori(money), price)
			var before: Dictionary[Stage, float] = rates()
			var yard: Dictionary = _yard()
			_buy(cheapest, stock)
			if taken.is_valid():
				taken.call(cheapest, time)
			var line: Dictionary = _purchase(cheapest, price, time, time - last, before)
			if pace.is_valid():
				line["price"] = floori(money)
				paced_floor = money * PACED_STEP + 1.0
				money = 0.0
			else:
				money -= price
			bought.append(line)
			if _is_built(cheapest):
				_built_later[cheapest] = bought.size() - 1
			else:
				bought[-1].merge(_payoff(yard), true)
			if gear.tree.node(cheapest) != null:
				tree_done_at = time
			last = time
			continue
		time += step
		var yard_before: Dictionary = {} if _built_later.is_empty() else _yard()
		for id: String in _tick_builds(step, time):
			if _built_later.has(id):
				bought[_built_later[id]].merge(_payoff(yard_before), true)
				_built_later.erase(id)
		if empty_at < 0.0:
			_grow(step, time)
		var now: Dictionary[Stage, float] = rates()
		if time >= first_load and empty_at < 0.0:
			var brought: float = minf(now.values().min() * step, all - removed)
			money += brought * _worth_home()
			removed += brought
			sliding = lerpf(sliding, brought / step, 1.0 - exp(-step / SLIDE_SECONDS))
			_note_gone(time, all)
		if time >= snapshots.size() * SNAPSHOT_SECONDS:
			snapshots.append(snapshot(time))
	gear.changed.disconnect(note)
	if not _tree_is_done():
		tree_done_at = -1.0
	return bought


func _is_due(money: float, price: int, count: int, time: float) -> bool:
	if pace.is_valid():
		return money >= paced_floor and time >= pace.call(count)
	return money >= price


func _cheapest_of(next: Dictionary[String, int]) -> String:
	var cheapest: String = ""
	var wanted: String = ""
	for name: String in next:
		if cheapest == "" or next[name] < next[cheapest]:
			cheapest = name
		if not _hires_for_nothing(name) and (wanted == "" or next[name] < next[wanted]):
			wanted = name
	return cheapest if wanted == "" else wanted


## Spec 08c §2: a player follows the Hire menu and hires for the job that is short, not for the other.
func _hires_for_nothing(name: String) -> bool:
	if name == "HAULER":
		return Shortage.is_smashing_short(self)
	return name in ["SMASHER", "BIG", "GOLEM"] and Shortage.is_carrying_short(self)


## One line of what `play` gives back.
func _purchase(
	name: String, price: int, time: float, wait: float, before: Dictionary[Stage, float]
) -> Dictionary:
	return {
		"at": time,
		"name": name,
		"era": gear.tree.era(),
		"hire_factor": gear.tree.factor(&"hire_price"),
		"price": price,
		"wait": wait,
		"income": income(),
		"limit": Stage.keys()[bottleneck()],
		"cheap": _cheap_nodes(PACE_SECONDS),
		"was": Stage.keys()[_slowest_of(before)],
		"carry": rates()[Stage.HAUL] / before[Stage.HAUL],
		"gain": -1.0,
		"opens": false,
		"raise": 0.0,
		"fist": false,
	}


## True when the builders put `name` up first: it only works once it stands.
func _is_built(name: String) -> bool:
	var node: SkillNode = gear.tree.node(StringName(name))
	if node != null:
		return node.build_seconds > 0.0
	var machine_step: MachineStep = gear.machines.step_named(StringName(name))
	return machine_step != null and machine_step.build_seconds > 0.0


## What a purchase is measured by (`_payoff`): the flow home, the income, every job (`_jobs`) and what is
## open.
func _yard() -> Dictionary:
	return {
		"flow": flow(),
		"income": income(),
		"jobs": _jobs(),
		"room": gear.room(),
		"levels": levels(),
		"era": gear.tree.era(),
		"open": _open_kinds(),
	}


## The hires, vehicles and machines that can be had (bought out or not).
func _open_kinds() -> Array[String]:
	var open: Array[String] = []
	for item: Upgrades.Item in Upgrades.Item.values():
		if gear.is_open(item):
			open.append(Upgrades.Item.keys()[item])
	for id: StringName in gear.machines.ids():
		if gear.machines.level(id) > 0 or gear.machines.is_open(id):
			open.append(String(id))
	return open


## Spec 08b §8 (PO, 2026-12-22): a purchase is judged by its own job too. Every number here is one that
## something sold makes better, and bigger is better: a fist node makes the fist knock more loose, a helmet
## keeps bonks away, a truck carries more.
func _jobs() -> Dictionary[StringName, float]:
	var diggers: int = gear.level(Upgrades.Item.DIGGER)
	var bucket: int = gear.rules.digger_bucket(gear.level(Upgrades.Item.DIGGER_LEVEL))
	return {
		&"carry": gear.carry(crew.carry),
		&"help_carry": gear.carry(crew.carry, crew.helper_load),
		&"walk": walk_speed(),
		&"smash": smash_rate(),
		&"golem": _one_golem_rate(),
		&"big_hit": gear.big_things(crew.big_things_per_hit),
		&"pack": 1.0 / _pack_seconds(),
		&"trucks": truck_rate(),
		&"scoop": diggers * bucket,
		&"fling": _flung_rate(),
		&"fist": _fist_rate(),
		&"fist_reach": gear.fist_radius(),
		&"breath": stamina.full_seconds(),
		&"rest": 1.0 / stamina.rest_seconds(),
		&"bonk": 1.0 / gear.bonk_factor(),
		&"daze": 1.0 / gear.daze_factor(),
		&"hire_price": 1.0 / gear.tree.factor(&"hire_price"),
		&"build": 1.0 / gear.tree.factor(&"build"),
		&"finds": 1.0 / gear.factor(&"find_time"),
	}


## What a purchase brought, against the yard `before` it (`_yard`), spec 08b §8: "gain", how much
## more comes home a second, is earned or gets done by its own job (the
## largest, 0.02 is 2 %), and "opens", whether it opened
## something new: room for more crew, a depth, an era, or a kind of hire, vehicle or machine.
func _payoff(before: Dictionary) -> Dictionary:
	var now: Dictionary = _yard()
	var flow_gain: float = now["flow"] / maxf(before["flow"], 1e-9) - 1.0
	var income_gain: float = now["income"] / maxf(before["income"], 1e-9) - 1.0
	var opens: bool = (
		now["room"] > before["room"]
		or now["levels"] > before["levels"]
		or now["era"] > before["era"]
	)
	for kind: String in now["open"]:
		opens = opens or not kind in before["open"]
	var gain: float = maxf(flow_gain, income_gain)
	var fist: bool = false
	for job: StringName in now["jobs"]:
		var had: float = before["jobs"][job]
		if now["jobs"][job] > had:
			gain = maxf(gain, now["jobs"][job] / maxf(had, 1e-9) - 1.0)
			fist = fist or job in FIST_JOBS
	return {"gain": gain, "opens": opens, "raise": income_gain, "fist": fist}


## No node of the tree is left to buy, now or later.
func _tree_is_done() -> bool:
	return gear.tree.next_ids().is_empty() and not gear.tree.is_building()


## Notes when the open levels' reach and the whole mountain (`all`) are gone.
func _note_gone(time: float, all: float) -> void:
	if reach_end_at < 0.0 and removed >= reachable():
		reach_end_at = time
	if empty_at < 0.0 and removed >= all - 0.5:
		empty_at = time


## How the yard stands now: {"at", "rates" (`rates`), "limit" (a `Stage`), "income", "crew",
## "smashers", "haulers", "levels", "back" (`face_back`), "walk" (seconds a hauler on the ground walks per
## trip, without picking up), "share" (`crew_share`), "best" (`_share_next_to_best`), "rested" and
## "tired" (how many smashers the fist is worth), "cheap" (how many `_cheap_nodes`), "needed"
## (`haulers_per_smasher`), "to_belt" (`walk_to_belt`), "belt" (a belt home runs), "gone" (the share
## of the whole mountain that is home, 0 to 1)}.
func snapshot(time: float) -> Dictionary:
	return {
		"at": time,
		"rates": rates(),
		"limit": bottleneck(),
		"income": income(),
		"crew": gear.gremlins(),
		"smashers": smashers(),
		"haulers": haulers(),
		"levels": levels(),
		"back": face_back(),
		"walk": trip_seconds(0) - _load_seconds(),
		"share": crew_share(),
		"best": _share_next_to_best(),
		"rested": _rested_rate() / _one_smasher_rate(),
		"tired": _tired_rate() / _one_smasher_rate(),
		"cheap": _cheap_nodes(PACE_SECONDS).size(),
		"needed": haulers_per_smasher(),
		"to_belt": walk_to_belt(),
		"belt": has_home_belt(),
		"gone": removed / total(),
		"shortage": Shortage.measure(self),
		"smasher_price": gear._hire_price(Upgrades.Item.SMASHER, gear.level(Upgrades.Item.SMASHER)),
		"hauler_price": gear._hire_price(Upgrades.Item.HAULER, gear.level(Upgrades.Item.HAULER)),
	}


func _buy(name: String, stock: Stock) -> void:
	if name in Upgrades.Item.keys():
		gear.buy(Upgrades.Item[name], stock)
	elif gear.machines.machine_of(name) != &"":
		gear.machines.level_up(gear.machines.machine_of(name), stock)
	else:
		gear.buy_node(StringName(name), stock)


## The builders work on; whatever stands is noted with its time. Gives the ids that stand now.
func _tick_builds(step: float, time: float) -> Array[String]:
	var done: Array[StringName] = []
	var note: Callable = func(id: StringName) -> void: done.append(id)
	gear.tree.finished.connect(note)
	var digging: StringName = gear.machines.oldest_job()
	gear.tree.tick(step)
	gear.machines.tick(step)
	gear.tree.finished.disconnect(note)
	if digging != &"" and gear.machines.stands(digging):
		done.append(digging)
	var stood: Array[String] = []
	for id: StringName in done:
		finished_at[String(id)] = time
		stood.append(String(id))
	return stood


## Spec 08b §4: a belt, lift or pipe that carries less than the crew brings grows by itself, as in the
## game (`Belts`), checked once a second. Notes how long they stay too small (`longest_held`).
func _grow(step: float, time: float) -> void:
	var growth: Growth = pit.growth
	growth.tick(step, gear.tree.factor(&"build"))
	_grow_check -= step
	if _grow_check > 0.0:
		return
	var since: float = 1.0 - _grow_check
	_grow_check = 1.0
	var brought: float = minf(haul_rate(), dig_rate())
	var short: bool = false
	if has_lift() and levels() > 1 and _up_the_shaft_rate() < brought:
		short = _up_the_shaft_rate() < brought * HELD_SHARE
		var pump: bool = (
			belts.pipe_rate() > 0.0 and growth.of(Growth.PUMP) <= growth.of(Growth.PLATFORM)
		)
		growth.want(Growth.PUMP if pump else Growth.PLATFORM)
	if has_home_belt() and belt_rate() + truck_rate() < brought:
		short = short or belt_rate() + truck_rate() < brought * HELD_SHARE
		growth.want(growth.belt_step(belts.lanes(), belts.most()))
	_held_for = _held_for + since if short else 0.0
	if _held_for > longest_held:
		longest_held = _held_for
		held_from = time - _held_for


## Seconds to walk from one place to another and back.
func _walk(from: float, to: float) -> float:
	return 2.0 * absf(from - to) / walk_speed()


## There and back on the road home on the ground, faster once it is paved (spec 08b §7).
func _road_walk(from: float, to: float) -> float:
	return _walk(from, to) / gear.factor(&"road")
