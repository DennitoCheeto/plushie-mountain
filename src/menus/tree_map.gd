class_name TreeMap
extends Control
## The skill tree as one map with named areas (spec 08 §6): each area is a patch in its colour with a
## big sign, and grows outwards from the base (`TreeLayout` works out the places from the data). Bought
## nodes are filled with their area's colour; the next ones are rings; further ones dithered rings with
## a silhouette. Every node shows its name and price at every zoom; big steps are milestone nodes (spec
## 06 §8). Clicking a node buys its next level, pointing at it opens a box beside it (`TreeBox`).
## The mouse wheel zooms in whole-pixel stops (`ZOOMS`), out to the stop where names would begin to
## overlap (`furthest`); the text stays one size. A node that just opened gets its line drawn, pops up
## and is marked NEW until the mouse was on it. `TreeDrawing` draws it all in layers, so that dragging
## only moves them.

## The player clicked this node.
signal chosen(id: StringName)
## The node under the mouse changed (&"" for none).
signal hovered_changed(id: StringName)
## A node that just opened popped up on the map.
signal popped(id: StringName)

const RADIUS: float = PixelArt.NODE_RADIUS * PixelArt.UI_SCALE
## A milestone node's radius, its gold frame included.
const BIG_RADIUS: float = (PixelArt.BIG_RADIUS + PixelArt.BIG_FRAME_WIDTH) * PixelArt.UI_SCALE
## How far the ring round a node that can be bought reaches.
const RING: float = RADIUS + 12.0
const BIG_RING: float = BIG_RADIUS + 15.0
## A drag shorter than this still counts as a click.
const CLICK_SLOP: float = 6.0
## One art pixel of the map, in screen pixels at zoom 1.
const PIXEL: float = PixelArt.UI_SCALE
## The zoom stops: a tree pixel is 1, 2, 3, 4 or 6 screen pixels, so the art stays crisp.
const ZOOMS: Array[float] = [1.0 / 3.0, 2.0 / 3.0, 1.0, 4.0 / 3.0, 2.0]
## From this zoom on there is room for a line under the price: the era, or how long it takes to pay.
const UNDER_ZOOM: float = 1.0
## The text under a node: how far below it, how high a row is, how wide a name may be before it goes on
## in the next row, and the room left of a price for its diamond.
const TEXT_GAP: float = 6.0
const ROW: float = PixelFont.HEIGHT * 2.0
const NAME_WIDTH: float = 150.0
const GEM_ROOM: float = 26.0
## The widest price and level there are.
const WIDEST_PRICE: String = "888.8K"
const WIDEST_LEVEL: String = "8/8"
const ALL_BOUGHT: String = "all bought"
## A node that just opened: its line is drawn this long, then it pops up this long; with several, each
## starts this much after the one before.
const LINE_SECONDS: float = 0.45
const POP_SECONDS: float = 0.35
const STAGGER_SECONDS: float = 0.12

var gear: Upgrades
var money: int = 0
var income: Income
var layout: TreeLayout
## Where the camp (the map's (0, 0)) is, seen from the middle of this control.
var offset: Vector2 = Vector2.ZERO
## How big the map is drawn: one of `ZOOMS`.
var zoom: float = 1.0
var hovered: StringName = &""
## The node a hint or the "Next" line points at (spec 06 §7): a gold ring blinks round it.
var blinking: StringName = &""
## The nodes that are opening on the map right now, and for how many seconds (below 0: waiting).
var opening: Dictionary[StringName, float] = {}
## Seconds the map has been shown, for what blinks and breathes.
var time: float = 0.0

var _drawing: TreeDrawing
var _box: TreeBox
var _furthest: int = 0
var _dragging: bool = false
var _dragged: float = 0.0
var _pressed_on: StringName = &""
## Nobody moved the map yet: it shows the whole tree.
var _untouched: bool = true


func _init(new_gear: Upgrades, new_income: Income) -> void:
	gear = new_gear
	income = new_income
	layout = TreeLayout.new(gear.tree.rules)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_furthest = _first_clear_stop()
	_box = TreeBox.new(self)
	_drawing = TreeDrawing.new(self, _box)
	gear.tree.opened.connect(_on_opened)
	resized.connect(_on_resized)
	centre()


## The whole tree at the furthest zoom; one that is bigger than the screen starts at the camp.
func centre() -> void:
	zoom = furthest()
	offset = -(layout.bounds().get_center() if fits_on_screen() else Vector2.ZERO) * zoom


## True when the whole tree fits on the map at the furthest zoom: no need to jump to an area.
func fits_on_screen() -> bool:
	var whole: Rect2 = layout.bounds()
	return whole.size.x * furthest() <= size.x and whole.size.y * furthest() <= size.y


## Back to the whole tree, as when it was first opened.
func show_whole() -> void:
	_untouched = true
	centre()


