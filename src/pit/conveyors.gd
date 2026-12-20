class_name Conveyors
extends Node2D
## Draws the conveyor belts (spec 06 §5): a rubber band sliding over a wooden frame on legs, a drum
## spinning at each end, the things riding on it and behind it the heap waiting at its start (spec
## 08 §7: it grows with what waits). Its signs are `BeltSigns`. The second and third home belts run on
## longer legs above the first. A wider belt shows each further lane a little behind and above the one
## before; the hand-cranked belt (era 1) has a crank turning on its start drum. The junk pipe (era 3)
## is a glass tube from the deepest lift stop up and over to the home belts' pile, the junk shooting up
## inside it. What reaches the press is tipped in once a second (`delivered`). The things on the belts
## wait outside the scene; they are drawn in batches. Everything in art pixels from `tools/art/pit.js`.

## These things (the ids of their kinds) came off the home belts at the press.
signal delivered(kinds: Array[StringName])

## What reached the press is tipped in this often, all at once.
const TIP_SECONDS: float = 1.0
## How high the legs lift the band and frame off the floor, for each home belt spot (a belt along a
## level stands like the first).
const RAISE: PackedFloat32Array = [16.0, 72.0, 128.0]
## Each further lane of a wider belt lies this many art pixels behind (above) the one before.
const LANE_RISE: float = 3.0
const LANE_SHIFT: float = 5.0
## A leg under the frame every this many pixels, and one at each end.
const LEG_EVERY: float = 200.0
## A thing on the band lies this far above the band's top; a heap lies this far above the floor.
const ON_BAND: float = 8.0
const ON_FLOOR: float = 8.0
## The heap at a belt's start: up to `HEAP_ALL` waiting things are all drawn, of more only a share
## that still grows (`heap_shown`), never more than `HEAP_MOST`. They lie this far apart; the heap
## is highest `HEAP_BACK` left of the belt's start and runs out to the left, behind the belt. To the
## right it is `HEAP_STEEP` times as steep (there are the lifts or the face), and going one row up
## counts like going `HEAP_RISE` to the left.
const HEAP_ALL: int = 60
const HEAP_MOST: int = 400
const HEAP_GROWS: float = 0.37
const HEAP_STEP: Vector2 = Vector2(14.0, -12.0)
const HEAP_BACK: float = 24.0
const HEAP_STEEP: float = 3.0
const HEAP_RISE: float = 1.4
## Seen from far away only every so many things on a belt are drawn, so that they are at least this many
## view pixels apart: on a belt to the far end all of them would be a grey line, and slow.
const APART: float = 6.0
## Set on a thing in a pile while it waits outside the scene (`_set_aside`).
const ASIDE: StringName = &"set_aside"
## Where the things of a heap lie, in steps from its middle, the first to come first.
static var _heap_places: PackedVector2Array = []

var belts: Belts
## The part of the world in view: only that much is drawn.
var view: Rect2 = Rect2(0, 0, 1920, 1080)
## How many view pixels an art pixel is wide at the zoom of now; `Main` keeps it up to date.
var art_on_screen: float = PixelArt.ART
var signs: BeltSigns

## How far the belts have run, in world pixels (slides the band, spins the drums).
var _run: float = 0.0
## The kinds that reached the press since the last tip, and seconds until the next.
var _kinds: Array[StringName] = []
var _tip_left: float = TIP_SECONDS
## The things on the belts are drawn in batches, one per shape (their nodes stay hidden: one draw
## call per thing made full belts slow).
var _batches: Dictionary[int, ThingBatch] = {}
## The heaps are drawn in batches of their own, behind the belts, and only when one changed
## (`_heaps_drawn`: how many things each shows and where, by its key). The shape at each place of a
## heap stays the same as long as the heap reaches that far, so it does not flicker while the belt
## takes things from it.
var _heap_batches: Dictionary[int, ThingBatch] = {}
var _heaps_drawn: Dictionary[int, Vector3] = {}
var _heap_shapes: Dictionary[int, Array] = {}


