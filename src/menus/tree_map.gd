class_name TreeMap
extends Control
## The skill tree as a map you drag around: the camp in the middle, five branches going out. Bought
## nodes are filled with their branch's colour; the next ones show their name and price; further ones
## are dithered rings with their price. Each shows its icon (a silhouette while it is far), and its
## level in a badge. Big steps are milestone nodes (spec 06 §8): twice as big, a gold frame, a picture
## of what they open, and hovering one lists everything it opens. Clicking a node buys its next level.
## Everything is drawn on the pixel grid (`PIXEL`), from the tree's sheets and the pixel font.

## The player clicked this node.
signal chosen(id: StringName)
## The node under the mouse changed (&"" for none).
signal hovered_changed(id: StringName)

const RADIUS: float = PixelArt.NODE_RADIUS * PixelArt.UI_SCALE
## A milestone node's radius, its gold frame included.
const BIG_RADIUS: float = (PixelArt.BIG_RADIUS + PixelArt.BIG_FRAME_WIDTH) * PixelArt.UI_SCALE
## A drag shorter than this still counts as a click.
const CLICK_SLOP: float = 6.0
## One art pixel of the map, in screen pixels.
const PIXEL: float = PixelArt.UI_SCALE
## Breaths a second of the ring round a node that can be bought.
const BREATHS: float = 3.0
## Blinks a second of the ring round the node a hint points at.
const BLINKS: float = 4.0
## The pink bar in a node while it is built, from the node's middle; a milestone's is twice as big.
const BUILD_BAR: Rect2 = Rect2(-24, 27, 48, 6)
## The list of what a milestone opens: its width, and its distance from the node.
const LIST_WIDTH: float = 420.0
const LIST_GAP: float = 18.0
## A milestone's picture until it is bought: dimmer, so that a bought one stands out.
const NOT_YET: Color = Color(0.6, 0.6, 0.6)
## Room left of a price for its diamond.
const GEM_ROOM: float = 26.0

var gear: Upgrades
var money: int = 0
var income: Income
## Where the camp (the map's (0, 0)) is, seen from the middle of this control.
var offset: Vector2 = Vector2.ZERO
var hovered: StringName = &""
## The node a hint or the "Next" line points at (spec 06 §7): a gold ring blinks round it.
var blinking: StringName = &""

var _font: Font = PixelFont.font()
var _dragging: bool = false
var _dragged: float = 0.0
var _pressed_on: StringName = &""
var _time: float = 0.0


func _init(new_gear: Upgrades, new_income: Income) -> void:
	gear = new_gear
	income = new_income
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre()


## Looks at the middle of the whole tree.
func centre() -> void:
	var box: Rect2 = Rect2()
	for id: StringName in gear.tree.ids():
		box = box.expand(gear.tree.node(id).spot)
	offset = -box.get_center()


## Moves the map so that this node is in the middle.
func look_at_node(id: StringName) -> void:
	offset = -gear.tree.node(id).spot
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


## Where a node is drawn, in this control.
func spot_of(id: StringName) -> Vector2:
	return size / 2.0 + offset + gear.tree.node(id).spot


## How far a node reaches from its middle, in this control.
func radius_of(id: StringName) -> float:
	return BIG_RADIUS if gear.tree.node(id).is_milestone() else RADIUS


## The node at this point of the control, or &"".
func node_at(point: Vector2) -> StringName:
	for id: StringName in gear.tree.ids():
		if point.distance_to(spot_of(id)) <= radius_of(id) + 6.0:
			return id
	return &""


func refresh(new_money: int) -> void:
	money = new_money
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null:
		accept_event()
		if click.button_index != MOUSE_BUTTON_LEFT and click.button_index != MOUSE_BUTTON_RIGHT:
			return
		if click.pressed:
			_dragging = true
			_dragged = 0.0
			_pressed_on = (
				node_at(click.position) if click.button_index == MOUSE_BUTTON_LEFT else &""
			)
		else:
			_dragging = false
			if _pressed_on != &"" and _dragged < CLICK_SLOP:
				chosen.emit(_pressed_on)
			_pressed_on = &""
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		accept_event()
		if _dragging:
			_dragged += motion.relative.length()
			offset += motion.relative
		var under: StringName = node_at(motion.position)
		if under != hovered:
			hovered = under
			hovered_changed.emit(hovered)
		queue_redraw()


func _draw() -> void:
	var tree: SkillTree = gear.tree
	for id: StringName in tree.ids():
		for need: StringName in tree.node(id).needs:
			if tree.node(need) == null:
				continue
			var colour: Color = _colour(id)
			var bright: bool = tree.is_bought(id)
			var line: Color = colour if bright else colour.darkened(0.7)
			_pixel_line(spot_of(need), spot_of(id), line, 2 if bright else 1)
	for id: StringName in tree.ids():
		_draw_node(id)
	if listed() != &"":
		_draw_opens_list(listed())


