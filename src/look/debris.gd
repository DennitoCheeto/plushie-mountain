class_name Debris
extends Node2D
## Things knocked loose: they fly towards home, bounce and stay lying until a hauler takes them.
## Down in the pit (spec 06 §4) they land on the floor of the level below them, and only that
## level's haulers take them.
## Their drawings (nodes) are never in the scene: they are drawn in batches, and every node in the
## scene costs on every frame even when hidden (spec 07 §4). Debris frees them when it goes.

const GRAVITY: float = 1700.0
## A thing that would bounce slower than this stays down.
const REST_BELOW: float = 130.0
const LYING_SCALE: float = 0.7
## Set on a drawing while it lies on the ground.
const LYING: StringName = &"lying"
## Set on a lying drawing to the id of the hauler that is on its way to it.
const CLAIMED: StringName = &"claimed_by"
## Set on every loose drawing to the id of its kind of thing, so that the press knows what it is worth.
const KIND: StringName = &"kind"
## Set on a lying drawing to the level of the pit it lies on (0: the ground).
const LEVEL: StringName = &"level"
## The ground is split into spots this wide. The oldest `FLAT` things of a spot are drawn on the
## ground, each one after them `RISE` higher: a pile is a heap you can see grow (spec 08 §4). Only the
## oldest `SHOWN_PER_SPOT` are drawn, the rest lie hidden: a big pile costs little more than a small one.
const SPOT: float = 24.0
const SHOWN_PER_SPOT: int = 16
const FLAT: int = 2
const RISE: float = 16.0
## Set on a lying drawing: when it came to rest (counts up), so that "oldest first" holds across
## spots and levels.
const ORDER: StringName = &"rest_order"
## Set on a drawing the lift brought up: picking it up again at the top is no new carrying.
const LIFTED: StringName = &"lifted"
## Above `MountainRules.most_loose`, so many of it stay: pressing a few every frame would look through
## every list every frame.
const PRESS_DOWN_TO: float = 0.9
## A handful your fist threw flies this fast (pixels per second), for at least and at most so long; its
## things leave one after the other within `TOSS_SPREAD` seconds, in an arc at least and at most so high.
const TOSS_SPEED: float = 2500.0
const TOSS_SECONDS: Vector2 = Vector2(0.45, 1.2)
const TOSS_SPREAD: float = 0.25
const TOSS_ARC: Vector2 = Vector2(90.0, 320.0)
## Pointing so far over the top of a heap, or so far under its floor line, still means the heap.
const OVER_PILE: float = 30.0
const UNDER_PILE: float = 50.0
## Bundles stand this far below the floor line, in front of the heap.
const BUNDLE_BELOW: float = 24.0
## What comes loose up the slope over a deep level lands at most this far in front of its face.
const DOWN_THE_SLOPE: float = 220.0
## Things come to rest up to this far below the floor line, so that a heap has some depth; down in the
## pit less, as nothing may hang under the thin walkway.
const FLOOR_DEEP: float = 30.0
const WALKWAY_DEEP: float = 8.0
## What the mountain slides over is pushed along, at most this far in front of the face.
const PUSHED: float = 2.0 * SPOT


class Bit:
	var node: MeshInstance2D
	## Its pose while it flies. Only the position is copied to the node every frame (others may look
	## at it); the turn and size are given to the node when it comes to rest. Thousands fly at once
	## in a big crew, and every node property set costs.
	var position: Vector2
	var rotation: float
	var size: float = 1.0
	var batch: ThingBatch
	var id: int
	var speed: Vector2
	var spin: float
	var floor_y: float
	## The level it lands on, and how far left and right it can fly there (the shaft's far wall
	## and the level's face: it never lands inside the junk past the floor).
	var level: int = 0
	var left: float
	var right: float = INF
	## It has touched the ground, so it is no longer falling from above.
	var landed: bool = false


## A handful on its way through the air to a belt, a lift stop or the press (`toss`).
class Handful:
	var things: Array[MeshInstance2D] = []
	## Where each of them lay, and where they all come down.
	var from: PackedVector2Array = []
	var to: Vector2
	var time: float = 0.0
	## How long one of them flies, and how much later than the one before each leaves.
	var seconds: float
	var apart: float
	## How high the arc goes over the straight line.
	var arc: float
	## Gets the things once all have landed.
	var landed: Callable