func _init(new_belts: Belts) -> void:
	belts = new_belts
	signs = BeltSigns.new(self)
	add_child(signs)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_run += belts.speed() * belts.pit.growth.pace() * delta
	for node: Variant in belts.take_arrived():
		_kinds.append((node as Node).get_meta(Debris.KIND, &""))
		(node as Node).queue_free()
	_tip_left -= delta
	if _tip_left <= 0.0:
		_tip_left = TIP_SECONDS
		if not _kinds.is_empty():
			var kinds: Array[StringName] = _kinds
			_kinds = []
			delivered.emit(kinds)
	_place_things()
	queue_redraw()


## The world y of a belt's floor: the ground or the planks of its level.
func floor_y(belt: Belt) -> float:
	return belts.pit.level_y(belt.level) + Shaft.PLANK_BELOW


## The world y of the top of a belt's band.
func band_y(belt: Belt) -> float:
	var raise: float = RAISE[belt.spot] if belt.home else RAISE[0]
	var tall: float = (PixelArt.BELT_TILE.y + PixelArt.BELT_FRAME_TILE.y) * PixelArt.ART
	return floor_y(belt) - raise - tall


## Where the thing at `index` of the heap at the start of `belt` lies.
func heap_spot(belt: Belt, index: int) -> Vector2:
	return heap_foot(belt) + heap_places()[index] * HEAP_STEP


## The middle of the heap at the start of `belt`, on the floor.
func heap_foot(belt: Belt) -> Vector2:
	return Vector2(belt.right - HEAP_BACK, floor_y(belt) - ON_FLOOR)


## How many things of a heap are drawn when `waiting` wait.
static func heap_shown(waiting: int) -> int:
	if waiting <= HEAP_ALL:
		return waiting
	return mini(roundi(HEAP_ALL * pow(float(waiting) / HEAP_ALL, HEAP_GROWS)), HEAP_MOST)


## Where the things of a heap lie, in steps from its middle (up is positive): every row half a step
## along from the one below, and the places in the order in which a heap grows evenly.
static func heap_places() -> PackedVector2Array:
	if not _heap_places.is_empty():
		return _heap_places
	var places: Array[Vector3] = []
	for row: int in 40:
		for column: int in range(-60, 20):
			var across: float = column + 0.5 * (row % 2)
			var cost: float = row * HEAP_RISE + (across * HEAP_STEEP if across > 0.0 else -across)
			places.append(Vector3(across, row, cost))
	places.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	for i: int in HEAP_MOST:
		_heap_places.append(Vector2(places[i].x, places[i].y))
	return _heap_places


## How many things are drawn right now: on the belts and in the heaps, in view.
func shown() -> int:
	var count: int = 0
	for batch: ThingBatch in _batches.values() + _heap_batches.values():
		count += batch.count()
	return count


## Draws the things on the belts and in the junk pipe where they are, in batches of their shape
## (filled again each frame: they all move), and the heaps at the belts' starts.
func _place_things() -> void:
	for batch: ThingBatch in _batches.values():
		batch.clear()
	var seen: Rect2 = view.grow(80.0)
	for belt: Belt in belts.all:
		for i: int in belt.lanes.size():
			_place_lane(belt, i, seen)
		_set_aside(belts.pile_of(belt))
	_place_heaps(seen)
	for level: int in belts.streams:
		_place_stream(belts.streams[level], belts.pipe_path(level), seen)