## How a node looks right now (spec 06 §8). `_draw_node` draws this; tests read it.
class NodeLook:
	extends RefCounted
	## A milestone: twice as big, a gold frame and a picture of what it opens.
	var big: bool = false
	## Its icon's sheet and place in it (-1: none).
	var sheet: String = ""
	var icon: int = -1
	## Still far: the icon is a flat silhouette.
	var silhouette: bool = false
	## It can be bought right now: a ring round it breathes.
	var pulsing: bool = false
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
	look.silhouette = tree.seen(id) == SkillTree.Seen.SILHOUETTE
	look.pulsing = tree.can_buy(id, money)
	var price: int = tree.price(id)
	if price >= 0 and each.era > tree.era():
		look.under = "era %d" % each.era
	elif price >= 0 and not look.pulsing and not look.silhouette:
		look.under = income.wait_text(price - money)
	return look


func _draw_node(id: StringName) -> void:
	var tree: SkillTree = gear.tree
	var each: SkillNode = tree.node(id)
	var look: NodeLook = look_of(id)
	var at: Vector2 = _snap(spot_of(id))
	var colour: Color = _colour(id)
	var seen: SkillTree.Seen = tree.seen(id)
	var big: bool = look.big
	match seen:
		SkillTree.Seen.BOUGHT:
			_node_picture(at, PixelArt.NODE_BOUGHT, colour, big)
		SkillTree.Seen.OPEN:
			_node_picture(at, PixelArt.NODE_OPEN, colour, big)
		_:
			_node_picture(at, PixelArt.NODE_FAR, colour.darkened(0.35), big)
	_icon(at, look, seen == SkillTree.Seen.BOUGHT)
	if big:
		var dim: Color = Color.WHITE.darkened(0.5) if look.silhouette else Color.WHITE
		_node_picture(at, PixelArt.BIG_FRAME, dim, true)
	# A ring that breathes: this can be bought right now.
	if look.pulsing:
		_node_picture(at, PixelArt.NODE_BREATHE + int(_time * BREATHS) % 2, colour, big)
	if id == blinking and int(_time * BLINKS) % 2 == 0:
		_node_picture(at, PixelArt.NODE_HOVER, MenuStyle.GOLD, big)
	if id == hovered:
		_node_picture(at, PixelArt.NODE_HOVER, MenuStyle.INK, big)
	var radius: float = radius_of(id)
	# A pink bar in it fills up while the builders put it up.
	var going: Array[float] = tree.progress(id)
	if not going.is_empty():
		var times: float = 2.0 if big else 1.0
		var bar: Rect2 = Rect2(at + BUILD_BAR.position * times, BUILD_BAR.size * times)
		draw_rect(bar.grow(PIXEL), MenuStyle.DARK)
		var filled: float = snappedf(bar.size.x * maxf(going[0], 0.05), PIXEL)
		draw_rect(Rect2(bar.position, Vector2(filled, bar.size.y)), Builder.PINK)
	# The level in a badge on the bottom right of the ring.
	if each.levels() > 0:
		var level: String = "%d/%d" % [tree.level(id), each.levels()]
		_badge(level, at + Vector2.ONE * radius * 0.72, colour)
	# The name above, the price below. The camp has no price, and its name goes below, out of the
	# way of the branch going up.
	var name_y: float = radius + 28.0 if each.levels() == 0 else -radius - 12.0
	_text(each.title, at + Vector2(0, name_y), MenuStyle.GREY if look.silhouette else MenuStyle.INK)
	var price: int = tree.price(id)
	if price < 0:
		if each.levels() > 0:
			_text("all bought", at + Vector2(0, radius + 26.0), colour)
		return
	var price_text: String = Short.number(price)
	var price_colour: Color = MenuStyle.DIAMOND if look.pulsing else MenuStyle.GREY
	var width: float = _width(price_text)
	var price_at: Vector2 = at + Vector2(GEM_ROOM / 2.0, radius + 26.0)
	_text(price_text, price_at, price_colour)
	_gem(price_at + Vector2(-width / 2.0 - GEM_ROOM, -PixelFont.HEIGHT))
	_text(look.under, at + Vector2(0, radius + 50.0), MenuStyle.GREY)


## The node's icon in its middle, or a milestone's picture; a flat silhouette while it is far.
## A milestone's picture is dimmed (`NOT_YET`) until it is bought.
func _icon(at: Vector2, look: NodeLook, bought: bool) -> void:
	if look.icon < 0:
		return
	var cell: int = PixelArt.MILESTONE if look.big else PixelArt.TREE_ICON
	var side: float = cell * PixelArt.UI_SCALE
	var dim: bool = look.big and not bought and not look.silhouette
	draw_texture_rect_region(
		PixelArt.texture(look.sheet),
		Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side),
		Rect2(look.icon * side, side if look.silhouette else 0.0, side, side),
		NOT_YET if dim else Color.WHITE
	)


