class_name Finds
extends Node2D
## The finds out in the world. Now and then one ordinary thing on the mountain's slope turns into
## a find: it twinkles, bigger the further out the view is, so it is easy to spot. Click it and it flies
## home to its pedestal. Unclicked, it is dug out sooner or later and a hauler carries it home like
## any other thing (`arrived`). Either way it becomes a statue (`Shrine`, `Statues`).

## A find sparkles in the mountain now, here.
signal appeared(at: Vector2)
## The player clicked a find at `at`; it flies home now.
signal sent_home(kind: StringName, at: Vector2)
## The clicked find still lay in the mountain: the click took it out.
signal dug_out
## A clicked find reached its pedestal.
signal landed(kind: StringName)

## The colour of the burst where a find lands.
const GOLD: Color = Color("#fee761")
## A flying find turns a quarter turn this often a second, and is drawn twice as big from halfway.
const FLY_TURNS: float = 4.5
## A click this close to a find (in the world at zoom 1, at least `CLICK_SCREEN` on the screen)
## sends it home.
const CLICK_REACH: float = 70.0
const CLICK_SCREEN: float = 40.0
## How long the flight home takes, and how high it arcs.
const FLY_SECONDS: float = 2.6
const FLY_HEIGHT: float = 1400.0
const TWINKLE_SECONDS: float = 0.45
## A find glints (spec 08b §6): small stars flash up one after the other at these spots around its middle
## (art pixels), each running through these pictures of the sparkle sheet, so many a second. Then a short
## pause, and again from the first.
const GLINTS: Array[Vector2] = [Vector2(6, -6), Vector2(-7, -2), Vector2(4, 6), Vector2(-3, -8)]
const GLINT_PICTURES: PackedInt32Array = [0, 1, 2, 2, 3, 0]
const GLINT_FPS: float = 10.0
const GLINT_APART: float = 0.4
const GLINT_ROUND: float = 2.2
## Not in the mountain: no cell.
const NOWHERE: Vector2i = Vector2i(-1, -1)


## A find out in the world, in the mountain or loose.
class Out:
	var id: int
	var kind: StringName
	## Where it lies in the mountain, while it is there.
	var cell: Vector2i = NOWHERE
	## Its loose drawing, once it came out of the mountain (lying, flying or carried).
	var node: MeshInstance2D


class Flight:
	var kind: StringName
	var node: MeshInstance2D
	var from: Vector2
	var to: Vector2
	var age: float = 0.0


var rules: FindRules
var mountain: Mountain
var debris: Debris
var gear: Upgrades
## How many of `rules.order` have turned up so far.
var spawned: int = 0
## Seconds until the next find turns up (counted only while none waits in the mountain).
var left: float = 0.0
## How close the view is: zoomed out, the sparkle grows so that it is still seen.
var zoom: float = 1.0
## Where the statue of a kind stands, in the world: (kind) -> Vector2. Set by Main.
var home_of: Callable = func(_kind: StringName) -> Vector2: return Vector2.ZERO

var _out: Array[Out] = []
var _flights: Array[Flight] = []
var _twinkle: float = 0.0
var _time: float = 0.0


func _init(
	new_rules: FindRules, new_mountain: Mountain, new_debris: Debris, new_gear: Upgrades
) -> void:
	rules = new_rules
	mountain = new_mountain
	debris = new_debris
	gear = new_gear
	left = rules.first_seconds
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_time += delta
	if spawned < rules.order.size() and waiting() == null:
		left -= delta / gear.factor(&"find_time")
		if left <= 0.0:
			turn_up()
	_twinkle -= delta
	var twinkle: bool = _twinkle <= 0.0
	if twinkle:
		_twinkle = TWINKLE_SECONDS
	var grow: float = _grow()
	for out: Out in _out.duplicate():
		var at: Vector2 = position_of(out)
		if is_nan(at.x):
			_forget(out)
			continue
		if twinkle and is_seen(out):
			_add_twinkle(at + Vector2(randf_range(-30, 30), randf_range(-30, 30)) * grow, grow)
	for flight: Flight in _flights.duplicate():
		_fly(flight, delta, twinkle)
	queue_redraw()