var ground_y: float
## Nothing flies or lies further left than this.
var left_edge: float
## The quarry's levels; without it everything lands on the ground.
var pit: Pit
## The mountain, for where each level's face is (with `pit`).
var grid: MountainGrid
## The belts: some of what comes down over one at its face falls onto it (spec 08b §4); may be null.
var belts: Belts

## Things taken from the faces in all, not what the lift brought up (the flow bar, `Flow`).
var carried: int = 0

var _flying: Array[Bit] = []
## What your fist threw and has not landed yet (`toss`).
var _handfuls: Array[Handful] = []
## In the order they came to rest.
var _lying: Array[MeshInstance2D] = []
## The same, one list per level, so that a hauler never looks through other levels' piles
## (spec 07 §4: a late save had 115,000 things lying, and every hauler looked through all of them
## every frame).
var _by_level: Dictionary[int, Array] = {}
var _next_order: int = 0
## Which thing each hauler (by id) is on its way to. Values may have been freed in the meantime.
var _claims: Dictionary[int, Variant] = {}
## Seconds it has run, and per level from when on the next smasher may help carry (`lets_help`).
var _time: float = 0.0
var _help_from: Dictionary[int, float] = {}
## What lies in each spot, oldest first.
var _spots: Dictionary[int, Array] = {}
## How many things lie on each level.
var _on_level: Dictionary[int, int] = {}
## How many flying things will land on each level.
var _flying_to: Dictionary[int, int] = {}
## Loose things are drawn in batches, one per shape (the nodes stay hidden); the slot of each shown
## thing, by its node id. One draw call per thing made big piles and a big crew slow.
var _pile: Node2D = Node2D.new()
## What golems packed (`pack`). Its things stay in `_lying`, but not in `_by_level` and `_spots`.
var _bundles: Bundles = Bundles.new()
var _batches: Dictionary[int, ThingBatch] = {}
var _slots: Dictionary[int, int] = {}
## Per level, how far right things could lie when last looked (`_push_along`).
var _edges: Dictionary[int, float] = {}


func _init(new_ground_y: float, new_left_edge: float) -> void:
	ground_y = new_ground_y
	left_edge = new_left_edge
	add_child(_pile)
	add_child(_bundles)


## Takes over the drawing of a thing that came loose (or was dropped). It flies towards home; with
## `land_x`, it is thrown so that it first touches the ground there (from high up the mountain,
## things tumble down to its foot instead of landing behind it).
func throw(node: MeshInstance2D, land_x: float = NAN) -> void:
	var bit: Bit = Bit.new()
	bit.node = node
	bit.position = node.position
	bit.rotation = node.rotation
	bit.id = node.get_instance_id()
	bit.speed = Vector2(randf_range(-520.0, -110.0), randf_range(-620.0, -150.0))
	bit.spin = randf_range(-9.0, 9.0)
	bit.level = 0 if pit == null else pit.level_under(bit.position.y)
	bit.left = _left_of(bit.level)
	bit.right = _right_of(bit.level)
	bit.floor_y = floor_of(bit.level)
	bit.floor_y += randf_range(0.0, FLOOR_DEEP if bit.level == 0 else WALKWAY_DEEP)
	if bit.position.x > bit.right:
		# Loose high up the slope over a deep level's face: it tumbles down to the foot of that face.
		if is_nan(land_x):
			land_x = bit.right - randf_range(SPOT, DOWN_THE_SLOPE)
		bit.right = INF
	if not is_nan(land_x):
		land_x = maxf(land_x, bit.left + SPOT)
		var drop: float = maxf(0.0, bit.floor_y - bit.position.y)
		var rise: float = bit.speed.y
		var flight: float = (-rise + sqrt(rise * rise + 2.0 * GRAVITY * drop)) / GRAVITY
		bit.speed.x = (land_x - bit.position.x) / maxf(flight, 0.1)
	node.remove_meta(LYING)
	node.remove_meta(CLAIMED)
	node.scale = Vector2.ONE
	# Drawn in the batch of its shape, like the lying things.
	node.visible = false
	_show(node)
	bit.batch = _batch_of(node)
	_flying.append(bit)
	_flying_to[bit.level] = _flying_to.get(bit.level, 0) + 1