## Moves the map so that this node is in the middle.
func look_at_node(id: StringName) -> void:
	_untouched = false
	offset = -layout.spot(id) * zoom


## Jumps to an area: all of it on the screen, as big as fits.
func look_at_area(id: StringName) -> void:
	_untouched = false
	var patch: Rect2 = layout.patch(id)
	zoom = furthest()
	for stop: float in ZOOMS:
		if stop > zoom and patch.size.x * stop <= size.x and patch.size.y * stop <= size.y:
			zoom = stop
	offset = -patch.get_center() * zoom


## Zooms `steps` stops in (negative: out), keeping the map point under `point` where it is.
func zoom_by(steps: int, point: Vector2) -> void:
	_untouched = false
	var new_zoom: float = ZOOMS[clampi(_stop() + steps, _furthest, ZOOMS.size() - 1)]
	if is_equal_approx(new_zoom, zoom):
		return
	var on_map: Vector2 = (point - size / 2.0 - offset) / zoom
	zoom = new_zoom
	offset = (point - size / 2.0 - on_map * zoom).round()


## The furthest zoom: one stop further out, names or prices would overlap.
func furthest() -> float:
	return ZOOMS[_furthest]


func _first_clear_stop() -> int:
	for stop: int in ZOOMS.size():
		if not _crowded(ZOOMS[stop]):
			return stop
	return ZOOMS.size() - 1


## Two nodes with their texts overlap at this zoom.
func _crowded(at_zoom: float) -> bool:
	var taken: Array[Rect2] = []
	for id: StringName in gear.tree.ids():
		var rect: Rect2 = room_of(id, at_zoom)
		for other: Rect2 in taken:
			if rect.intersects(other):
				return true
		taken.append(rect)
	return false


## The zoom stop closest to `zoom`.
func _stop() -> int:
	var best: int = 0
	for i: int in ZOOMS.size():
		if absf(ZOOMS[i] - zoom) < absf(ZOOMS[best] - zoom):
			best = i
	return best


func _on_resized() -> void:
	if _untouched:
		centre()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	time += delta
	for id: StringName in opening.keys():
		var before: float = opening[id]
		opening[id] += delta
		if before < LINE_SECONDS and opening[id] >= LINE_SECONDS:
			popped.emit(id)
		if opening[id] >= LINE_SECONDS + POP_SECONDS:
			opening.erase(id)
	_drawing.follow()


## A node opened: as soon as the map is looked at, its line is drawn and it pops up.
func _on_opened(id: StringName) -> void:
	var start: float = 0.0
	for age: float in opening.values():
		start = minf(start, age - STAGGER_SECONDS)
	opening[id] = start


## The line to this node is still being drawn: the node looks as closed as before.
func is_arriving(id: StringName) -> bool:
	return opening.get(id, LINE_SECONDS) < LINE_SECONDS


## Where a node is drawn, in this control.
func spot_of(id: StringName) -> Vector2:
	return size / 2.0 + offset + layout.spot(id) * zoom


## How far a node reaches from its middle, in this control.
func radius_of(id: StringName) -> float:
	return (BIG_RADIUS if gear.tree.node(id).is_milestone() else RADIUS) * zoom


## An area's patch, in this control.
func patch_of(area: StringName) -> Rect2:
	var patch: Rect2 = layout.patch(area)
	return Rect2(size / 2.0 + offset + patch.position * zoom, patch.size * zoom)


## Where an area's sign is drawn: in the middle of the top of its patch, or as close to that as the
## part of the patch on the screen allows. An empty rect when none of it is on the screen.
func sign_rect(area: StringName) -> Rect2:
	return _drawing.sign_rect(area)


## The node at this point of the control, or &"".
func node_at(point: Vector2) -> StringName:
	for id: StringName in gear.tree.ids():
		if point.distance_to(spot_of(id)) <= radius_of(id) + 6.0:
			return id
	return &""


func refresh(new_money: int) -> void:
	money = new_money
	_drawing.refresh()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null:
		accept_event()
		_on_button(click)
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	accept_event()
	if _dragging:
		_untouched = false
		_dragged += motion.relative.length()
		# The map cannot be dragged away: the middle of the view stays on it.
		var whole: Rect2 = layout.bounds()
		offset = (offset + motion.relative).clamp(-whole.end * zoom, -whole.position * zoom)
	point_at(node_at(motion.position))


func _on_button(click: InputEventMouseButton) -> void:
	if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if click.pressed:
			zoom_by(1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1, click.position)
		return
	if click.button_index != MOUSE_BUTTON_LEFT and click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if click.pressed:
		_dragging = true
		_dragged = 0.0
		_pressed_on = node_at(click.position) if click.button_index == MOUSE_BUTTON_LEFT else &""
		return
	_dragging = false
	if _pressed_on != &"" and _dragged < CLICK_SLOP:
		chosen.emit(_pressed_on)
	_pressed_on = &""


