class_name TreeLayout
extends RefCounted
## Where everything of the skill tree's map is (spec 08 §6), worked out from the data alone: each area
## gets a patch as big as its nodes need, the patches stand in three columns (left of the base, the
## base, right of it), and a column is as wide as its widest area. So a patch that grows pushes the
## others apart and never runs into one. Positions are in map units (screen pixels at zoom 1), with the
## first node, the camp, at (0, 0).

## One step between neighbouring nodes. At the furthest zoom (2/3) it is 160 x 136 screen pixels: room
## for a node, its name in two rows and its price.
const CELL: Vector2 = Vector2(240, 204)
## What a node takes above and below its middle: its ring, and its name and price at the furthest zoom.
const ABOVE: float = 56.0
const BELOW: float = 150.0
const BIG_ABOVE: float = 104.0
const BIG_BELOW: float = 164.0
## Room in a patch around its nodes, on top of it for the sign, and between two patches.
const PAD: float = 12.0
const SIGN_ROOM: float = 78.0
const GAP: float = 24.0

var rules: TreeRules

var _spots: Dictionary[StringName, Vector2] = {}
var _patches: Dictionary[StringName, Rect2] = {}
var _areas: Dictionary[StringName, TreeArea] = {}
var _bounds: Rect2 = Rect2()


func _init(new_rules: TreeRules) -> void:
	rules = new_rules
	for area: TreeArea in rules.areas:
		_areas[area.id] = area
	_place_all()


## Where the middle of this node is.
func spot(id: StringName) -> Vector2:
	return _spots.get(id, Vector2.ZERO)


## The patch of this area.
func patch(area: StringName) -> Rect2:
	return _patches.get(area, Rect2())


## Every patch together.
func bounds() -> Rect2:
	return _bounds


func area(id: StringName) -> TreeArea:
	return _areas.get(id)


## The area a node stands in; the start node stands in the middle one.
func area_of(node: SkillNode) -> TreeArea:
	if _areas.has(node.branch):
		return _areas[node.branch]
	for each: TreeArea in rules.areas:
		if each.side == 0:
			return each
	return null


## The area whose patch is under this map point, or null.
func area_at(point: Vector2) -> TreeArea:
	for each: TreeArea in rules.areas:
		if patch(each.id).has_point(point):
			return each
	return null


func _place_all() -> void:
	var nodes: Dictionary[StringName, Array] = {}
	for node: SkillNode in rules.nodes:
		var home: TreeArea = area_of(node)
		if home != null:
			(nodes.get_or_add(home.id, []) as Array).append(node)
	# What each area's nodes take, and each column of patches.
	var boxes: Dictionary[StringName, Rect2] = {}
	var columns: Dictionary[int, Array] = {-1: [], 0: [], 1: []}
	for each: TreeArea in rules.areas:
		boxes[each.id] = _box_of(each, nodes.get(each.id, []))
		columns[signi(each.side)].append(each)
	var high: float = 0.0
	for side: int in columns:
		high = maxf(high, _height_of(columns[side], boxes))
	# The middle first: the others stand beside it.
	var middle: Vector2 = _width_of(columns[0], boxes)
	_place_column(columns[0], boxes, middle, high)
	var left: Vector2 = _width_of(columns[-1], boxes)
	left -= Vector2.ONE * (left.y - (middle.x - GAP))
	_place_column(columns[-1], boxes, left, high)
	var right: Vector2 = _width_of(columns[1], boxes)
	right += Vector2.ONE * (middle.y + GAP - right.x)
	_place_column(columns[1], boxes, right, high)
	for each: TreeArea in rules.areas:
		# The node at its place in the area, the area's nodes in the middle of the room under the sign.
		var rect: Rect2 = patch(each.id)
		var box: Rect2 = boxes[each.id]
		var free: float = rect.size.y - SIGN_ROOM - PAD - box.size.y
		var from: Vector2 = Vector2(0.0, rect.position.y + SIGN_ROOM + free / 2.0 - box.position.y)
		if each.side < 0:
			from.x = rect.end.x - PAD - box.end.x
		elif each.side > 0:
			from.x = rect.position.x + PAD - box.position.x
		for node: SkillNode in nodes.get(each.id, []):
			# Whole art pixels, so that lines between nodes in one row are straight.
			_spots[node.id] = (from + _in_area(each, node)).snapped(Vector2.ONE * PixelArt.UI_SCALE)
	_start_at_zero()


## Moves the map so that the start node is at (0, 0).
func _start_at_zero() -> void:
	var start: Vector2 = Vector2.ZERO
	for node: SkillNode in rules.nodes:
		if node.branch == SkillNode.START:
			start = spot(node.id)
	for id: StringName in _spots:
		_spots[id] -= start
	for id: StringName in _patches:
		_patches[id].position -= start
		_bounds = _patches[id] if not _bounds.has_area() else _bounds.merge(_patches[id])


## A node's place among the nodes of its area: the steps of `SkillNode.cell` go outwards.
static func _in_area(home: TreeArea, node: SkillNode) -> Vector2:
	if home.side == 0:
		return Vector2(node.cell.x, -node.cell.y) * CELL
	return Vector2(node.cell.x * signi(home.side), node.cell.y) * CELL


## What the nodes of an area take together, from its own zero point.
static func _box_of(home: TreeArea, nodes: Array) -> Rect2:
	var box: Rect2 = Rect2()
	for node: SkillNode in nodes:
		var up: float = BIG_ABOVE if node.is_milestone() else ABOVE
		var down: float = BIG_BELOW if node.is_milestone() else BELOW
		var corner: Vector2 = _in_area(home, node) - Vector2(CELL.x / 2.0, up)
		var each: Rect2 = Rect2(corner, Vector2(CELL.x, up + down))
		box = each if not box.has_area() else box.merge(each)
	return box


## How high the patches of a column are together.
static func _height_of(column: Array, boxes: Dictionary[StringName, Rect2]) -> float:
	var high: float = GAP * maxi(column.size() - 1, 0)
	for each: TreeArea in column:
		high += SIGN_ROOM + boxes[each.id].size.y + PAD
	return high


## Where a column's patches begin and end from left to right, as (left, right).
static func _width_of(column: Array, boxes: Dictionary[StringName, Rect2]) -> Vector2:
	var span: Vector2 = Vector2.ZERO
	var wide: float = 0.0
	for each: TreeArea in column:
		var box: Rect2 = boxes[each.id]
		span = Vector2(minf(span.x, box.position.x - PAD), maxf(span.y, box.end.x + PAD))
		wide = maxf(wide, box.size.x + 2.0 * PAD)
	# Beside the base only the width counts; in the middle the place too.
	var beside: bool = not column.is_empty() and (column[0] as TreeArea).side != 0
	return Vector2(0.0, wide) if beside else span


## Lays a column's patches under each other; what is left of `high` is shared out among them.
func _place_column(
	column: Array, boxes: Dictionary[StringName, Rect2], span: Vector2, high: float
) -> void:
	var more: float = (high - _height_of(column, boxes)) / maxi(column.size(), 1)
	var y: float = 0.0
	for each: TreeArea in column:
		var tall: float = SIGN_ROOM + boxes[each.id].size.y + PAD + more
		_patches[each.id] = Rect2(span.x, y, span.y - span.x, tall)
		y += tall + GAP