## Throws the `things` just taken from here (`take`) in an arc to `to`. They stay loose things of this
## `Debris` until all have landed; then `landed` gets them (things: Array[MeshInstance2D]). No one can be
## bonked by them, and they belong to no pile on the way.
func toss(things: Array[MeshInstance2D], to: Vector2, landed: Callable) -> void:
	var handful: Handful = Handful.new()
	handful.things = things
	handful.to = to
	handful.landed = landed
	var far: float = 0.0
	for node: MeshInstance2D in things:
		handful.from.append(node.position)
		far = maxf(far, node.position.distance_to(to))
		node.visible = false
		_show(node)
	handful.seconds = clampf(far / TOSS_SPEED, TOSS_SECONDS.x, TOSS_SECONDS.y)
	handful.apart = TOSS_SPREAD / maxi(things.size(), 1)
	handful.arc = clampf(far * 0.3, TOSS_ARC.x, TOSS_ARC.y)
	_handfuls.append(handful)


## How many things your fist threw are in the air.
func tossed_count() -> int:
	var count_all: int = 0
	for handful: Handful in _handfuls:
		count_all += handful.things.size()
	return count_all


## Moves the handfuls on; those that are all down go to whoever waits for them.
func _move_handfuls(delta: float) -> void:
	var down: Array[Handful] = []
	for handful: Handful in _handfuls:
		handful.time += delta
		for i: int in handful.things.size():
			var node: MeshInstance2D = handful.things[i]
			var share: float = (handful.time - i * handful.apart) / handful.seconds
			share = clampf(share, 0.0, 1.0)
			node.position = handful.from[i].lerp(handful.to, share)
			node.position.y -= 4.0 * handful.arc * share * (1.0 - share)
			# Whole quarter turns, so that its pixels stay square.
			node.rotation = floorf(share * 6.0) * PI / 2.0
			_batch_of(node).place(_slots[node.get_instance_id()], node.transform)
		if handful.time >= handful.seconds + TOSS_SPREAD:
			down.append(handful)
	for handful: Handful in down:
		_handfuls.erase(handful)
		for node: MeshInstance2D in handful.things:
			_unshow(node)
			node.visible = true
		handful.landed.call(handful.things)


## True when `point` is on what lies on `level`: in the heap as it is drawn, or a little above it.
func is_pile_at(point: Vector2, level: int) -> bool:
	if lying_on(level) == 0:
		return false
	var floor_y: float = floor_of(level)
	if point.y > floor_y + UNDER_PILE or point.y < floor_y - _rise_of(SHOWN_PER_SPOT) - OVER_PILE:
		return false
	for bundle: Bundles.Bundle in _bundles.on(level):
		if absf(bundle.at.x - point.x) <= OVER_PILE and point.y >= floor_y - 2.0 * OVER_PILE:
			return true
	for side: int in [0, -1, 1]:
		var x: float = point.x + side * SPOT
		var here: Array = _spots.get(floori(x / SPOT) * 128 + level, [])
		if not here.is_empty() and point.y >= floor_y - _rise_of(here.size()) - OVER_PILE:
			return true
	return false


## Puts a loose thing straight down where it is, as if it had landed there.
func lay(node: MeshInstance2D) -> void:
	node.scale = Vector2.ONE * LYING_SCALE
	node.visible = false
	_show(node)
	_lie(node)


## Every loose thing (`Mountain.THING`) and where it lies: the lying ones oldest first, then those
## still in the air, where they will land; and which bundle each is in (-1: none).
func to_save() -> Dictionary:
	var ids: PackedInt32Array = []
	var spots: PackedVector2Array = []
	var turns: PackedFloat32Array = []
	var packs: PackedInt32Array = []
	var bundles: Array[Bundles.Bundle] = _bundles.all()
	for node: MeshInstance2D in _lying:
		packs.append(bundles.find(Bundles.of(node)))
		ids.append(node.get_meta(Mountain.THING, -1))
		spots.append(node.position)
		turns.append(node.rotation)
	for bit: Bit in _flying:
		ids.append(bit.node.get_meta(Mountain.THING, -1))
		spots.append(Vector2(minf(bit.position.x, _right_of(bit.level)), bit.floor_y))
		turns.append(bit.rotation)
		packs.append(-1)
	# What your fist threw lies where it was: it is thrown again after loading.
	for handful: Handful in _handfuls:
		for i: int in handful.things.size():
			ids.append(handful.things[i].get_meta(Mountain.THING, -1))
			spots.append(handful.from[i])
			turns.append(0.0)
			packs.append(-1)
	return {"ids": ids, "spots": spots, "turns": turns, "packs": packs}


