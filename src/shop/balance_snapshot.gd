class_name BalanceSnapshot
extends RefCounted
## One line of the balance model's report: how the yard stands at a moment of a play (`Balance.snapshots`).


## How the yard stands now: {"at", "rates" (`rates`), "limit" (a `Stage`), "income", "crew",
## "smashers", "haulers", "levels", "back" (`face_back`), "walk" (seconds a hauler on the ground walks per
## trip, without picking up), "share" (`crew_share`), "best" (`_share_next_to_best`), "rested" and
## "tired" (how many smashers the fist is worth), "cheap" (how many `_cheap_nodes`), "needed"
## (`haulers_per_smasher`), "to_belt" (`walk_to_belt`), "belt" (a belt home runs), "gone" (the share
## of the whole mountain that is home, 0 to 1)}.
static func of(model: Balance, time: float) -> Dictionary:
	var gear: Upgrades = model.gear
	return {
		"at": time,
		"rates": model.rates(),
		"limit": model.bottleneck(),
		"income": model.income(),
		"crew": gear.gremlins(),
		"smashers": model.smashers(),
		"haulers": model.haulers(),
		"levels": model.levels(),
		"back": model.face_back(),
		"walk": model.trip_seconds(0) - model._load_seconds(),
		"share": model.crew_share(),
		"best": model._share_next_to_best(),
		"rested": model._rested_rate() / model._one_smasher_rate(),
		"tired": model._tired_rate() / model._one_smasher_rate(),
		"cheap": model._cheap_nodes(Balance.PACE_SECONDS).size(),
		"needed": model.haulers_per_smasher(),
		"to_belt": model.walk_to_belt(),
		"belt": model.has_home_belt(),
		"gone": model.removed / model.total(),
		"shortage": Shortage.measure(model),
		"smasher_price": gear._hire_price(Upgrades.Item.SMASHER, gear.level(Upgrades.Item.SMASHER)),
		# The hauler hired as late as that smasher: the two are compared place by place (spec 08c §6).
		"hauler_price": gear._hire_price(Upgrades.Item.HAULER, gear.level(Upgrades.Item.SMASHER)),
	}
