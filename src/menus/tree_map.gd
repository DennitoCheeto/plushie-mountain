class_name TreeMap
extends Control
## The skill tree as a map you drag around: the camp in the middle, five branches going out. Bought
## nodes are filled with their branch's colour and show their level; the next ones show their name
## and price; further ones are dithered rings with their price. Clicking a node buys its next level.
## Everything is drawn on the pixel grid (`PIXEL`), from `nodes.png` and the pixel font.

## The player clicked this node.
signal chosen(id: StringName)
## The node under the mouse changed (&"" for none).
signal hovered_changed(id: StringName)

const RADIUS: float = PixelArt.NODE_RADIUS * PixelArt.UI_SCALE
## A drag shorter than this still counts as a click.
const CLICK_SLOP: float = 6.0
## One art pixel of the map, in screen pixels.
const PIXEL: float = PixelArt.UI_SCALE
## Breaths a second of the ring round a node that can be bought.
const BREATHS: float = 3.0
## Blinks a second of the ring round the node a hint points at.
const BLINKS: float = 4.0
## The pink bar in a node while it is built, from the node's middle.
const BUILD_BAR: Rect2 = Rect2(-27, 21, 54, 9)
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


## The node at this point of the control, or &"".
func node_at(point: Vector2) -> StringName:
	for id: StringName in gear.tree.ids():
		if point.distance_to(spot_of(id)) <= RADIUS + 6.0:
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


func _draw_node(id: StringName) -> void:
	var tree: SkillTree = gear.tree
	var each: SkillNode = tree.node(id)
	var at: Vector2 = _snap(spot_of(id))
	var colour: Color = _colour(id)
	var seen: SkillTree.Seen = tree.seen(id)
	var can_pay: bool = tree.can_buy(id, money)
	match seen:
		SkillTree.Seen.BOUGHT:
			_node_picture(at, PixelArt.NODE_BOUGHT, colour)
		SkillTree.Seen.OPEN:
			_node_picture(at, PixelArt.NODE_OPEN, colour)
		_:
			_node_picture(at, PixelArt.NODE_FAR, colour.darkened(0.35))
	# A ring that breathes: this can be bought right now.
	if can_pay:
		_node_picture(at, PixelArt.NODE_BREATHE + int(_time * BREATHS) % 2, colour)
	if id == blinking and int(_time * BLINKS) % 2 == 0:
		_node_picture(at, PixelArt.NODE_HOVER, MenuStyle.GOLD)
	if id == hovered:
		_node_picture(at, PixelArt.NODE_HOVER, MenuStyle.INK)
	# A pink bar in it fills up while the builders put it up.
	var going: Array[float] = tree.progress(id)
	if not going.is_empty():
		var bar: Rect2 = Rect2(at + BUILD_BAR.position, BUILD_BAR.size)
		draw_rect(bar.grow(PIXEL), MenuStyle.DARK)
		var filled: float = snappedf(bar.size.x * maxf(going[0], 0.05), PIXEL)
		draw_rect(Rect2(bar.position, Vector2(filled, bar.size.y)), Builder.PINK)
	var far: bool = seen == SkillTree.Seen.SILHOUETTE
	# The level inside the circle.
	var inside: String = "" if each.levels() == 0 else "%d/%d" % [tree.level(id), each.levels()]
	_text(inside, at + Vector2(0, 8), MenuStyle.INK)
	# The name above, the price below. The camp has no price, and its name goes below, out of the
	# way of the branch going up.
	var name_y: float = RADIUS + 28.0 if each.levels() == 0 else -RADIUS - 12.0
	_text(each.title, at + Vector2(0, name_y), MenuStyle.GREY if far else MenuStyle.INK)
	var price: int = tree.price(id)
	if price < 0:
		if each.levels() > 0:
			_text("all bought", at + Vector2(0, RADIUS + 26.0), colour)
		return
	var price_text: String = Short.number(price)
	var price_colour: Color = MenuStyle.DIAMOND if can_pay else MenuStyle.GREY
	var width: float = _width(price_text)
	var price_at: Vector2 = at + Vector2(GEM_ROOM / 2.0, RADIUS + 26.0)
	_text(price_text, price_at, price_colour)
	_gem(price_at + Vector2(-width / 2.0 - GEM_ROOM, -PixelFont.HEIGHT))
	if each.era > tree.era():
		_text("era %d" % each.era, at + Vector2(0, RADIUS + 50.0), MenuStyle.GREY)
	elif not can_pay and not far:
		_text(income.wait_text(price - money), at + Vector2(0, RADIUS + 50.0), MenuStyle.GREY)


func _colour(id: StringName) -> Color:
	return MenuStyle.BRANCH_COLOURS.get(gear.tree.node(id).branch, Color.WHITE)


## A picture of `nodes.png` centred on `at`, its white in `colour`.
func _node_picture(at: Vector2, picture: int, colour: Color) -> void:
	var side: float = PixelArt.NODE * PixelArt.UI_SCALE
	draw_texture_rect_region(
		PixelArt.texture(PixelArt.NODES),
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