## The drawings of everything loose: lying, flying, then thrown.
func things() -> Array[MeshInstance2D]:
	var all: Array[MeshInstance2D] = _lying.duplicate()
	for bit: Bit in _flying:
		all.append(bit.node)
	for handful: Handful in _handfuls:
		all.append_array(handful.things)
	return all


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for node: MeshInstance2D in things():
			if is_instance_valid(node) and node.get_parent() == null:
				node.free()


## Everything loose, in the air or on the ground.
func count() -> int:
	return _flying.size() + _lying.size() + tossed_count()


func lying_count() -> int:
	return _lying.size()


## The thing that has been lying around the longest, or null.
func oldest_lying() -> MeshInstance2D:
	return null if _lying.is_empty() else _lying[0]


## The thing that has been lying on this level the longest (one in a bundle when nothing else lies
## there), or null.
func oldest_on(level: int) -> MeshInstance2D:
	var here: Array = _by_level.get(level, [])
	if not here.is_empty():
		return here[0]
	var bundles: Array = _bundles.on(level)
	return null if bundles.is_empty() else (bundles[0] as Bundles.Bundle).things[0]


## How many things on this level no golem has packed yet.
func unpacked_on(level: int) -> int:
	return (_by_level.get(level, []) as Array).size()


## The bundles on this level, oldest first.
func bundles_on(level: int) -> Array:
	return _bundles.on(level)


## Where a golem on `level` best stands to pack: the x with the most unpacked things within `reach`,
## or NAN when fewer than `least` lie there.
func pack_spot(level: int, reach: float, least: int) -> float:
	if unpacked_on(level) < least:
		return NAN
	var counts: Dictionary[int, int] = {}
	for node: MeshInstance2D in _by_level[level]:
		if _can_pack(node):
			var spot: int = floori(node.position.x / SPOT)
			counts[spot] = counts.get(spot, 0) + 1
	var side: int = floori(reach / SPOT)
	var best: int = 0
	var best_x: float = NAN
	for spot: int in counts:
		# The best place has a spot with something in it at its left end.
		var sum: int = 0
		for other: int in range(spot, spot + 2 * side):
			sum += counts.get(other, 0)
		if sum > best:
			best = sum
			best_x = (spot + side) * SPOT
	return best_x if best >= least else NAN


## A golem packs the oldest things within `reach` of `x` on `level` into a bundle: at most `most`, and
## none when there are fewer than `least`. Gives how many.
func pack(level: int, x: float, reach: float, most: int, least: int) -> int:
	var things: Array[MeshInstance2D] = []
	for node: MeshInstance2D in _by_level.get(level, []):
		if things.size() >= most:
			break
		if absf(node.position.x - x) <= reach and _can_pack(node):
			things.append(node)
	if things.is_empty() or things.size() < least:
		return 0
	bundle_up(things, level, x)
	return things.size()


## Makes one bundle of these things lying on `level` (packing, or loading a save).
func bundle_up(things: Array[MeshInstance2D], level: int, x: float) -> void:
	var gone: Dictionary[MeshInstance2D, bool] = {}
	var heaps: Dictionary[int, bool] = {}
	for node: MeshInstance2D in things:
		gone[node] = true
		heaps[_spot_of(node)] = true
		_unshow(node)
		node.visible = false
	var left: Callable = func(node: MeshInstance2D) -> bool: return not gone.has(node)
	# All at once: hundreds of things one by one took longer than a frame may (#147).
	_by_level[level] = (_by_level.get(level, []) as Array).filter(left)
	for spot: int in heaps:
		_spots[spot] = (_spots.get(spot, []) as Array).filter(left)
		_settle(_spots[spot])
	_bundles.make(
		things, level, x, floor_of(level) + BUNDLE_BELOW, _left_of(level), _bundles_right(level)
	)


## Not what a hauler is on its way to, and no find: that is clicked or carried home as it is.
func _can_pack(node: MeshInstance2D) -> bool:
	if node.has_meta(CLAIMED):
		return false
	return grid == null or not grid.finds.has(node.get_meta(Mountain.THING, -1))


## How many things lie on this level of the pit (0: the ground).
func lying_on(level: int) -> int:
	return _on_level.get(level, 0)


## How many things lie on this level or fly to it: the pile at its face (spec 07 §5).
func loose_on(level: int) -> int:
	return lying_on(level) + _flying_to.get(level, 0)


