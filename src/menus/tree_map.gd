class_name TreeMap
extends Control
## The skill tree as a map you drag around: the camp in the middle, five branches going out. Bought
## nodes glow in their branch's colour with their level; the next ones show their name and price;
## further ones are dim silhouettes with their price. Clicking a node buys its next level.

## The player clicked this node.
signal chosen(id: StringName)
## The node under the mouse changed (&"" for none).
signal hovered_changed(id: StringName)

const RADIUS: float = 42.0
const NAME_SIZE: int = 19
const PRICE_SIZE: int = 17
const LEVEL_SIZE: int = 20
## A drag shorter than this still counts as a click.
const CLICK_SLOP: float = 6.0
const SILHOUETTE: Color = Color("#1d1a33")
const DIAMOND: Color = Color("#7ff3ff")

var gear: Upgrades
var money: int = 0
var income: Income
## Where the camp (the map's (0, 0)) is, seen from the middle of this control.
var offset: Vector2 = Vector2.ZERO
var hovered: StringName = &""

var _font: Font = ThemeDB.fallback_font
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
			var line: Color = Color(colour, 0.85) if bright else Color(colour, 0.18)
			draw_line(spot_of(need), spot_of(id), line, 6.0 if bright else 4.0, true)
	for id: StringName in tree.ids():
		_draw_node(id)


func _draw_node(id: StringName) -> void:
	var tree: SkillTree = gear.tree
	var each: SkillNode = tree.node(id)
	var at: Vector2 = spot_of(id)
	var colour: Color = _colour(id)
	var seen: SkillTree.Seen = tree.seen(id)
	var can_pay: bool = tree.can_buy(id, money)
	match seen:
		SkillTree.Seen.BOUGHT:
			draw_circle(at, RADIUS * 1.9, Color(colour, 0.12), true, -1.0, true)
			draw_circle(at, RADIUS + 5.0, MenuStyle.DARK, true, -1.0, true)
			draw_circle(at, RADIUS, colour, true, -1.0, true)
		SkillTree.Seen.OPEN:
			draw_circle(at, RADIUS + 5.0, MenuStyle.DARK, true, -1.0, true)
			draw_circle(at, RADIUS, Color(colour, 0.22), true, -1.0, true)
			draw_arc(at, RADIUS, 0.0, TAU, 48, colour, 4.0, true)
		_:
			draw_circle(at, RADIUS, SILHOUETTE, true, -1.0, true)
			draw_arc(at, RADIUS, 0.0, TAU, 48, Color(colour, 0.25), 3.0, true)
	# A ring that breathes: this can be bought right now.
	if can_pay:
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
		draw_arc(
			at, RADIUS + 10.0 + 4.0 * pulse, 0.0, TAU, 48, Color(colour, 0.5 + 0.5 * pulse), 4.0
		)
	if id == hovered:
		draw_arc(at, RADIUS + 8.0, 0.0, TAU, 48, Color.WHITE, 3.0, true)
	# A pink ring fills up while the builders put it up.
	var going: Array[float] = tree.progress(id)
	if not going.is_empty():
		var end: float = -PI / 2.0 + TAU * maxf(going[0], 0.02)
		draw_arc(at, RADIUS + 17.0, -PI / 2.0, end, 48, MenuStyle.DARK, 10.0, true)
		draw_arc(at, RADIUS + 17.0, -PI / 2.0, end, 48, Builder.PINK, 6.0, true)
	var dim: float = 0.45 if seen == SkillTree.Seen.SILHOUETTE else 1.0
	# The level inside the circle.
	var inside: String = "" if each.levels() == 0 else "%d/%d" % [tree.level(id), each.levels()]
	var ink: Color = MenuStyle.DARK if seen == SkillTree.Seen.BOUGHT else Color(MenuStyle.INK, dim)
	_text(inside, at + Vector2(0, 7), LEVEL_SIZE, ink)
	# The name above, the price below. The camp has no price, and its name goes below, out of the
	# way of the branch going up.
	var name_y: float = RADIUS + 28.0 if each.levels() == 0 else -RADIUS - 14.0
	_text(each.title, at + Vector2(0, name_y), NAME_SIZE, Color(MenuStyle.INK, dim))
	var price: int = tree.price(id)
	if price < 0:
		if each.levels() > 0:
			_text("all bought", at + Vector2(0, RADIUS + 26.0), PRICE_SIZE, Color(colour, 0.9))
		return
	var price_text: String = Short.number(price)
	var price_colour: Color = DIAMOND if can_pay else Color(MenuStyle.INK, 0.8 * dim)
	var width: float = (
		_font.get_string_size(price_text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRICE_SIZE).x
	)
	var price_at: Vector2 = at + Vector2(8.0, RADIUS + 26.0)
	_text(price_text, price_at, PRICE_SIZE, price_colour)
	_diamond(price_at + Vector2(-width / 2.0 - 12.0, -6.0), 7.0, Color(DIAMOND, dim))
	if each.era > tree.era():
		var era: String = "era %d" % each.era
		_text(era, at + Vector2(0, RADIUS + 48.0), PRICE_SIZE - 2, Color(MenuStyle.GREY, 0.8))
	elif not can_pay and seen != SkillTree.Seen.SILHOUETTE:
		var wait: String = income.wait_text(price - money)
		_text(wait, at + Vector2(0, RADIUS + 48.0), PRICE_SIZE - 2, MenuStyle.GREY)


func _colour(id: StringName) -> Color:
	return MenuStyle.BRANCH_COLOURS.get(gear.tree.node(id).branch, Color.WHITE)


## Text centred on `at` (its baseline), with a dark outline.
func _text(text: String, at: Vector2, font_size: int, colour: Color) -> void:
	if text.is_empty():
		return
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var left: Vector2 = at - Vector2(width / 2.0, 0.0)
	draw_string_outline(
		_font,
		left,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		6,
		Color(MenuStyle.DARK, colour.a)
	)
	draw_string(_font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _diamond(at: Vector2, half: float, colour: Color) -> void:
	draw_colored_polygon(
		[
			at + Vector2(0, -half),
			at + Vector2(half * 0.7, 0),
			at + Vector2(0, half),
			at + Vector2(-half * 0.7, 0),
		],
		colour
	)
