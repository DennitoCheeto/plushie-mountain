class_name Debris
extends Node2D
## Things knocked loose: they fly towards home, bounce and stay lying until a hauler takes them.
## Down in the pit (spec 06 §4) they land on the floor of the level below them, and only that
## level's haulers take them.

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
## The ground is split into spots this wide; only the oldest few things in each spot are drawn, the
## rest lie hidden underneath. A big pile then costs no more to draw than a small one.
const SPOT: float = 24.0
const SHOWN_PER_SPOT: int = 4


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
	## The level it lands on, and how far left it can fly there.
	var level: int = 0
	var left: float
	## It has touched the ground, so it is no longer falling from above.
	var landed: bool = false


var ground_y: float
## Nothing flies or lies further left than this.
var left_edge: float
## The quarry's levels; without it everything lands on the ground.
var pit: Pit

var _flying: Array[Bit] = []
## In the order they came to rest.
var _lying: Array[MeshInstance2D] = []
## Which thing each hauler (by id) is on its way to. Values may have been freed in the meantime.
var _claims: Dictionary[int, Variant] = {}
## What lies in each spot, oldest first.
var _spots: Dictionary[int, Array] = {}
## How many things lie on each level.
var _on_level: Dictionary[int, int] = {}
## Loose things are drawn in batches, one per shape (the nodes stay hidden); the slot of each shown
## thing, by its node id. One draw call per thing made big piles and a big crew slow.
var _pile: Node2D = Node2D.new()
var _batches: Dictionary[int, ThingBatch] = {}
var _slots: Dictionary[int, int] = {}


func _init(new_ground_y: float, new_left_edge: float) -> void:
	ground_y = new_ground_y
	left_edge = new_left_edge
	add_child(_pile)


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
	bit.floor_y = _floor_of(bit.level) + randf_range(0.0, 30.0)
	if not is_nan(land_x):
		land_x = maxf(land_x, bit.left + SPOT)
		var drop: float = maxf(0.0, bit.floor_y - bit.position.y)
		var rise: float = bit.speed.y
		var flight: float = (-rise + sqrt(rise * rise + 2.0 * GRAVITY * drop)) / GRAVITY
		bit.speed.x = (land_x - bit.position.x) / maxf(flight, 0.1)
	node.remove_meta(LYING)
	node.remove_meta(CLAIMED)
	node.scale = Vector2.ONE
	add_child(node)
	# Drawn in the batch of its shape, like the lying things.
	node.visible = false
	_show(node)
	bit.batch = _batch_of(node)
	_flying.append(bit)


## Puts a loose thing straight down where it is, as if it had landed there.
func lay(node: MeshInstance2D) -> void:
	node.scale = Vector2.ONE * LYING_SCALE
	add_child(node)
	node.visible = false
	_show(node)
	_lie(node)


## Every loose thing (`Mountain.THING`) and where it lies: the lying ones oldest first, then those
## still in the air, where they will land.
func to_save() -> Dictionary:
	var ids: PackedInt32Array = []
	var spots: PackedVector2Array = []
	var turns: PackedFloat32Array = []
	for node: MeshInstance2D in _lying:
		ids.append(node.get_meta(Mountain.THING, -1))
		spots.append(node.position)
		turns.append(node.rotation)
	for bit: Bit in _flying:
		ids.append(bit.node.get_meta(Mountain.THING, -1))
		spots.append(Vector2(bit.position.x, bit.floor_y))
		turns.append(bit.rotation)
	return {"ids": ids, "spots": spots, "turns": turns}


## Everything loose, in the air or on the ground.
func count() -> int:
	return _flying.size() + _lying.size()


func lying_count() -> int:
	return _lying.size()


## The thing that has been lying around the longest, or null.
func oldest_lying() -> MeshInstance2D:
	return null if _lying.is_empty() else _lying[0]


## How many things lie on this level of the pit (0: the ground).
func lying_on(level: int) -> int:
	return _on_level.get(level, 0)


## The level a lying thing lies on.
static func level_of(node: MeshInstance2D) -> int:
	return node.get_meta(LEVEL, 0)


## Hands over up to `most` things lying on `level` within `reach` of `x`, oldest first. They are
## the caller's to show from now on.
func take(x: float, reach: float, most: int, level: int = 0) -> Array[MeshInstance2D]:
	var taken: Array[MeshInstance2D] = []
	for node: MeshInstance2D in _lying:
		if taken.size() >= most:
			break
		if absf(node.position.x - x) <= reach and level_of(node) == level:
			taken.append(node)
	for node: MeshInstance2D in taken:
		_lying.erase(node)
		_leave_spot(node)
		node.remove_meta(LYING)
		node.remove_meta(CLAIMED)
		remove_child(node)
	return taken


