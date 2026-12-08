class_name BaseClimbs
extends Node2D
## The ways up the stacked buildings of the base (spec 06 §10): a ladder beside each stack of dens
## (the bunks and the fridge tower have their ladders in their pictures) and the small lift up the
## left side of the fridge tower. The lift goes up and down all the time and stops a moment at
## every level; raccoons step on and off while it stops at theirs. Builders climb these
## to put up the upper levels and to visit them (`Builder`). Everything here is seen from the
## base's doorstep (`Camp`'s position); heights are world units over the ground.

## How fast the lift goes, and how long it stops at each level.
const LIFT_SPEED: float = 150.0
const LIFT_WAIT: float = 1.0
## How fast raccoons climb a ladder at the base.
const CLIMB_SPEED: float = 170.0
## Raccoons step onto the lift this far right of its middle: on the pallet, next to the tower.
const LIFT_BOARD: float = 36.0
## A ladder reaches this far over the deck it leads to.
const LADDER_ABOVE: float = 24.0
const ROPE: Color = Color("#181425")


## A way up one stack.
class Climb:
	## Where one climbs (the ladder, or the middle of the lift), and the stack's left and right end.
	var x: float
	## Where a raccoon stands to climb or to ride.
	var board: float
	var left: float
	var right: float
	var lift: bool = false
	## The height of every level above the first, bottom first, and whether each one stands.
	var floors: PackedFloat32Array = []
	var standing: Array[bool] = []

	## The height of its highest level.
	func top() -> float:
		return floors[-1] if not floors.is_empty() else 0.0

	## The heights of its levels that stand.
	func standing_floors() -> PackedFloat32Array:
		var heights: PackedFloat32Array = []
		for i: int in floors.size():
			if standing[i]:
				heights.append(floors[i])
		return heights


var all: Array[Climb] = []
## How high the lift's pallet is now.
var lift_height: float = 0.0
## The level it goes to or stops at (0: the ground), and which way it goes (1: up).
var _lift_stop: int = 0
var _lift_way: int = 1
var _lift_wait: float = 0.0


func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The lift, if the fridge tower has one (from its second level on).
func lift() -> Climb:
	for climb: Climb in all:
		if climb.lift:
			return climb
	return null


## The way up the stack nearest to `x`, if one is within a stack's width of it.
func nearest(x: float) -> Climb:
	var best: Climb = null
	var best_way: float = INF
	for climb: Climb in all:
		var way: float = maxf(maxf(climb.left - x, x - climb.right), 0.0)
		if way < best_way and way <= climb.right - climb.left:
			best = climb
			best_way = way
	return best


## True while the lift stops at the level `height` high: raccoons step on or off.
func lift_stops_at(height: float) -> bool:
	return _lift_wait > 0.0 and absf(lift_height - height) < 0.5


## The lift goes from level to level, stops at each, and turns round at the bottom and the top.
func _process(delta: float) -> void:
	var climb: Climb = lift()
	if climb == null:
		lift_height = 0.0
		_lift_stop = 0
		_lift_wait = 0.0
		return
	queue_redraw()
	if _lift_wait > 0.0:
		_lift_wait -= delta
		if _lift_wait > 0.0:
			return
		var last: int = climb.floors.size()
		if _lift_stop + _lift_way > last or _lift_stop + _lift_way < 0:
			_lift_way = -_lift_way
		_lift_stop = clampi(_lift_stop + _lift_way, 0, last)
	_lift_stop = mini(_lift_stop, climb.floors.size())
	var goal: float = 0.0 if _lift_stop == 0 else climb.floors[_lift_stop - 1]
	lift_height = move_toward(lift_height, goal, LIFT_SPEED * delta)
	if lift_height == goal:
		_lift_wait = LIFT_WAIT


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelArt.ART)
	var rung: Texture2D = PixelArt.texture(PixelArt.LADDER)
	var ladder_width: float = PixelArt.LADDER_TILE.x * PixelArt.ART
	for climb: Climb in all:
		if climb.lift:
			_draw_lift(climb)
			continue
		var top: float = -climb.top() - LADDER_ABOVE
		_tile(rung, Rect2(climb.x - ladder_width / 2.0, top, ladder_width, -top))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Two rails up to the beam with its pulley, the rope, and the pallet on it.
func _draw_lift(climb: Climb) -> void:
	var cell: Vector2 = Vector2(PixelArt.BASE_LIFT_CELL) * PixelArt.ART
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	var post_width: float = PixelArt.POST_TILE.x * PixelArt.ART
	var beam: Vector2 = Vector2(PixelArt.BASE_LIFT_TOP_CELL) * PixelArt.ART
	var beam_y: float = -climb.top() - cell.y - beam.y
	var bottom_of_beam: float = beam_y + beam.y
	for x: float in [climb.x - cell.x / 2.0 - post_width, climb.x + cell.x / 2.0]:
		_tile(post, Rect2(x, bottom_of_beam, post_width, -bottom_of_beam))
	draw_texture(
		PixelArt.texture(PixelArt.BASE_LIFT_TOP),
		_snap(Vector2(climb.x - beam.x / 2.0, beam_y)) / PixelArt.ART
	)
	var pallet: Vector2 = _snap(
		Vector2(climb.x - cell.x / 2.0, -lift_height - PixelArt.BASE_LIFT_FLOOR * PixelArt.ART)
	)
	var pulley: float = beam_y + 4.0 * PixelArt.ART
	var rope: Rect2 = Rect2(_snap(Vector2(climb.x, pulley)), Vector2(PixelArt.ART, 0.0))
	rope.end.y = pallet.y + PixelArt.ART
	if rope.size.y > 0.0:
		draw_rect(_in_art(rope), ROPE)
	draw_texture(PixelArt.texture(PixelArt.BASE_LIFT), pallet / PixelArt.ART)


## A repeating tile over a rectangle, on whole art pixels.
func _tile(texture: Texture2D, area: Rect2) -> void:
	var corner: Vector2 = _snap(area.position)
	var end: Vector2 = _snap(area.end)
	if end.x <= corner.x or end.y <= corner.y:
		return
	draw_texture_rect(texture, _in_art(Rect2(corner, end - corner)), true)


static func _in_art(area: Rect2) -> Rect2:
	return Rect2(area.position / PixelArt.ART, area.size / PixelArt.ART)


static func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * PixelArt.ART)
