class_name BuildSite
extends Node2D
## One building of the base, put up piece by piece: while it is being built it stands in
## scaffolding and shows as many of its pieces as the work has come along. Its position is the
## middle of its foot. Every kind is a list of flat pieces drawn in code, bottom up.

## A new piece went up, at this point (seen from the site).
signal piece_added(at: Vector2)
## The last piece went up.
signal done

const INK: Color = Color("#0b0a1d")
const WARM: Color = Color("#ffbe5c")
const WOOD: Color = Color("#7a5236")
const WOOD_DARK: Color = Color("#5c3c27")
const WOOD_LIGHT: Color = Color("#a3734d")
const CANVAS: Color = Color("#6a4fb0")
const STRIPE: Color = Color("#8f73d6")
const ROOF: Color = Color("#8a3f5c")
const METAL: Color = Color("#4b4470")
const METAL_LIGHT: Color = Color("#7b72a8")
const FLAG: Color = Color("#ff6b8a")
const SCAFFOLD: Color = Color("#c9a273")

## The pieces of each kind, made once: [points, colour] each.
static var _pieces: Dictionary[StringName, Array] = {}

## What it looks like: tent, hut, workshop or table.
var kind: StringName
## How far it has come, 0..1; 1: it stands.
var share: float = 0.0:
	set(value):
		var before: int = shown()
		var was_done: bool = is_done()
		share = clampf(value, 0.0, 1.0)
		if shown() != before or is_done() != was_done:
			queue_redraw()
		if not _ready_done:
			return
		if shown() > before:
			piece_added.emit(_middle_of(pieces(kind)[shown() - 1][0]))
		if is_done() and not was_done:
			done.emit()

var _ready_done: bool = false


func _init(new_kind: StringName, new_share: float) -> void:
	kind = new_kind
	share = new_share


func _ready() -> void:
	_ready_done = true


func is_done() -> bool:
	return share >= 1.0


## How many of its pieces stand.
func shown() -> int:
	var count: int = pieces(kind).size()
	if share >= 1.0:
		return count
	return mini(floori(share * (count + 1)), count)


## The box around the whole building, seen from its foot.
func box() -> Rect2:
	return box_of(kind)


func _draw() -> void:
	var all: Array = pieces(kind)
	for i: int in shown():
		draw_colored_polygon(all[i][0], all[i][1])
	if not is_done():
		_draw_scaffold()


## Poles at both sides and planks across, up to the top of the building.
func _draw_scaffold() -> void:
	var around: Rect2 = box().grow_individual(14.0, 0.0, 14.0, 0.0)
	for x: float in [around.position.x, around.end.x]:
		draw_line(Vector2(x, 0), Vector2(x, around.position.y), INK, 9.0)
		draw_line(Vector2(x, 0), Vector2(x, around.position.y), SCAFFOLD, 5.0)
	var y: float = -40.0
	while y > around.position.y:
		draw_line(Vector2(around.position.x, y), Vector2(around.end.x, y), INK, 8.0)
		draw_line(Vector2(around.position.x, y), Vector2(around.end.x, y), SCAFFOLD, 4.0)
		y -= 60.0


## The pieces of a kind, bottom up: [PackedVector2Array, Color] each.
static func pieces(of_kind: StringName) -> Array:
	if not _pieces.has(of_kind):
		var made: Array = []
		match of_kind:
			&"tent":
				_tent(made)
			&"hut":
				_hut(made)
			&"workshop":
				_workshop(made)
			&"table":
				_table(made)
		_pieces[of_kind] = made
	return _pieces[of_kind]


static func box_of(of_kind: StringName) -> Rect2:
	var around: Rect2 = Rect2()
	var first: bool = true
	for piece: Array in pieces(of_kind):
		for point: Vector2 in piece[0]:
			if first:
				around = Rect2(point, Vector2.ZERO)
				first = false
			else:
				around = around.expand(point)
	return around


static func _rect(made: Array, area: Rect2, colour: Color) -> void:
	var corners: PackedVector2Array = [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y),
	]
	made.append([corners, colour])


static func _poly(made: Array, points: PackedVector2Array, colour: Color) -> void:
	made.append([points, colour])


## A plank from `a` to `b`, `width` thick.
static func _bar(made: Array, a: Vector2, b: Vector2, width: float, colour: Color) -> void:
	var side: Vector2 = (b - a).orthogonal().normalized() * width / 2.0
	_poly(made, PackedVector2Array([a + side, b + side, b - side, a - side]), colour)