## Draws what shoots up the junk pipe along `path`, where it is in view; from far away only every so
## many, as on a belt.
func _place_stream(stream: BeltLane, path: PackedVector2Array, seen: Rect2) -> void:
	for i: int in range(stream.count() - 1, -1, -1):
		if not _put_aside(stream.thing(i)):
			break
	var length: float = BeltLane.length_of(path)
	var apart: float = belts.pit.rules.pipe_speed / maxf(belts.pipe_rate(), 1.0)
	var every: int = every_apart(apart)
	var along: float = 0.0
	for i: int in range(1, path.size()):
		var from: Vector2 = path[i - 1]
		var piece: float = from.distance_to(path[i])
		var way: Vector2 = from.direction_to(path[i])
		# The part of this piece in view (every piece is upright or flat).
		var part: Rect2 = Rect2(from, Vector2.ZERO).expand(path[i]).grow(1.0).intersection(seen)
		if part.has_area():
			var one: float = (part.position - from).dot(way)
			var two: float = (part.end - from).dot(way)
			var near: float = along + clampf(minf(one, two), 0.0, piece)
			var far: float = along + clampf(maxf(one, two), 0.0, piece)
			var first: int = stream.first_from(length - far)
			first += posmod(-(stream.taken + first), every)
			for k: int in range(first, stream.first_from(length - near), every):
				_draw_at(stream.thing(k), from + way * (length - stream.at(k) - along))
		along += piece


## Draws what lies on one lane of a belt, where it is in view.
func _place_lane(belt: Belt, number: int, seen: Rect2) -> void:
	var lane: BeltLane = belt.lanes[number]
	for i: int in range(lane.count() - 1, -1, -1):
		# What was put on since the last frame.
		if not _put_aside(lane.thing(i)):
			break
	var y: float = band_y(belt) - ON_BAND - LANE_RISE * PixelArt.ART * number
	if y < seen.position.y or y > seen.end.y:
		return
	var every: int = drawn_every()
	var first: int = lane.first_from(seen.position.x - belt.left)
	# By their number on the lane, so that always the same ones are drawn.
	first += posmod(-(lane.taken + first), every)
	for i: int in range(first, lane.first_from(seen.end.x - belt.left), every):
		_draw_at(lane.thing(i), Vector2(belt.left + lane.at(i), y))


## Every how many things of a belt's lane one is drawn at the zoom of now (`APART`).
func drawn_every() -> int:
	return every_apart(belts.pit.rules.belt_gap)


## Every how many things one is drawn at the zoom of now, when they are `apart` world pixels apart.
func every_apart(apart: float) -> int:
	return maxi(1, ceili(APART / maxf(apart * art_on_screen / PixelArt.ART, 0.001)))


## Draws the heap at each belt's start, again only when one of them changed.
func _place_heaps(seen: Rect2) -> void:
	var now: Dictionary[int, Vector3] = {}
	for belt: Belt in belts.all:
		# The home belts share one heap.
		var key: int = -1 if belt.home else belt.level
		var pile: Array = belts.pile_of(belt)
		var count: int = heap_shown(pile.size())
		if now.has(key):
			continue
		var shapes: Array = _heap_shapes.get_or_add(key, [])
		for i: int in range(shapes.size(), count):
			shapes.append((pile[i] as MeshInstance2D).mesh)
		shapes.resize(count)
		if count == 0:
			continue
		var foot: Vector2 = heap_foot(belt)
		var reach: Vector2 = Vector2(HEAP_MOST, HEAP_MOST) * 2.0
		if seen.intersects(Rect2(foot - reach, reach * 2.0)):
			now[key] = Vector3(foot.x, foot.y, count)
	if now == _heaps_drawn:
		return
	_heaps_drawn = now
	for batch: ThingBatch in _heap_batches.values():
		batch.clear()
	for key: int in now:
		var foot: Vector2 = Vector2(now[key].x, now[key].y)
		for i: int in int(now[key].z):
			var at: Vector2 = _snap(foot + heap_places()[i] * HEAP_STEP)
			var batch: ThingBatch = _batch_of(_heap_shapes[key][i], _heap_batches)
			batch.show_behind_parent = true
			batch.add(i, Transform2D(0.0, Vector2.ONE * Debris.LYING_SCALE, 0.0, at))


