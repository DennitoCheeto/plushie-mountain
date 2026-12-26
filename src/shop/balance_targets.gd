class_name BalanceTargets
extends Resource
## What the balance check wants from a whole play of the model (spec 08 §4-§6, spec 06 §6), in
## data/balance_targets.tres, and how a play measures up. Every target has a switch: the build step
## that reaches it turns its check on, and from then on the tests hold it there. Until then the
## tests only report how far off it is.

## The targets, as `misses` names them.
const HAULERS: StringName = &"haulers"
const CREW: StringName = &"crew"
const FIST: StringName = &"fist"
const WALK: StringName = &"walk"
const WAIT: StringName = &"wait"
const LENGTH: StringName = &"length"
const PAYS: StringName = &"pays"
const EMPTY: StringName = &"empty"
const HIRES: StringName = &"hires"
const STEP: StringName = &"step"
const GOLEM: StringName = &"golem"
const KEEP_UP: StringName = &"keep_up"
## Spec 08c §10.
const EARNS: StringName = &"earns"
const NEXT_EARNING: StringName = &"next_earning"
const SHORTAGE: StringName = &"shortage"
const HIRE_PRICE: StringName = &"hire_price"
const SPEEDS_UP: StringName = &"speeds_up"
const ALL: Array[StringName] = [
	HAULERS,
	CREW,
	FIST,
	WALK,
	WAIT,
	LENGTH,
	EMPTY,
	PAYS,
	HIRES,
	STEP,
	GOLEM,
	KEEP_UP,
	EARNS,
	NEXT_EARNING,
	SHORTAGE,
	HIRE_PRICE,
	SPEEDS_UP,
]

## The share of the mountain from which it counts as gone.
const GONE: float = 0.999

## The purchases that are hires.
const HIRE_NAMES: Array[String] = ["SMASHER", "HAULER", "BIG", "GOLEM"]
## The purchases that make haulers better.
const HAULER_UPGRADES: Array[String] = [
	"quick_feet", "baskets", "lanterns", "pile_pickers", "paved_road", "CART"
]

@export_group("Haulers per smasher")
## To carry what one smasher knocks loose takes this many haulers, every minute of the play. Minutes
## in which the walk to the belt is too long (`walk_seconds`) are the belts' miss, not the haulers'.
@export var haulers_least: float = 2.0
@export var haulers_most: float = 5.0
@export var haulers_on: bool = false

@export_group("The crew next to a busy fist")
## From this minute on the crew knocks loose at least this share, even next to a fist held down.
@export var crew_share: float = 0.75
@export var crew_from_minute: float = 30.0
@export var crew_on: bool = false

@export_group("The fist")
## Rested, the fist is worth about 10 smashers, tired about 1, every minute of the play: between these.
@export var rested_least: float = 5.0
@export var rested_most: float = 16.0
@export var tired_least: float = 0.4
@export var tired_most: float = 1.6
@export var fist_on: bool = false

@export_group("The walk to the belt")
## Once a belt home runs, the longest walk from a pile to the belt takes at most these seconds.
@export var walk_seconds: float = 15.0
@export var walk_on: bool = false

@export_group("The next purchase")
## The next purchase is never further away than these seconds.
@export var wait_seconds: float = 180.0
@export var wait_on: bool = false

@export_group("Hauler upgrades")
## While carrying is the limit, a hauler upgrade makes the crew carry this many times as much.
@export var step_least: float = 1.2
@export var step_on: bool = false

@export_group("The tree's length")
## The last node of the tree is bought after about 3 hours: between these.
@export var tree_hours_least: float = 2.5
@export var tree_hours_most: float = 3.5
@export var tree_on: bool = false

@export_group("The mountain's length")
## The whole mountain is home after about 4 hours or more: between these. The real crew is slower than
## the model, never faster, so the lower end is what matters.
@export var empty_hours_least: float = 3.6
@export var empty_hours_most: float = 5.0
## There is something left to buy for at least this share of that time.
@export var buying_share: float = 0.9
@export var empty_on: bool = false