## Hands over up to `most` of the things lying longest that no hauler goes for.
## They go straight to the press, as if hauled home (`MountainRules.most_loose`). The caller's
## from now on.
func take_oldest(most: int) -> Array[MeshInstance2D]:
	var taken: Array[MeshInstance2D] = []
	if most <= 0:
		return taken
	var gone: Dictionary[MeshInstance2D, bool] = {}
	var spots: Dictionary[int, bool] = {}
	for node: MeshInstance2D in _lying:
		if taken.size() >= most:
			break
		if node.has_meta(CLAIMED) or node.has_meta(Bundles.BUNDLE):
			continue
		taken.append(node)
		gone[node] = true
		spots[_spot_of(node)] = true
		_on_level[level_of(node)] = lying_on(level_of(node)) - 1
		_unshow(node)
		node.visible = true
		node.remove_meta(LYING)
	# All lists at once: one by one, each would be looked through again for every thing taken.
	var still: Callable = func(node: MeshInstance2D) -> bool: return not gone.has(node)
	_lying.assign(_lying.filter(still))
	for level: int in _by_level:
		_by_level[level] = _by_level[level].filter(still)
	for spot: int in spots:
		var here: Array = _spots[spot].filter(still)
		_spots[spot] = here
		_settle(here)
	return taken


## The level a lying thing lies on.
static func level_of(node: MeshInstance2D) -> int:
	return node.get_meta(LEVEL, 0)


## Hands over up to `most` things lying on `level` within `reach` of `x`, oldest first; with nothing
## else there, out of a bundle (unless `loose_only`). They are the caller's to show from now on.
func take(
	x: float, reach: float, most: int, level: int = 0, loose_only: bool = false
) -> Array[MeshInstance2D]:
	var taken: Array[MeshInstance2D] = []
	if most <= 0 or lying_on(level) == 0:
		return taken
	# Only the spots within reach: each is oldest first, so its first `most` within reach are all
	# it can give.
	for spot: int in range(floori((x - reach) / SPOT), floori((x + reach) / SPOT) + 1):
		var here: Array = _spots.get(spot * 128 + level, [])
		var from_here: int = 0
		for node: MeshInstance2D in here:
			if from_here >= most:
				break
			if absf(node.position.x - x) <= reach:
				taken.append(node)
				from_here += 1
	if taken.size() > most:
		taken.sort_custom(_is_older)
		taken.resize(most)
	if not loose_only:
		for bundle: Bundles.Bundle in _bundles.on(level):
			if taken.size() < most and absf(bundle.at.x - x) <= reach:
				taken.append_array(_top_of(bundle, most - taken.size()))
	_hand_over(taken)
	return taken


## Hands over up to `most` things of the bundle `node` is in, all at once.
func take_packed(node: MeshInstance2D, most: int) -> Array[MeshInstance2D]:
	var taken: Array[MeshInstance2D] = _top_of(Bundles.of(node), most)
	_hand_over(taken)
	return taken


## The last `most` things of a bundle: its first one is what a hauler claims, so it goes last.
func _top_of(bundle: Bundles.Bundle, most: int) -> Array[MeshInstance2D]:
	return bundle.things.slice(maxi(0, bundle.things.size() - most))


## How many loose things stay when more than `most` lie and fly around.
static func press_goal(most: int) -> int:
	return roundi(most * PRESS_DOWN_TO)


static func _is_older(a: MeshInstance2D, b: MeshInstance2D) -> bool:
	return a.get_meta(ORDER, 0) < b.get_meta(ORDER, 0)


## These lying things are no longer lying here: they are the caller's.
func _hand_over(taken: Array[MeshInstance2D]) -> void:
	for node: MeshInstance2D in taken:
		if not node.has_meta(LIFTED):
			carried += 1
		_forget(node)


## Takes a lying thing out of every list.
func _forget(node: MeshInstance2D) -> void:
	_lying.erase(node)
	_on_level[level_of(node)] = lying_on(level_of(node)) - 1
	if node.has_meta(Bundles.BUNDLE):
		_bundles.take_out(node)
	else:
		(_by_level.get(level_of(node), []) as Array).erase(node)
		_leave_heap(node)
	node.visible = true
	node.remove_meta(LYING)
	node.remove_meta(CLAIMED)