## The batch of this shape in `batches`, made when it is the first of its shape.
func _batch_of(shape: ArrayMesh, batches: Dictionary[int, ThingBatch]) -> ThingBatch:
	var key: int = shape.get_instance_id()
	if not batches.has(key):
		var batch: ThingBatch = ThingBatch.new(shape)
		add_child(batch)
		batches[key] = batch
	return batches[key]


## The things in a pile wait outside the scene (the heap is drawn in their shapes): a pile can grow
## to tens of thousands when the belt is the limit, and every node in the scene costs on every
## frame, even hidden (spec 07 §4: walking a late save's piles and keeping them in the
## scene cost 70 ms a frame). New things join a pile at its end, so only those not yet set aside
## are looked at.
func _set_aside(pile: Array) -> void:
	for i: int in range(pile.size() - 1, -1, -1):
		if not _put_aside(pile[i]):
			return


## Takes a thing out of the scene; false when it already waits outside it.
func _put_aside(node: Node) -> bool:
	if node.has_meta(ASIDE):
		return false
	node.set_meta(ASIDE, true)
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	return true


## What rides and waits outside the scene is freed with the belts.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	var piles: Array = [belts.home_pile, belts.piped]
	for belt: Belt in belts.all:
		piles.append(belt.pile)
		piles.append(belt.things())
	for pile: Array in piles:
		for node: Variant in pile:
			if is_instance_valid(node) and (node as Node).get_parent() == null:
				(node as Node).free()


func _draw_at(node: MeshInstance2D, at: Vector2) -> void:
	var pose: Transform2D = Transform2D(0.0, Vector2.ONE * Debris.LYING_SCALE, 0.0, at)
	_batch_of(node.mesh, _batches).add(node.get_instance_id(), pose)


func _draw() -> void:
	# In art pixels, so that the tiles' pixels line up with everything else.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelArt.ART)
	for belt: Belt in belts.all:
		_draw_belt(belt)
	_draw_pipe()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A belt: legs down to the floor, the frame, the band sliding along it and a drum at each end;
## only the part in view.
func _draw_belt(belt: Belt) -> void:
	var top: float = band_y(belt)
	var floor_at: float = floor_y(belt)
	if top > view.end.y + 40.0 or floor_at < view.position.y - 40.0 or belt.length() <= 0.0:
		return
	var from: float = maxf(belt.left, view.position.x - LEG_EVERY)
	var to: float = minf(belt.right, view.end.x + LEG_EVERY)
	if to <= from:
		return
	var band_tall: float = PixelArt.BELT_TILE.y * PixelArt.ART
	var frame_tall: float = PixelArt.BELT_FRAME_TILE.y * PixelArt.ART
	var below: float = top + band_tall + frame_tall
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	var post_wide: float = PixelArt.POST_TILE.x * PixelArt.ART
	var legs: Array[float] = [belt.left + 8.0, belt.right - 8.0 - post_wide]
	var first: int = ceili((from - belt.left) / LEG_EVERY)
	for i: int in range(maxi(first, 1), floori((to - belt.left) / LEG_EVERY) + 1):
		legs.append(belt.left + i * LEG_EVERY)
	for x: float in legs:
		if x >= from - post_wide and x <= to:
			_tile(post, Rect2(x, below, post_wide, floor_at - below))
	_tile(
		PixelArt.texture(PixelArt.BELT_FRAME), Rect2(from, top + band_tall, to - from, frame_tall)
	)
	# The band slides to the left as the belt runs: the picture starts further on.
	var corner: Vector2 = _snap(Vector2(from, top))
	var end: Vector2 = _snap(Vector2(to, top + band_tall))
	var slide: float = 0.0 if not belt.is_running() else floorf(_run / PixelArt.ART)
	var source: Rect2 = Rect2(
		corner.x / PixelArt.ART + slide, 0.0, (end.x - corner.x) / PixelArt.ART, 4.0
	)
	var band: Texture2D = PixelArt.texture(PixelArt.BELT)
	# Every further lane: the band again, a little behind the one before; the furthest first.
	for lane: int in range(belts.lanes() - 1, -1, -1):
		var back: Vector2 = Vector2(0.0, -LANE_RISE * PixelArt.ART * lane)
		# The cleats of the lanes are not in line: they would look like a fence.
		var shifted: Rect2 = Rect2(source.position + Vector2(lane * LANE_SHIFT, 0.0), source.size)
		draw_texture_rect_region(band, _in_art(Rect2(corner + back, end - corner)), shifted)
	var drum: Texture2D = PixelArt.texture(PixelArt.BELT_DRUM)
	var cell: Vector2 = Vector2(PixelArt.BELT_DRUM_CELL)
	var spin: int = 0 if not belt.is_running() else int(_run / PixelArt.ART / 2.0) % 2
	for x: float in [belt.left, belt.right]:
		if x < from - 40.0 or x > to + 40.0:
			continue
		var at: Vector2 = _snap(Vector2(x - cell.x * PixelArt.ART / 2.0, top))
		var picture: Rect2 = Rect2(spin * cell.x, 0.0, cell.x, cell.y)
		draw_texture_rect_region(drum, Rect2(at / PixelArt.ART, cell), picture)
	if belt.home and not belts.has_motor and belt.right >= from - 40.0 and belt.right <= to + 40.0:
		_draw_crank(belt, top)