## The thing hauler `who` goes to fetch on `level`: the one it already claimed while that still lies
## there, else the one lying longest there that no other hauler has claimed (now claimed for
## `who`); or null.
func claim(who: int, level: int = 0) -> MeshInstance2D:
	var mine: Variant = _claims.get(who)
	if is_instance_valid(mine) and (mine as Node).has_meta(LYING):
		var node: MeshInstance2D = mine
		if node.get_meta(CLAIMED, 0) == who and level_of(node) == level:
			return node
	release(who)
	if lying_on(level) == 0:
		return null
	for node: MeshInstance2D in _lying:
		if not node.has_meta(CLAIMED) and level_of(node) == level:
			node.set_meta(CLAIMED, who)
			_claims[who] = node
			return node
	return null


## Hauler `who` no longer goes for what it claimed.
func release(who: int) -> void:
	var mine: Variant = _claims.get(who)
	_claims.erase(who)
	if is_instance_valid(mine) and (mine as Node).get_meta(CLAIMED, 0) == who:
		(mine as Node).remove_meta(CLAIMED)


## Takes this one loose thing away, flying or lying (a clicked find). It is the caller's from now
## on. False when it is not loose here.
func pick(node: MeshInstance2D) -> bool:
	for bit: Bit in _flying:
		if bit.node == node:
			_flying.erase(bit)
			node.rotation = bit.rotation
			node.scale = Vector2.ONE * bit.size
			_unshow(node)
			remove_child(node)
			return true
	if not _lying.has(node):
		return false
	_lying.erase(node)
	_leave_spot(node)
	node.remove_meta(LYING)
	node.remove_meta(CLAIMED)
	remove_child(node)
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
			bit.node.rotation = snappedf(bit.rotation, PI / 2.0)
			bit.node.scale = Vector2.ONE * bit.size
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
	var down: bool = bit.position.y > bit.floor_y and bit.speed.y > 0.0
	if down and bit.position.y > before.y:
		# It touches the ground where its way crossed it, not where a long frame overshot to.
		var share: float = clampf((bit.floor_y - before.y) / (bit.position.y - before.y), 0.0, 1.0)
		bit.position.x = lerpf(before.x, bit.position.x, share)
	if bit.position.x < bit.left:
		bit.position.x = bit.left
		bit.speed.x = absf(bit.speed.x) * 0.5
	if not down:
		return true
	bit.position.y = bit.floor_y
	bit.landed = true
	if bit.speed.y * 0.35 < REST_BELOW:
		bit.size = LYING_SCALE
		return false
	bit.speed = Vector2(bit.speed.x * 0.6, -bit.speed.y * 0.35)
	bit.spin *= 0.5
	return true


func _lie(node: MeshInstance2D) -> void:
	node.set_meta(LYING, true)
	var level: int = 0 if pit == null else pit.level_at(node.position.y)
	node.set_meta(LEVEL, level)
	_on_level[level] = lying_on(level) + 1
	_lying.append(node)
	var here: Array = _spots.get_or_add(_spot_of(node), [])
	here.append(node)
	if here.size() <= SHOWN_PER_SPOT:
		_place(node)
	else:
		_unshow(node)


## The thing is picked up: it shows again, and the next hidden one in its spot comes to the top.
func _leave_spot(node: MeshInstance2D) -> void:
	_on_level[level_of(node)] = lying_on(level_of(node)) - 1
	_unshow(node)
	node.visible = true
	var here: Array = _spots.get(_spot_of(node), [])
	here.erase(node)
	for i: int in mini(SHOWN_PER_SPOT, here.size()):
		_show(here[i] as MeshInstance2D)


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


## Moves the drawing of a shown thing to where the thing is now.
func _place(node: MeshInstance2D) -> void:
	var id: int = node.get_instance_id()
	if _slots.has(id):
		_batches[node.mesh.get_instance_id()].place(_slots[id], node.transform)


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
func _floor_of(level: int) -> float:
	return ground_y if pit == null else ground_y + pit.level_y(level) - pit.level_y(0)


## Nothing on this level flies or lies further left than this.
func _left_of(level: int) -> float:
	return left_edge if pit == null else maxf(left_edge, pit.left_edge(level))