## The thing hauler `who` goes to fetch on `level`: the one it already claimed while that still lies
## there, else a bundle (its first thing), else the one lying longest there, that no other hauler has
## claimed (now claimed for `who`); or null. With `packed_only`, only a bundle.
func claim(who: int, level: int = 0, packed_only: bool = false) -> MeshInstance2D:
	var mine: Variant = _claims.get(who)
	if is_instance_valid(mine) and (mine as Node).has_meta(LYING):
		var node: MeshInstance2D = mine
		var fits: bool = not packed_only or node.has_meta(Bundles.BUNDLE)
		if fits and node.get_meta(CLAIMED, 0) == who and level_of(node) == level:
			return node
	release(who)
	if lying_on(level) == 0:
		return null
	for bundle: Bundles.Bundle in _bundles.on(level):
		if not bundle.things[0].has_meta(CLAIMED):
			return _claimed(bundle.things[0], who)
	if packed_only:
		return null
	# Claimed things are taken first, so only about one per hauler is passed over here.
	for node: MeshInstance2D in _by_level.get(level, []):
		if not node.has_meta(CLAIMED):
			return _claimed(node, who)
	return null


func _claimed(node: MeshInstance2D, who: int) -> MeshInstance2D:
	node.set_meta(CLAIMED, who)
	_claims[who] = node
	return node


## Hauler `who` no longer goes for what it claimed.
func release(who: int) -> void:
	var mine: Variant = _claims.get(who)
	_claims.erase(who)
	if is_instance_valid(mine) and (mine as Node).get_meta(CLAIMED, 0) == who:
		(mine as Node).remove_meta(CLAIMED)


## Whether another smasher may leave its full face on this level to help carry: at most one every
## `pause` seconds, so that they never all leave at once and find the pile empty when they come back.
func lets_help(level: int, pause: float) -> bool:
	if _time < _help_from.get(level, 0.0):
		return false
	_help_from[level] = _time + pause
	return true


## True while this thing is loose here: lying, flying or thrown by your fist.
func is_loose(node: MeshInstance2D) -> bool:
	if node.has_meta(LYING):
		return true
	if _flying.any(func(bit: Bit) -> bool: return bit.node == node):
		return true
	return _handfuls.any(func(handful: Handful) -> bool: return node in handful.things)


## Takes this one loose thing away, flying or lying (a clicked find). It is the caller's from now
## on. False when it is not loose here.
func pick(node: MeshInstance2D) -> bool:
	for bit: Bit in _flying:
		if bit.node == node:
			_flying.erase(bit)
			_flying_to[bit.level] -= 1
			node.rotation = bit.rotation
			node.scale = Vector2.ONE * bit.size
			_unshow(node)
			return true
	for handful: Handful in _handfuls:
		var at: int = handful.things.find(node)
		if at >= 0:
			handful.things.remove_at(at)
			handful.from.remove_at(at)
			_unshow(node)
			node.visible = true
			return true
	if not node.has_meta(LYING) or not _lying.has(node):
		return false
	_forget(node)
	return true


## Things coming down from above at least `min_speed` fast that have not had their try at bonking,
## between the heights `top` and `bottom`.
func falling(min_speed: float, top: float = -INF, bottom: float = INF) -> Array[MeshInstance2D]:
	var found: Array[MeshInstance2D] = []
	for bit: Bit in _flying:
		if bit.landed or bit.speed.y < min_speed:
			continue
		var y: float = bit.position.y
		if y >= top and y <= bottom and not bit.node.has_meta(Bonks.SPENT):
			found.append(bit.node)
	return found


## The thing springs off the head it hit (nothing happens when it is not a loose one).
func bounce_off(node: MeshInstance2D) -> void:
	for bit: Bit in _flying:
		if bit.node == node:
			bit.speed = Vector2(randf_range(-160.0, 160.0), -520.0)
			bit.spin = randf_range(-12.0, 12.0)


func _process(delta: float) -> void:
	_time += delta
	_push_along()
	_move_handfuls(delta)
	var still_flying: Array[Bit] = []
	for bit: Bit in _flying:
		var flying: bool = _move(bit, delta)
		bit.node.position = bit.position
		if flying:
			still_flying.append(bit)
			# Pixel art tumbles by whole quarter turns, so that its pixels stay square.
			var turn: float = snappedf(bit.rotation, PI / 2.0)
			bit.batch.place(
				_slots[bit.id], Transform2D(turn, Vector2(bit.size, bit.size), 0.0, bit.position)
			)
		else:
			_flying_to[bit.level] -= 1
			bit.node.rotation = snappedf(bit.rotation, PI / 2.0)
			bit.node.scale = Vector2.ONE * bit.size
			if not _caught(bit):
				_lie(bit.node)
	_flying = still_flying