## The crank on the start drum of the hand-cranked belt, turning while it runs.
func _draw_crank(belt: Belt, top: float) -> void:
	var cell: Vector2 = Vector2(PixelArt.BELT_CRANK_CELL)
	var drum: float = PixelArt.BELT_DRUM_CELL.y * PixelArt.ART
	var hub: Vector2 = Vector2(belt.right, top + drum / 2.0)
	var at: Vector2 = _snap(hub - cell * PixelArt.ART / 2.0)
	var turn: int = 0 if not belt.is_running() else int(_run / PixelArt.ART / 3.0) % 4
	var picture: Rect2 = Rect2(turn * cell.x, 0.0, cell.x, cell.y)
	draw_texture_rect_region(
		PixelArt.texture(PixelArt.BELT_CRANK), Rect2(at / PixelArt.ART, cell), picture
	)


## The junk pipe: the whole tube from the deepest lift stop, and a short intake from every lift stop
## above it into the tube.
func _draw_pipe() -> void:
	var deepest: int = belts.pipe_level()
	for level: int in range(1, deepest):
		_draw_tube(belts.pipe_path(level).slice(0, 2))
	_draw_tube(belts.pipe_path(deepest))


## A tube along `path`: a standing piece for each upright stretch, a lying one for each flat
## stretch, each as wide as the tube, centred on the path; only what is in view.
func _draw_tube(path: PackedVector2Array) -> void:
	var wide: float = PixelArt.PIPE_TILE.x * PixelArt.ART
	for i: int in range(1, path.size()):
		var from: Vector2 = path[i - 1]
		var to: Vector2 = path[i]
		var area: Rect2 = Rect2(from, Vector2.ZERO).expand(to).grow(wide / 2.0)
		if not view.grow(40.0).intersects(area):
			continue
		var upright: bool = absf(to.x - from.x) < absf(to.y - from.y)
		_tile(PixelArt.texture(PixelArt.PIPE if upright else PixelArt.PIPE_SIDE), area)


## A repeating tile over a world rectangle, on whole art pixels.
func _tile(texture: Texture2D, area: Rect2) -> void:
	var corner: Vector2 = _snap(area.position)
	var end: Vector2 = _snap(area.end)
	if end.x <= corner.x or end.y <= corner.y:
		return
	draw_texture_rect(texture, _in_art(Rect2(corner, end - corner)), true)


## A world rectangle in art pixels (what is drawn is scaled up by `PixelArt.ART`).
static func _in_art(area: Rect2) -> Rect2:
	return Rect2(area.position / PixelArt.ART, area.size / PixelArt.ART)


static func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * PixelArt.ART)