## A small dark badge with `text` in it, centred on `at`, edged in `colour`.
func _badge(text: String, at: Vector2, colour: Color) -> void:
	var box: Vector2 = Vector2(_width(text) + 4.0 * PIXEL, PixelFont.HEIGHT * 2.0)
	var rect: Rect2 = Rect2(_snap(at - box / 2.0), box)
	draw_rect(rect.grow(PIXEL), colour)
	draw_rect(rect, MenuStyle.DARK)
	_text(text, rect.position + Vector2(box.x / 2.0, PixelArt.FONT_ASCENT * 2.0), MenuStyle.INK)


## The milestone whose list of what it opens shows (the one under the mouse), or &"".
func listed() -> StringName:
	var each: SkillNode = gear.tree.node(hovered)
	return hovered if each != null and each.is_milestone() else &""


## What a milestone opens: its own words ("Opens bears, carts, the lift and belts"), then the
## nodes of the tree that open with it.
func opens_list(id: StringName) -> PackedStringArray:
	var tree: SkillTree = gear.tree
	var opens: String = tree.node(id).opens
	var lines: PackedStringArray = [opens.left(1).to_upper() + opens.substr(1)]
	var names: PackedStringArray = []
	for other: StringName in tree.opened_by(id):
		names.append(tree.node(other).title)
	if not names.is_empty():
		lines.append("In the tree: " + ", ".join(names))
	return lines


## The list beside the milestone, on the side where it fits.
func _draw_opens_list(id: StringName) -> void:
	var text: String = "\n".join(opens_list(id))
	var room: Vector2 = MenuStyle.ROOM
	var high: float = (
		_font
		. get_multiline_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, LIST_WIDTH, MenuStyle.TEXT_SIZE
		)
		. y
	)
	var box: Vector2 = Vector2(LIST_WIDTH, high) + room * 2.0
	var at: Vector2 = spot_of(id)
	var left: float = at.x + radius_of(id) + LIST_GAP
	if left + box.x > size.x:
		left = at.x - radius_of(id) - LIST_GAP - box.x
	var top: float = clampf(at.y - box.y / 2.0, 0.0, maxf(size.y - box.y, 0.0))
	var rect: Rect2 = Rect2(_snap(Vector2(left, top)), box)
	draw_style_box(MenuStyle.frame(&"panel"), rect)
	draw_multiline_string(
		_font,
		(rect.position + room + Vector2(0, PixelArt.FONT_ASCENT * 2.0)).round(),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		LIST_WIDTH,
		MenuStyle.TEXT_SIZE,
		-1,
		MenuStyle.INK
	)


func _colour(id: StringName) -> Color:
	return MenuStyle.BRANCH_COLOURS.get(gear.tree.node(id).branch, Color.WHITE)


## A picture of `nodes.png` (or `big_nodes.png`) centred on `at`, its white in `colour`.
func _node_picture(at: Vector2, picture: int, colour: Color, big: bool = false) -> void:
	var side: float = (PixelArt.BIG_NODE if big else PixelArt.NODE) * PixelArt.UI_SCALE
	draw_texture_rect_region(
		PixelArt.texture(PixelArt.BIG_NODES if big else PixelArt.NODES),
		Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side),
		Rect2(picture * side, 0, side, side),
		colour
	)


## A line of square pixels, `thickness` art pixels thick, on the art pixel grid.
func _pixel_line(from: Vector2, to: Vector2, colour: Color, thickness: int) -> void:
	var steps: int = maxi(ceili(from.distance_to(to) / PIXEL), 1)
	var square: Vector2 = Vector2.ONE * PIXEL * thickness
	for i: int in steps + 1:
		var at: Vector2 = _snap(from.lerp(to, float(i) / steps))
		draw_rect(Rect2(at - square / 2.0, square), colour)


## The closest point on the art pixel grid.
func _snap(at: Vector2) -> Vector2:
	return (at / PIXEL).round() * PIXEL


func _width(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MenuStyle.TEXT_SIZE).x


## Text centred on `at` (its baseline), on whole screen pixels.
func _text(text: String, at: Vector2, colour: Color) -> void:
	if text.is_empty():
		return
	var left: Vector2 = (at - Vector2(_width(text) / 2.0, 0.0)).round()
	draw_string(_font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, MenuStyle.TEXT_SIZE, colour)


## The diamond of the press, two screen pixels per art pixel, its top left at `at`.
func _gem(at: Vector2) -> void:
	var cell: Vector2 = Vector2(PixelArt.DIAMOND_CELL)
	draw_texture_rect_region(
		PixelArt.texture(PixelArt.DIAMOND), Rect2(at.round(), cell * 2.0), Rect2(Vector2.ZERO, cell)
	)