## Moves one thing; false when it has come to rest.
func _move(bit: Bit, delta: float) -> bool:
	var before: Vector2 = bit.position
	# Exact for steady gravity, so that a long frame does not make things fall short.
	bit.position += bit.speed * delta + Vector2(0.0, 0.5 * GRAVITY * delta * delta)
	bit.speed.y += GRAVITY * delta
	bit.rotation += bit.spin * delta
	bit.size = move_toward(bit.size, LYING_SCALE, delta * 0.4)
	var floor_y: float = bit.floor_y
	if bit.speed.y > 0.0 and bit.position.y > bit.floor_y - _rise_of(SHOWN_PER_SPOT):
		# It comes down on the heap that lies there.
		floor_y -= heap_height(bit.position.x, bit.level)
	var down: bool = bit.position.y > floor_y and bit.speed.y > 0.0
	if down and bit.position.y > before.y:
		# It touches the ground where its way crossed it, not where a long frame overshot to.
		var share: float = clampf((floor_y - before.y) / (bit.position.y - before.y), 0.0, 1.0)
		bit.position.x = lerpf(before.x, bit.position.x, share)
	if bit.position.x < bit.left:
		bit.position.x = bit.left
		bit.speed.x = absf(bit.speed.x) * 0.5
	elif bit.position.x > bit.right:
		bit.position.x = bit.right
		bit.speed.x = -absf(bit.speed.x) * 0.5
	if not down:
		return true
	bit.position.y = floor_y
	bit.landed = true
	if bit.speed.y * 0.35 < REST_BELOW:
		# The thing itself lies on the floor; its drawing on the heap (`_place`).
		bit.position.y = bit.floor_y
		bit.size = LYING_SCALE
		return false
	bit.speed = Vector2(bit.speed.x * 0.6, -bit.speed.y * 0.35)
	bit.spin *= 0.5
	return true


## Spec 08b §4 (A4): a thing that came down over a belt reaching its face may fall onto the band
## (`Belts.catch`); then it is the belt's and true. Finds lie, to be clicked.
func _caught(bit: Bit) -> bool:
	if belts == null or (grid != null and grid.finds.has(bit.node.get_meta(Mountain.THING, -1))):
		return false
	if not belts.loader.catch(bit.level, bit.position.x, bit.node):
		return false
	_unshow(bit.node)
	bit.node.visible = true
	if not bit.node.has_meta(LIFTED):
		carried += 1
	return true


func _lie(node: MeshInstance2D) -> void:
	node.set_meta(LYING, true)
	var level: int = 0 if pit == null else pit.level_at(node.position.y)
	# The face may have moved on while it flew.
	node.position.x = minf(node.position.x, _right_of(level))
	node.set_meta(LEVEL, level)
	node.set_meta(ORDER, _next_order)
	_next_order += 1
	_on_level[level] = lying_on(level) + 1
	_lying.append(node)
	(_by_level.get_or_add(level, []) as Array).append(node)
	var here: Array = _spots.get_or_add(_spot_of(node), [])
	here.append(node)
	if here.size() <= SHOWN_PER_SPOT:
		_place(node, here.size() - 1)
	else:
		_unshow(node)


## Where the mountain slid over what lies there, it pushes the heap along: nothing loose ever lies over
## the mountain (spec 08b §6). Whole spots move at once, so that each stays oldest first.
func _push_along() -> void:
	for level: int in _on_level:
		var right: float = _right_of(level)
		var before: float = _edges.get(level, INF)
		_edges[level] = right
		if right >= before or lying_on(level) == 0:
			continue
		var moved: Array[MeshInstance2D] = []
		for node: MeshInstance2D in _by_level.get(level, []):
			if node.position.x > right:
				moved.append(node)
		_bundles.push_along(level, _left_of(level), _bundles_right(level))
		if moved.is_empty():
			continue
		var left: Array[int] = []
		for node: MeshInstance2D in moved:
			var spot: int = _spot_of(node)
			if not spot in left:
				left.append(spot)
		for spot: int in left:
			_spots[spot] = _spots[spot].filter(
				func(node: MeshInstance2D) -> bool: return node.position.x <= right
			)
		var into: Dictionary[int, bool] = {}
		for node: MeshInstance2D in moved:
			_unshow(node)
			# Always the same for the same thing: chance here would change every seeded test.
			var back: float = fmod(node.get_meta(ORDER, 0) * 7.0, PUSHED)
			node.position.x = maxf(right - back, _left_of(level))
			(_spots.get_or_add(_spot_of(node), []) as Array).append(node)
			into[_spot_of(node)] = true
		for spot: int in into:
			_spots[spot].sort_custom(_is_older)
			for i: int in range(SHOWN_PER_SPOT, _spots[spot].size()):
				_unshow(_spots[spot][i])
			_settle(_spots[spot])
		for spot: int in left:
			_settle(_spots[spot])