@export_group("Every purchase pays off")
## Every purchase raises the flow home or the income by at least this share (0.02: 2 %) once it works,
## or opens something new (spec 08b §8). (It replaced "no single bottleneck for over 10 minutes", which
## made the limit move from stage to stage on purpose: the fires of the spec 08 playtest.)
@export var pays_least: float = 0.02
@export var pays_on: bool = false
## Until it is switched on, at most this many purchases of a play may miss it, so that no step makes it
## worse: lower it with every step that gets closer (#179: 223 without the fist, 231 with a busy one).
@export var pays_misses: int = 0

@export_group("Machines keep up")
## The belts, lifts and junk pipe never carry less than the crew brings for longer than this many
## seconds: they grow by themselves (spec 08b §4, choice 1A).
@export var keep_up_seconds: float = 60.0
@export var keep_up_on: bool = false

@export_group("Late hires")
## The last `late_hires` hires cost between these many seconds of income (spec 06 §6).
@export var late_hires: int = 20
@export var hire_seconds_least: float = 20.0
@export var hire_seconds_most: float = 60.0
@export var hires_on: bool = false

@export_group("The first golem")
## When the first golem can be bought, it knocks loose this many times as much as the smashers its
## price would hire (spec 08 §4): worth it, but smashers do not become pointless.
@export var golem_least: float = 1.0
@export var golem_most: float = 2.0
@export var golem_on: bool = false

@export_group("Every upgrade earns (spec 08c)")
## Every upgrade (hires are judged by the shortage) raises the income by at least this share or opens
## something new; its own job no longer counts. Fist upgrades are judged in the play with a busy fist.
@export var earns_least: float = 0.02
@export var earns_on: bool = false

@export_group("The next purchase that earns (spec 08c)")
## The next purchase that raises the income is never further away than these seconds.
@export var next_earning_seconds: float = 120.0
@export var next_earning_on: bool = false

@export_group("A shortage (spec 08c)")
## A short job is fixed by at most this many hires, which cost at most these seconds of income.
@export var fix_hires: int = 5
@export var fix_seconds: float = 120.0
@export var shortage_on: bool = false

@export_group("Hire prices (spec 08c)")
## One hire never costs more than these seconds of income, and a smasher at most this many haulers.
@export var one_hire_seconds: float = 60.0
@export var smasher_haulers: float = 3.0
@export var hire_price_on: bool = false

@export_group("It speeds up (spec 08c)")
## The last hour of a play has more purchases than the first.
@export var speeds_up_on: bool = false


## The target's check is switched on.
func is_on(target: StringName) -> bool:
	var switches: Dictionary[StringName, bool] = {
		HAULERS: haulers_on,
		CREW: crew_on,
		FIST: fist_on,
		WALK: walk_on,
		WAIT: wait_on,
		LENGTH: tree_on,
		PAYS: pays_on,
		EMPTY: empty_on,
		HIRES: hires_on,
		STEP: step_on,
		GOLEM: golem_on,
		KEEP_UP: keep_up_on,
		EARNS: earns_on,
		NEXT_EARNING: next_earning_on,
		SHORTAGE: shortage_on,
		HIRE_PRICE: hire_price_on,
		SPEEDS_UP: speeds_up_on,
	}
	return switches[target]