## The next find of `rules.order` turns up on top of a column near the foot of the mountain.
## Returns false when there is none left or no column to put it on.
func turn_up() -> bool:
	left = rules.every_seconds
	if spawned >= rules.order.size():
		return false
	var grid: MountainGrid = mountain.grid
	var columns: Array[int] = []
	for step: int in range(rules.columns_from, rules.columns_to + 1):
		var column: int = grid.face(0) + step
		if column >= grid.rules.columns or grid.height(column) == 0:
			continue
		# A find is never a heavy thing (the grandfather clock stays a clock).
		if not grid.is_heavy(grid.id_at(Vector2i(column, grid.height(column) - 1))):
			columns.append(column)
	if columns.is_empty():
		return false
	var column: int = columns.pick_random()
	return place(Vector2i(column, grid.height(column) - 1))


## Makes the thing in this cell the next find. False when there is none to make.
func place(at: Vector2i) -> bool:
	var grid: MountainGrid = mountain.grid
	if spawned >= rules.order.size() or not grid.is_solid(at):
		return false
	if grid.finds.has(grid.id_at(at)) or grid.is_heavy(grid.id_at(at)):
		return false
	var out: Out = _add_out(grid.id_at(at), rules.order[spawned])
	out.cell = at
	mountain.make_find(at, out.kind)
	spawned += 1
	left = rules.every_seconds
	appeared.emit(grid.centre(at))
	return true


## The find that waits in the mountain, or null.
func waiting() -> Out:
	for out: Out in _out:
		if out.node == null:
			return out
	return null


## Every find out in the world, in the mountain or loose.
func out_there() -> Array[Out]:
	return _out.duplicate()


func flights() -> int:
	return _flights.size()


## How many seconds apart finds turn up now.
func seconds_between() -> float:
	return rules.every_seconds * gear.factor(&"find_time")


## Where the find is now in the world; NAN when it is gone.
func position_of(out: Out) -> Vector2:
	if out.node != null:
		if not is_instance_valid(out.node):
			return Vector2(NAN, NAN)
		# Loose things wait outside the scene (`Debris`).
		return out.node.global_position if out.node.is_inside_tree() else out.node.position
	var grid: MountainGrid = mountain.grid
	if grid.id_at(out.cell) != out.id:
		out.cell = grid.locate(out.id, out.cell.x if out.cell != NOWHERE else 0)
	if out.cell == NOWHERE:
		return Vector2(NAN, NAN)
	if mountain.is_drawn(out.id):
		return mountain.drawn_pose(out.id).origin
	return grid.centre(out.cell)


## True while the find can be seen where `position_of` says: in the mountain, held where it shows, or
## loose and drawn (not buried in a heap). Deep in a load, on a belt or in the lift its drawing keeps an old place that means nothing,
## up in the sky near the world's zero point.
func is_seen(out: Out) -> bool:
	if out.node == null:
		return not is_nan(position_of(out).x)
	return is_instance_valid(out.node) and (out.node.is_inside_tree() or debris.is_shown(out.node))


## A drawing of a thing came loose (or was laid down again from a save): if it is a find, it is
## followed from now on.
func track(node: MeshInstance2D) -> void:
	var id: int = node.get_meta(Mountain.THING, -1)
	for out: Out in _out:
		if out.id == id:
			out.node = node
			out.cell = NOWHERE


## A hauler tipped its load at the base: the finds in it (by kind) are home. Returns those kinds.
func arrived(kinds: Array[StringName]) -> Array[StringName]:
	var home: Array[StringName] = []
	for out: Out in _out.duplicate():
		if out.kind in kinds and out.node != null and out.node.is_queued_for_deletion():
			home.append(out.kind)
			_forget(out)
	return home


## A click at this world point: the find there flies home. False when there is none in reach (or
## it is on a hauler's head, on its way home anyway).
func click(point: Vector2) -> bool:
	var reach: float = maxf(CLICK_REACH, CLICK_SCREEN / zoom)
	for out: Out in _out:
		var at: Vector2 = position_of(out)
		if is_seen(out) and at.distance_to(point) <= reach:
			return send_home(out)
	return false