## The thing is gone from its heap (picked up or packed): the next hidden one in its spot comes to the
## top.
func _leave_heap(node: MeshInstance2D) -> void:
	_unshow(node)
	var here: Array = _spots.get(_spot_of(node), [])
	here.erase(node)
	_settle(here)


## The heap of a spot sinks after something was taken from it: its first things are drawn, each in its
## place.
func _settle(here: Array) -> void:
	for i: int in mini(SHOWN_PER_SPOT, here.size()):
		var node: MeshInstance2D = here[i]
		_show(node)
		_place(node, i)


## How high above the floor the thing at `index` in its spot is drawn.
static func _rise_of(index: int) -> float:
	return maxi(0, mini(index, SHOWN_PER_SPOT - 1) - FLAT + 1) * RISE


## How high the heap at `x` on this level is: the next thing that comes down there lands on it.
func heap_height(x: float, level: int) -> float:
	var here: Array = _spots.get(floori(x / SPOT) * 128 + level, [])
	return _rise_of(here.size())


## True when this loose thing is drawn: it flies, or lies on top of its spot.
func is_shown(node: MeshInstance2D) -> bool:
	return _slots.has(node.get_instance_id())


## Draws a lying thing in the batch of its shape.
func _show(node: MeshInstance2D) -> void:
	var id: int = node.get_instance_id()
	if _slots.has(id):
		return
	_slots[id] = _batch_of(node).add(id, node.transform)


## The batch that draws things of this one's shape.
func _batch_of(node: MeshInstance2D) -> ThingBatch:
	var key: int = node.mesh.get_instance_id()
	if not _batches.has(key):
		var batch: ThingBatch = ThingBatch.new(node.mesh)
		_pile.add_child(batch)
		_batches[key] = batch
	return _batches[key]


## Moves the drawing of a shown lying thing to its place in the heap: `index` in its spot. Only the
## drawing is raised; the thing itself lies on the floor, where the haulers find it.
func _place(node: MeshInstance2D, index: int) -> void:
	var id: int = node.get_instance_id()
	if not _slots.has(id):
		return
	var pose: Transform2D = node.transform
	pose.origin.y -= _rise_of(index)
	_batches[node.mesh.get_instance_id()].place(_slots[id], pose)


func _unshow(node: MeshInstance2D) -> void:
	var id: int = node.get_instance_id()
	if not _slots.has(id):
		return
	var slot: int = _slots[id]
	var moved: int = _batches[node.mesh.get_instance_id()].remove(slot)
	if moved >= 0:
		_slots[moved] = slot
	_slots.erase(id)


## A spot on the ground of one level: the same x on two levels are two spots.
func _spot_of(node: MeshInstance2D) -> int:
	return floori(node.position.x / SPOT) * 128 + level_of(node)


## Where things land on a level: the ground, or the level's planks in the pit.
func floor_of(level: int) -> float:
	return ground_y if pit == null else ground_y + pit.level_y(level) - pit.level_y(0)


## Nothing on this level lies further right than this: just in front of its face.
func _right_of(level: int) -> float:
	return INF if pit == null else maxf(pit.right_edge(grid, level), _left_of(level))


## The middle of a bundle on this level stands at most here, so that all of it is in front of the face.
func _bundles_right(level: int) -> float:
	return maxf(_right_of(level) - Bundles.SIZE.x / 2.0, _left_of(level))


## Nothing on this level flies or lies further left than this.
func _left_of(level: int) -> float:
	return left_edge if pit == null else maxf(left_edge, pit.left_edge(level))