## Where the play `model` has behind it, with the purchases `bought` (what `Balance.play` gave
## back), misses `target`: one line each, empty when it meets it.
func misses(target: StringName, model: Balance, bought: Array[Dictionary]) -> Array[String]:
	var whole: Array[StringName] = [LENGTH, GOLEM, EMPTY, KEEP_UP]
	if target in whole:
		return _wrong_number(target, model)
	var checks: Dictionary[StringName, Callable] = {
		WAIT: _long_waits.bind(bought),
		PAYS: _small_payoffs.bind(bought),
		HIRES: _wrong_hires.bind(bought),
		STEP: _small_steps.bind(bought),
		EARNS: _not_earning.bind(model, bought),
		NEXT_EARNING: _long_without_earning.bind(bought),
		HIRE_PRICE: _dear_hires.bind(model, bought),
		SPEEDS_UP: _slowing_down.bind(bought),
	}
	if checks.has(target):
		var lines: Array[String] = checks[target].call()
		return lines
	var found: Array[String] = []
	for each: Dictionary in _while_digging(model):
		var miss: String = _miss(target, each)
		if miss != "":
			found.append("%.0f min: %s" % [each["at"] / 60.0, miss])
	return found


func _long_waits(bought: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for each: Dictionary in bought:
		if each["wait"] > wait_seconds:
			var line: Array = [each["at"] / 60.0, each["wait"], each["name"]]
			found.append("%.0f min: waited %.0f s for %s" % line)
	return found


func _wrong_number(target: StringName, model: Balance) -> Array[String]:
	if target == KEEP_UP:
		return _held_back(model)
	if target == GOLEM:
		return _wrong_golem(model.first_golem)
	if target == EMPTY:
		return _wrong_end(model)
	return _wrong_length(model.tree_done_at)


func _wrong_golem(worth: float) -> Array[String]:
	if worth < golem_least or worth > golem_most:
		return ["the first golem is worth %.2f times its price in smashers" % worth]
	return []


func _wrong_length(tree_done_at: float) -> Array[String]:
	var hours: float = tree_done_at / 3600.0
	if tree_done_at < 0.0:
		return ["the tree was never bought out"]
	if hours < tree_hours_least or hours > tree_hours_most:
		return ["the tree lasts %.1f hours" % hours]
	return []


func _wrong_end(model: Balance) -> Array[String]:
	var hours: float = model.empty_at / 3600.0
	if model.empty_at < 0.0:
		return ["the mountain was never empty"]
	if hours < empty_hours_least or hours > empty_hours_most:
		return ["the mountain is empty after %.1f hours" % hours]
	if model.bought_out_at >= 0.0 and model.bought_out_at < model.empty_at * buying_share:
		return ["nothing is left to buy after %.1f hours" % (model.bought_out_at / 3600.0)]
	return []


func _held_back(model: Balance) -> Array[String]:
	if model.longest_held <= keep_up_seconds:
		return []
	var line: Array = [model.held_from / 60.0, model.longest_held]
	return ["%.0f min: the machines held junk back for %.0f s" % line]


func _small_payoffs(bought: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for each: Dictionary in bought:
		if each["opens"]:
			continue
		if each["gain"] < 0.0:
			found.append("%.0f min: %s never stood" % [each["at"] / 60.0, each["name"]])
		elif each["gain"] < pays_least:
			var line: Array = [each["at"] / 60.0, each["name"], each["gain"] * 100.0]
			found.append("%.0f min: %s brings only +%.1f %%" % line)
	return found


func _wrong_hires(bought: Array[Dictionary]) -> Array[String]:
	var hires: Array[Dictionary] = bought.filter(
		func(each: Dictionary) -> bool: return each["name"] in HIRE_NAMES
	)
	var found: Array[String] = []
	for each: Dictionary in hires.slice(-late_hires):
		var seconds: float = each["price"] / each["income"]
		if seconds < hire_seconds_least or seconds > hire_seconds_most:
			var line: Array = [each["at"] / 60.0, each["name"], seconds]
			found.append("%.0f min: %s cost %.0f s of income" % line)
	return found


func _small_steps(bought: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	var hauling: String = Balance.Stage.keys()[Balance.Stage.HAUL]
	for each: Dictionary in bought:
		if (
			each["name"] in HAULER_UPGRADES
			and each["was"] == hauling
			and each["carry"] < step_least
		):
			var line: Array = [each["at"] / 60.0, each["name"], each["carry"]]
			found.append("%.0f min: %s makes them carry only x%.2f" % line)
	return found


func _not_earning(model: Balance, bought: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for each: Dictionary in bought:
		if each["opens"] or each["name"] in HIRE_NAMES or (each["fist"] and not model.busy_fist):
			continue
		if each["raise"] < earns_least:
			var line: Array = [each["at"] / 60.0, each["name"], each["raise"] * 100.0]
			found.append("%.0f min: %s raises the income by %+.1f %%" % line)
	return found


func _long_without_earning(bought: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	var since: float = 0.0
	for each: Dictionary in bought:
		if each["raise"] <= 0.001:
			continue
		if each["at"] - since > next_earning_seconds:
			var line: Array = [each["at"] / 60.0, each["at"] - since, each["name"]]
			found.append("%.0f min: nothing earned more for %.0f s, until %s" % line)
		since = each["at"]
	return found


func _dear_hires(model: Balance, bought: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for each: Dictionary in bought:
		if not each["name"] in HIRE_NAMES:
			continue
		var seconds: float = each["price"] / maxf(each["income"], 1e-9)
		if seconds > one_hire_seconds:
			var line: Array = [each["at"] / 60.0, each["name"], seconds]
			found.append("%.0f min: %s cost %.0f s of income" % line)
	for now: Dictionary in _while_digging(model):
		var haulers: float = now["smasher_price"] / maxf(now["hauler_price"], 1.0)
		if haulers > smasher_haulers:
			var line: Array = [now["at"] / 60.0, haulers]
			found.append("%.0f min: a smasher costs %.1f haulers" % line)
	return found


func _slowing_down(bought: Array[Dictionary]) -> Array[String]:
	if bought.is_empty():
		return ["nothing was bought"]
	var end: float = bought[-1]["at"]
	var first: int = 0
	var last: int = 0
	for each: Dictionary in bought:
		first += int(each["at"] <= 3600.0)
		last += int(each["at"] > end - 3600.0)
	if last > first:
		return []
	return ["%d purchases in the first hour, %d in the last" % [first, last]]


## The snapshots while there is still mountain: after it, nothing is short and nothing earns.
func _while_digging(model: Balance) -> Array[Dictionary]:
	return model.snapshots.filter(
		func(now: Dictionary) -> bool: return now.get("gone", 0.0) < GONE
	)


func _too_far(now: Dictionary) -> bool:
	return now["belt"] and now["to_belt"] > walk_seconds


## How one snapshot misses a target that counts every minute, or "".
func _miss(target: StringName, now: Dictionary) -> String:
	match target:
		HAULERS:
			var few: bool = now["needed"] < haulers_least
			if few or (now["needed"] > haulers_most and not _too_far(now)):
				return "one smasher needs %.1f haulers" % now["needed"]
		CREW:
			if now["at"] >= crew_from_minute * 60.0 and now["share"] < crew_share:
				return "the crew does only %.0f %%" % (now["share"] * 100.0)
		FIST:
			return _miss_fist(now["rested"], now["tired"])
		SHORTAGE:
			return _miss_shortage(now["shortage"])
		WALK:
			if _too_far(now):
				return "%.0f s from pile to belt" % now["to_belt"]
	return ""


func _miss_shortage(short: Dictionary) -> String:
	var hires: int = short["hires"]
	if hires > fix_hires or (hires > 0 and short["seconds"] > fix_seconds):
		return "%d hires for %.0f s of income fix a shortage" % [hires, short["seconds"]]
	return ""


func _miss_fist(rested: float, tired: float) -> String:
	if rested < rested_least or rested > rested_most:
		return "a rested fist is worth %.1f smashers" % rested
	if tired < tired_least or tired > tired_most:
		return "a tired fist is worth %.1f smashers" % tired
	return ""