## The find comes out of the mountain (even buried) or off the ground and flies to its pedestal.
func send_home(out: Out) -> bool:
	var from: Vector2 = position_of(out)
	var flyer: MeshInstance2D
	if out.node == null:
		flyer = mountain.copy_of(out.cell)
		if not mountain.remove(out.cell, true):
			flyer.free()
			return false
		dug_out.emit()
	elif debris.pick(out.node):
		flyer = out.node
	else:
		return false
	out.node = null
	_forget(out)
	var flight: Flight = Flight.new()
	flight.kind = out.kind
	flight.node = flyer
	flight.from = from
	flight.to = home_of.call(out.kind)
	# Bright, not in the night look of the mountain.
	flyer.material = null
	flyer.visible = true
	flyer.position = from
	add_child(flyer)
	_flights.append(flight)
	sent_home.emit(out.kind, from)
	return true


## Finds that are neither in the mountain nor loose any more are forgotten (after loading a save).
func forget_lost() -> void:
	for out: Out in _out.duplicate():
		if is_nan(position_of(out).x):
			_forget(out)


func to_save() -> Dictionary:
	return {"spawned": spawned, "left": left}


## Takes over what was saved; the finds out in the world come from the mountain's `finds`, so
## the grid must be loaded first. Their loose drawings follow with `track`.
func load_save(data: Dictionary) -> void:
	spawned = clampi(data.get("spawned", 0), 0, rules.order.size())
	left = data.get("left", rules.first_seconds)
	var grid: MountainGrid = mountain.grid
	for id: int in grid.finds:
		var out: Out = _add_out(id, grid.finds[id])
		out.cell = grid.locate(id, grid.origin(id).x)


func _add_out(id: int, kind: StringName) -> Out:
	var out: Out = Out.new()
	out.id = id
	out.kind = kind
	_out.append(out)
	return out


func _forget(out: Out) -> void:
	_out.erase(out)
	mountain.grid.finds.erase(out.id)


func _fly(flight: Flight, delta: float, twinkle: bool) -> void:
	flight.age += delta
	var share: float = minf(1.0, flight.age / FLY_SECONDS)
	var at: Vector2 = flight.from.lerp(flight.to, smoothstep(0.0, 1.0, share))
	at.y -= sin(share * PI) * FLY_HEIGHT
	flight.node.position = at
	flight.node.rotation = floorf(flight.age * FLY_TURNS) * PI / 2.0
	flight.node.scale = Vector2.ONE * (2.0 if share >= 0.5 else 1.0)
	if twinkle:
		_add_twinkle(at, _grow())
	if share < 1.0:
		return
	_flights.erase(flight)
	flight.node.queue_free()
	landed.emit(flight.kind)


## Far out, the sparkle is drawn bigger (by whole times), so that it stays easy to see.
func _grow() -> float:
	return roundf(clampf(0.6 / zoom, 1.0, 10.0))


func _add_twinkle(at: Vector2, grow: float) -> void:
	var twinkle: Sparkle = Sparkle.twinkle(at)
	twinkle.scale = Vector2.ONE * grow
	add_child(twinkle)


## A few clear glints on every find out there.
func _draw() -> void:
	var pixel: float = PixelArt.ART * roundf(_grow())
	for out: Out in _out:
		var at: Vector2 = position_of(out)
		if not is_seen(out):
			continue
		for i: int in GLINTS.size():
			var picture: int = glint_picture(i)
			if picture >= 0:
				var spot: Vector2 = (at + GLINTS[i] * pixel).snapped(Vector2.ONE * PixelArt.ART)
				Sparkle.draw_frame(self, spot, picture, pixel)


## The picture of the sparkle sheet glint `i` of every find shows now; -1: it is dark.
func glint_picture(i: int) -> int:
	var since: float = fposmod(_time - i * GLINT_APART, GLINT_ROUND)
	var frame: int = floori(since * GLINT_FPS)
	return GLINT_PICTURES[frame] if frame < GLINT_PICTURES.size() else -1
