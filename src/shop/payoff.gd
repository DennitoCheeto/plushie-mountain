class_name Payoff
extends RefCounted
## What a purchase brought, the moment it counts (spec 08b §3, "the payoff made visible"): the balance
## model (`Balance`) looks at the real yard, once before and once after, and the difference is what is
## shown: "+14 a second home". It is worked out, not measured: what really comes home swings too much
## from one second to the next to see one raccoon in it.
##
## `look` keeps how the yard stands; `gain` says what changed since. Machines keep up by themselves
## (`Growth`), so what the crew brings counts even while a belt is still too small for it. What brings
## nothing home right away says what it opened, what more comes loose, or simply what it does.
## Pure logic: `PayoffFloats` shows it.

## What a gain counts.
enum Kind { HOME, DIAMONDS, LOOSE, FIST, WORDS }

const TEXTS: Dictionary[Kind, String] = {
	Kind.HOME: "%s a second home",
	Kind.DIAMONDS: "%s diamonds a second",
	Kind.LOOSE: "%s a second knocked loose",
	Kind.FIST: "%s a second with your fist",
}
const ROOM_TEXT: String = "Room for %d more"
const DEPTH_TEXT: String = "Depth %d is open"
const ERA_TEXT: String = "Era %d"
## Less than this is not worth a number: it would read "+0".
const LEAST: float = 0.05


class Gain:
	var kind: Kind = Kind.WORDS
	## Things (or diamonds) a second.
	var amount: float = 0.0
	## What it says when it is no number.
	var words: String = ""

	func _init(new_kind: Kind, new_amount: float, new_words: String = "") -> void:
		kind = new_kind
		amount = new_amount
		words = new_words

	func text() -> String:
		return words if kind == Kind.WORDS else TEXTS[kind] % Payoff.amount_words(amount)

	## Another purchase at the same place right after: numbers of one kind add up, else the newer one
	## counts.
	func join(other: Gain) -> void:
		amount = amount + other.amount if other.kind == kind else other.amount
		kind = other.kind
		words = other.words


var model: Balance
var gear: Upgrades

var _before: Dictionary = {}


func _init(new_model: Balance) -> void:
	model = new_model
	gear = model.gear
	look()


## Keeps how the yard stands now; the next `gain` is measured against it. `arrived` things are home so
## far, and lately `rate` came home a second (they say how far back the faces are).
func look(arrived: int = roundi(model.removed), rate: float = model.sliding) -> void:
	model.removed = arrived
	model.sliding = rate
	_before = _yard()


## What changed since the last `look` or `gain`; `does` says in words what was bought does.
func gain(does: String) -> Gain:
	var before: Dictionary = _before
	_before = _yard()
	var opened: String = _opened(before, _before)
	if not opened.is_empty():
		return Gain.new(Kind.WORDS, 0.0, opened)
	var home: float = maxf(_more(before, &"flow"), _more(before, &"crew"))
	if home >= LEAST:
		return Gain.new(Kind.HOME, home)
	# Every upgrade makes junk pay a little more (spec 08c §3): what else it does is said first.
	for kind: Kind in [Kind.LOOSE, Kind.FIST, Kind.DIAMONDS]:
		var more: float = _more(before, StringName(Kind.keys()[kind]))
		if more >= LEAST:
			return Gain.new(kind, more)
	return Gain.new(Kind.WORDS, 0.0, does)


## "+14", "+0.3" (a tenth when below 10), "+1.2K".
static func amount_words(amount: float) -> String:
	if amount < 9.95:
		return "+" + String.num(snappedf(amount, 0.1), 1).trim_suffix(".0")
	return "+" + Short.number(roundi(amount))


func _more(before: Dictionary, what: StringName) -> float:
	return _before[what] - before[what]


## What the model says about the yard: "flow" comes home through the machines as they are, "crew" is
## what the crew brings to them.
func _yard() -> Dictionary:
	var rates: Dictionary[Balance.Stage, float] = model.rates()
	var crew: float = minf(rates[Balance.Stage.DIG], rates[Balance.Stage.HAUL])
	return {
		&"flow": rates.values().min(),
		&"crew": crew,
		&"DIAMONDS": crew * model._worth_home(),
		&"LOOSE": rates[Balance.Stage.DIG],
		&"FIST": model._fist_rate(),
		&"room": gear.room(),
		&"levels": model.levels(),
		&"era": gear.tree.era(),
	}


## The new thing that is open now and was not `before`, in words; "" for none.
static func _opened(before: Dictionary, now: Dictionary) -> String:
	if now[&"era"] > before[&"era"]:
		return ERA_TEXT % now[&"era"]
	if now[&"levels"] > before[&"levels"]:
		return DEPTH_TEXT % (now[&"levels"] - 1)
	if now[&"room"] > before[&"room"]:
		return ROOM_TEXT % (now[&"room"] - before[&"room"])
	return ""