## The striped tent of the camp.
static func _tent(made: Array) -> void:
	var left: Vector2 = Vector2(-130, 0)
	var right: Vector2 = Vector2(130, 0)
	var top: Vector2 = Vector2(0, -190)
	_poly(made, [left + Vector2(-6, 2), top + Vector2(0, -8), right + Vector2(6, 2)], INK)
	_poly(made, [left, top, right], CANVAS)
	for share: float in [-0.66, -0.2, 0.26, 0.72]:
		var foot: Vector2 = Vector2(share * 130.0, 0)
		_poly(made, [top, foot, foot + Vector2(28, 0)], STRIPE)
	# The open flap, lit from inside.
	_poly(made, [Vector2(-48, 0), Vector2(0, -118), Vector2(48, 0)], INK)
	_poly(made, [Vector2(-40, 0), Vector2(0, -104), Vector2(40, 0)], WARM)
	_poly(made, [Vector2(40, 0), Vector2(0, -110), Vector2(70, -8)], STRIPE)
	# A little flag on the pole.
	_bar(made, top, top + Vector2(0, -40), 5.0, INK)
	_poly(made, [top + Vector2(2, -40), top + Vector2(38, -32), top + Vector2(2, -24)], FLAG)


## A wooden bunk hut: two lit windows above each other, one per bunk.
static func _hut(made: Array) -> void:
	_rect(made, Rect2(-84, -146, 168, 146), INK)
	for i: int in 4:
		var colour: Color = WOOD if i % 2 == 0 else WOOD_DARK
		_rect(made, Rect2(-78 + i * 39, -140, 39, 140), colour)
	_rect(made, Rect2(-24, -124, 48, 34), INK)
	_rect(made, Rect2(-19, -119, 38, 24), WARM)
	_rect(made, Rect2(-24, -80, 48, 34), INK)
	_rect(made, Rect2(-19, -75, 38, 24), WARM)
	_rect(made, Rect2(34, -64, 34, 64), INK)
	_rect(made, Rect2(39, -58, 24, 58), WOOD_LIGHT)
	_rect(made, Rect2(40, -208, 18, 50), INK)
	_rect(made, Rect2(44, -204, 10, 46), METAL_LIGHT)
	_poly(made, [Vector2(-104, -136), Vector2(0, -204), Vector2(104, -136)], INK)
	_poly(made, [Vector2(-94, -140), Vector2(0, -196), Vector2(94, -140)], ROOF)


## The wooden workshop of era 2: a big open door lit from inside, two windows, a saw-blade sign and
## a chimney.
static func _workshop(made: Array) -> void:
	_rect(made, Rect2(-176, -206, 352, 206), INK)
	for i: int in 8:
		var colour: Color = WOOD if i % 2 == 0 else WOOD_DARK
		_rect(made, Rect2(-170 + i * 42.5, -200, 42.5, 200), colour)
	_rect(made, Rect2(-62, -136, 124, 136), INK)
	_rect(made, Rect2(-54, -128, 108, 128), WARM)
	_bar(made, Vector2(-54, -128), Vector2(-4, 0), 6.0, WOOD_LIGHT)
	for x: float in [-146.0, 92.0]:
		_rect(made, Rect2(x, -164, 56, 46), INK)
		_rect(made, Rect2(x + 6, -158, 44, 34), WARM)
		_bar(made, Vector2(x + 28, -158), Vector2(x + 28, -124), 4.0, INK)
	_rect(made, Rect2(104, -314, 40, 96), INK)
	_rect(made, Rect2(110, -308, 28, 90), METAL)
	_poly(made, [Vector2(-204, -192), Vector2(0, -294), Vector2(204, -192)], INK)
	_poly(made, [Vector2(-192, -198), Vector2(0, -284), Vector2(192, -198)], ROOF)
	_bar(made, Vector2(-192, -198), Vector2(192, -198), 8.0, WOOD_LIGHT)
	# The saw blade over the door.
	var teeth: PackedVector2Array = []
	for i: int in 24:
		var radius: float = 30.0 if i % 2 == 0 else 22.0
		teeth.append(Vector2(0, -232) + Vector2.from_angle(i * TAU / 24.0) * radius)
	_poly(made, teeth, METAL_LIGHT)
	var hub: PackedVector2Array = []
	for i: int in 10:
		hub.append(Vector2(0, -232) + Vector2.from_angle(i * TAU / 10.0) * 8.0)
	_poly(made, hub, INK)


## A sorting table: the trash is sorted into three bins before it goes into the press.
static func _table(made: Array) -> void:
	for x: float in [-50.0, 38.0]:
		_rect(made, Rect2(x - 3, -52, 18, 52), INK)
		_rect(made, Rect2(x, -50, 12, 50), WOOD_DARK)
	_rect(made, Rect2(-66, -64, 132, 18), INK)
	_rect(made, Rect2(-62, -60, 124, 10), WOOD_LIGHT)
	var bins: Array[Color] = [Color("#e0475b"), Color("#4a7dff"), Color("#ffd23f")]
	for i: int in 3:
		_rect(made, Rect2(-58 + i * 40, -94, 36, 32), INK)
		_rect(made, Rect2(-54 + i * 40, -90, 28, 26), bins[i])


static func _middle_of(points: PackedVector2Array) -> Vector2:
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in points:
		middle += point
	return middle / maxf(1.0, points.size())
