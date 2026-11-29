class_name Hider
extends RefCounted
## Tucks the wanted things deep into a settled pile: the best covered places win.

## Distance between the sample points used to judge how much of a thing can be seen.
const SAMPLE_STEP: float = 9.0
## How many places are examined per hiding round.
const CANDIDATES: int = 160
## Places this close to the walls or floor are never used.
const MARGIN: float = 60.0


## Share (0..1) of `thing`, drawn as `kind`, that no thing above it covers.
static func visible_share(pile: Pile, thing: Thing, kind: ThingKind) -> float:
	var all: Array[Thing] = pile.things()
	var reach: float = kind.reach() * thing.draw_scale
	var above: Array[Thing] = []
	for other: Thing in all.slice(all.find(thing) + 1):
		var limit: float = reach + other.kind.reach() * other.draw_scale
		if other.position.distance_squared_to(thing.position) < limit * limit:
			above.append(other)
	var seen: int = 0
	var total: int = 0
	var steps: int = ceili(kind.reach() / SAMPLE_STEP)
	for x: int in range(-steps, steps + 1):
		for y: int in range(-steps, steps + 1):
			var local: Vector2 = Vector2(x, y) * SAMPLE_STEP
			if not kind.covers(local):
				continue
			total += 1
			var point: Vector2 = thing.to_global(local * thing.draw_scale)
			if not above.any(func(other: Thing) -> bool: return other.covers(point)):
				seen += 1
	return float(seen) / maxi(total, 1)


## Turns things of the pile into the wanted kinds and returns them in the same order.
static func hide(pile: Pile, kinds: Array[ThingKind], rules: QuestRules) -> Array[Thing]:
	var inner: Rect2 = Pile.AREA.grow(-MARGIN)
	var places: Array[Thing] = pile.things().filter(
		func(thing: Thing) -> bool: return inner.has_point(thing.position)
	)
	# Things drawn early lie underneath, so they are the likeliest hiding places.
	places = places.slice(0, CANDIDATES)
	var hidden: Array[Thing] = []
	for kind: ThingKind in kinds:
		var best: Thing = null
		var best_share: float = INF
		for place: Thing in places:
			if hidden.any(_too_close.bind(place, rules.spacing)):
				continue
			var share: float = visible_share(pile, place, kind)
			# Anything below the limit is good enough; pick the first, the order is random.
			if share < best_share:
				best = place
				best_share = share
			if share <= rules.max_visible_share and share > 0.0:
				break
		best.change_kind(kind, pile.rules)
		hidden.append(best)
		places.erase(best)
	return hidden


static func _too_close(other: Thing, place: Thing, spacing: float) -> bool:
	return other.position.distance_to(place.position) < spacing