## The mouse is on this node (&"": on none): its box shows, and it is not new any more.
func point_at(id: StringName) -> void:
	if id == hovered:
		return
	hovered = id
	if gear.tree.fresh.has(id):
		gear.tree.look_at(id)
		_drawing.refresh()
	hovered_changed.emit(hovered)


## How a node looks right now (spec 06 §8). `TreeDrawing` draws this; tests read it.
class NodeLook:
	extends RefCounted
	## A milestone: twice as big, a gold frame and a picture of what it opens.
	var big: bool = false
	## Its icon's sheet and place in it (-1: none).
	var sheet: String = ""
	var icon: int = -1
	## Still far (or its line is still being drawn): the icon is a flat silhouette.
	var silhouette: bool = false
	## It can be bought right now: a ring round it breathes.
	var pulsing: bool = false
	## It opened and the player has not looked at it yet: marked NEW.
	var fresh: bool = false
	## Its name in rows, and the line below it: its price, or that everything is bought.
	var name_rows: PackedStringArray = []
	var price: String = ""
	## False when `price` is words: no diamond in front of it.
	var costs: bool = false
	## Under its price: the era that opens it, or how long until it can be paid ("" for nothing).
	var under: String = ""


func look_of(id: StringName) -> NodeLook:
	var tree: SkillTree = gear.tree
	var each: SkillNode = tree.node(id)
	var look: NodeLook = NodeLook.new()
	look.big = each.is_milestone()
	look.sheet = PixelArt.MILESTONES if look.big else PixelArt.TREE_ICONS
	var names: PackedStringArray = (
		PixelArt.MILESTONE_NAMES if look.big else PixelArt.TREE_ICON_NAMES
	)
	look.icon = names.find(String(each.icon))
	look.silhouette = tree.seen(id) == SkillTree.Seen.SILHOUETTE or is_arriving(id)
	look.pulsing = tree.can_buy(id, money) and not is_arriving(id)
	look.fresh = tree.fresh.has(id)
	look.name_rows = _drawing.rows_of(each.title)
	var price: int = tree.price(id)
	look.costs = price >= 0
	if look.costs:
		look.price = Short.number(price)
	elif each.levels() > 0:
		look.price = ALL_BOUGHT
	if look.costs and each.era > tree.era():
		look.under = "era %d" % each.era
	elif look.costs and not look.pulsing and not look.silhouette:
		# Without an income there is no time to tell; the box says why.
		var missing: int = price - money
		look.under = "" if income.seconds_until(missing) < 0.0 else income.wait_text(missing)
	return look


## Where a node is drawn with its ring, badge, name and price: the box keeps out of this.
func node_rect(id: StringName) -> Rect2:
	var room: Rect2 = room_of(id, zoom)
	room.position += size / 2.0 + offset
	return room


## The most room a node ever takes at this zoom, seen from the camp: its ring, its badge, its name and
## the widest price it can have.
func room_of(id: StringName, at_zoom: float) -> Rect2:
	var each: SkillNode = gear.tree.node(id)
	var big: bool = each.is_milestone()
	var ring: float = (BIG_RING if big else RING) * at_zoom
	var rows: PackedStringArray = TreeDrawing.wrapped(each.title, NAME_WIDTH)
	var half: float = maxf(ring, (TreeDrawing.width_of(WIDEST_PRICE) + GEM_ROOM) / 2.0)
	for row: String in rows:
		half = maxf(half, TreeDrawing.width_of(row) / 2.0)
	if each.levels() > 1:
		var badge: float = TreeDrawing.width_of(WIDEST_LEVEL) + 6.0 * PIXEL
		half = maxf(half, badge_at(big, at_zoom).x + badge / 2.0)
	var bottom: float = (BIG_RADIUS if big else RADIUS) * at_zoom + TEXT_GAP
	bottom += ROW * (rows.size() + 1 + int(at_zoom >= UNDER_ZOOM))
	var at: Vector2 = layout.spot(id) * at_zoom
	return Rect2(at.x - half, at.y - ring, half * 2.0, ring + bottom)


## Where a node's level badge is, from its middle: on the bottom right of its ring.
static func badge_at(big: bool, at_zoom: float) -> Vector2:
	return Vector2.ONE * (BIG_RADIUS if big else RADIUS) * at_zoom * 0.72


## All the text of a node's box, a paragraph a line.
func box_text(id: StringName) -> String:
	return _box.text(id)


func box_rect(id: StringName) -> Rect2:
	return _box.rect(id)


## The milestone whose list of what it opens shows (the one under the mouse), or &"".
func listed() -> StringName:
	var each: SkillNode = gear.tree.node(hovered)
	return hovered if each != null and each.is_milestone() else &""


func opens_list(id: StringName) -> PackedStringArray:
	return _box.opens_list(id)
