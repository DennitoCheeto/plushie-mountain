class_name TreeDrawing
extends RefCounted
## Draws the skill tree's map (`TreeMap`) in four layers, so that nothing is drawn again that did not
## change. The art (patches, lines, nodes) is drawn in map units, a canvas per area, and then only moved
## and scaled. The words (names, prices, levels, NEW) keep their size: every node has its own
## (`NodeWords`), and another zoom only moves them. What moves (rings that breathe, a node that pops up)
## and what stays on the screen (signs, the box) are drawn every frame. All of it lies on the pixel grid.

## The colour of the node everything starts from.
const START_COLOUR: Color = Color("#ead4aa")
## How much of its area's colour a patch, its edge and the lines have.
const PATCH_TINT: float = 0.18
const EDGE_TINT: float = 0.5
const OPEN_LINE: float = 0.7
const FAR_LINE: float = 0.4
const EDGE: float = 4.0
## A milestone's picture until it is bought: dimmer, so that a bought one stands out.
const NOT_YET: Color = Color(0.6, 0.6, 0.6)
## Breaths a second of the ring round a node that can be bought.
const BREATHS: float = 3.0
## Blinks a second of the ring round the node a hint points at.
const BLINKS: float = 4.0
## The pink bar in a node while it is built, from the node's middle; a milestone's is twice as big.
const BUILD_BAR: Rect2 = Rect2(-24, 27, 48, 6)
## How much bigger than itself a node gets while it pops up.
const POP_OVER: float = 0.35
const NEW: String = "NEW"
const NEW_COLOUR: Color = Color("#e43b44")
## An area's sign: its board, its height, its picture, the room in it and how far it keeps from the
## edge of the patch and the screen.
const BOARD: Color = Color("#733e39")
const SIGN_HEIGHT: float = 44.0
const SIGN_ICON: float = PixelArt.TREE_ICON * 2.0
const SIGN_ROOM: float = 10.0
const SIGN_FROM_EDGE: float = 8.0

static var _widths: Dictionary[String, float] = {}

var _map: TreeMap
var _box: TreeBox
var _font: Font = PixelFont.font()
var _art: Node2D = Node2D.new()
var _live: Node2D = Node2D.new()
var _text: Node2D = Node2D.new()
var _top: Node2D = Node2D.new()
## What the layers show: the tree's `revision`, the zoom, and the nodes still being opened.
var _revision: int = -1
var _zoom: float = 0.0
var _opening: Array[StringName] = []
var _words_of: Dictionary[StringName, NodeWords] = {}
## Names in rows, by name.
var _rows: Dictionary[String, PackedStringArray] = {}
## The nodes with something that moves: those that can be bought and those being built.
var _pulsing: Array[StringName] = []
var _building: Array[StringName] = []


func _init(map: TreeMap, box: TreeBox) -> void:
	_map = map
	_box = box
	for layer: Node2D in [_art, _live, _text, _top]:
		map.add_child(layer)
	# A canvas per area: those that are off the screen are skipped.
	for area: TreeArea in map.layout.rules.areas:
		var canvas: Node2D = Node2D.new()
		_art.add_child(canvas)
		canvas.draw.connect(_draw_area.bind(canvas, area))
	for id: StringName in map.gear.tree.ids():
		_add_words(id)
	_live.draw.connect(_draw_live)
	_top.draw.connect(_draw_top)


## Moves the layers to where the map is and draws again what changed.
func follow() -> void:
	var middle: Vector2 = (_map.size / 2.0 + _map.offset).round()
	for layer: Node2D in [_art, _live]:
		layer.position = middle
		layer.scale = Vector2.ONE * _map.zoom
	_text.position = middle
	var now: Array[StringName] = _map.opening.keys()
	if _revision != _map.gear.tree.revision or now != _opening:
		_revision = _map.gear.tree.revision
		_opening = now
		for canvas: Node2D in _art.get_children():
			canvas.queue_redraw()
		refresh()
	if _zoom != _map.zoom:
		_zoom = _map.zoom
		_place_words()
	_live.queue_redraw()
	_top.queue_redraw()


## The money, a price or a NEW mark may have changed: what says something else is drawn again.
func refresh() -> void:
	var tree: SkillTree = _map.gear.tree
	_pulsing.clear()
	_building.clear()
	for id: StringName in tree.ids():
		if tree.can_buy(id, _map.money):
			_pulsing.append(id)
		if tree.unbuilt(id) > 0:
			_building.append(id)
		_renew_words(id)


## An area's patch with its lines and nodes.
func _draw_area(canvas: Node2D, area: TreeArea) -> void:
	var tree: SkillTree = _map.gear.tree
	var patch: Rect2 = _map.layout.patch(area.id)
	canvas.draw_rect(patch, _tinted(area.colour, EDGE_TINT))
	canvas.draw_rect(patch.grow(-EDGE), _tinted(area.colour, PATCH_TINT))
	var here: Array[StringName] = tree.ids().filter(
		func(id: StringName) -> bool: return _map.layout.area_of(tree.node(id)) == area
	)
	for id: StringName in here:
		for need: StringName in _lines_to(id):
			_draw_line_between(canvas, need, id)
	for id: StringName in here:
		if not _map.opening.has(id):
			_node(canvas, id, _map.layout.spot(id), tree.seen(id))


## Bright between two bought nodes, lit to one that is open, thin and dark to one that is still far.
func _draw_line_between(canvas: Node2D, need: StringName, id: StringName) -> void:
	var tree: SkillTree = _map.gear.tree
	var colour: Color = _colour(id)
	var lit: bool = tree.is_bought(need) and tree.is_open(id) and not _map.opening.has(id)
	if not (lit and tree.is_bought(id)):
		colour = _tinted(colour, OPEN_LINE if lit else FAR_LINE)
	_line(canvas, _map.layout.spot(need), _map.layout.spot(id), colour, 2 if lit else 1)


## The nodes of the same area a line comes from. What opens from another area (the first node of each
## opens from the camp) has none: its box says what it needs.
func _lines_to(id: StringName) -> Array[StringName]:
	var tree: SkillTree = _map.gear.tree
	var from: Array[StringName] = []
	for need: StringName in tree.node(id).needs:
		var other: SkillNode = tree.node(need)
		if other != null and _map.layout.area_of(other) == _map.layout.area_of(tree.node(id)):
			from.append(need)
	return from


## A node's disc or ring, its picture and a milestone's gold frame, in map units.
func _node(canvas: CanvasItem, id: StringName, at: Vector2, seen: SkillTree.Seen) -> void:
	var look: TreeMap.NodeLook = _map.look_of(id)
	var colour: Color = _colour(id)
	var far: bool = seen == SkillTree.Seen.SILHOUETTE
	var picture: int = PixelArt.NODE_OPEN
	if seen == SkillTree.Seen.BOUGHT:
		picture = PixelArt.NODE_BOUGHT
	elif far:
		picture = PixelArt.NODE_FAR
		colour = colour.darkened(0.35)
	_picture(canvas, at, picture, colour, look.big)
	if look.icon >= 0:
		# The node's icon in its middle, or a milestone's picture; a flat silhouette while it is far.
		var cell: int = PixelArt.MILESTONE if look.big else PixelArt.TREE_ICON
		var side: float = cell * PixelArt.UI_SCALE
		canvas.draw_texture_rect_region(
			PixelArt.texture(look.sheet),
			Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side),
			Rect2(look.icon * side, side if far else 0.0, side, side),
			NOT_YET if look.big and seen == SkillTree.Seen.OPEN else Color.WHITE
		)
	if look.big:
		var dim: Color = Color.WHITE.darkened(0.5) if far else Color.WHITE
		_picture(canvas, at, PixelArt.BIG_FRAME, dim, true)


## A picture of `nodes.png` (or `big_nodes.png`) centred on `at`, its white in `colour`.
func _picture(canvas: CanvasItem, at: Vector2, picture: int, colour: Color, big: bool) -> void:
	var side: float = (PixelArt.BIG_NODE if big else PixelArt.NODE) * PixelArt.UI_SCALE
	canvas.draw_texture_rect_region(
		PixelArt.texture(PixelArt.BIG_NODES if big else PixelArt.NODES),
		Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side),
		Rect2(picture * side, 0, side, side),
		colour
	)


## A line of art pixels, `thick` of them thick: a straight one is one bar, a slanted one a stair of
## bars.
static func _line(
	canvas: CanvasItem, from: Vector2, to: Vector2, colour: Color, thick: int
) -> void:
	var along: int = 0 if absf(to.x - from.x) >= absf(to.y - from.y) else 1
	var across: int = 1 - along
	var first: Vector2 = from if from[along] <= to[along] else to
	var last: Vector2 = to if from[along] <= to[along] else from
	var pixel: float = TreeMap.PIXEL
	var steps: int = absi(roundi((last[across] - first[across]) / pixel)) + 1
	for i: int in steps:
		var start: float = snappedf(lerpf(first[along], last[along], float(i) / steps), pixel)
		var end: float = snappedf(lerpf(first[along], last[along], (i + 1.0) / steps), pixel)
		var share: float = float(i) / maxi(steps - 1, 1)
		var level: float = snappedf(lerpf(first[across], last[across], share), pixel)
		var corner: Vector2 = Vector2.ZERO
		corner[along] = start
		corner[across] = level - pixel * floorf(thick / 2.0)
		var bar: Vector2 = Vector2.ZERO
		bar[along] = end - start
		bar[across] = pixel * thick
		canvas.draw_rect(Rect2(corner, bar), colour)


func _draw_live() -> void:
	var tree: SkillTree = _map.gear.tree
	for id: StringName in _map.opening:
		_draw_opening(id, _map.opening[id])
	# A ring that breathes: this can be bought right now.
	var breath: int = PixelArt.NODE_BREATHE + int(_map.time * BREATHS) % 2
	for id: StringName in _pulsing:
		if not _map.opening.has(id):
			_ring(id, breath, _colour(id))
	if tree.node(_map.blinking) != null and int(_map.time * BLINKS) % 2 == 0:
		_ring(_map.blinking, PixelArt.NODE_HOVER, MenuStyle.GOLD)
	if tree.node(_map.hovered) != null:
		_ring(_map.hovered, PixelArt.NODE_HOVER, MenuStyle.INK)
	# A pink bar fills up while the builders put it up.
	for id: StringName in _building:
		var going: Array[float] = tree.progress(id)
		if going.is_empty():
			continue
		var times: float = 2.0 if tree.node(id).is_milestone() else 1.0
		var at: Vector2 = _map.layout.spot(id)
		var bar: Rect2 = Rect2(at + BUILD_BAR.position * times, BUILD_BAR.size * times)
		_live.draw_rect(bar.grow(TreeMap.PIXEL), MenuStyle.DARK)
		bar.size.x = snappedf(bar.size.x * maxf(going[0], 0.05), TreeMap.PIXEL)
		_live.draw_rect(bar, Builder.PINK)


func _ring(id: StringName, picture: int, colour: Color) -> void:
	var big: bool = _map.gear.tree.node(id).is_milestone()
	_picture(_live, _map.layout.spot(id), picture, colour, big)


## A node that just opened: the line grows towards it, then it pops up, bigger than it is and back.
func _draw_opening(id: StringName, age: float) -> void:
	var tree: SkillTree = _map.gear.tree
	var at: Vector2 = _map.layout.spot(id)
	for need: StringName in _lines_to(id):
		if age <= 0.0 or not tree.is_bought(need):
			continue
		var from: Vector2 = _map.layout.spot(need)
		var tip: Vector2 = from.lerp(at, minf(age / TreeMap.LINE_SECONDS, 1.0))
		_line(_live, from, tip.snapped(Vector2.ONE * TreeMap.PIXEL), _colour(id), 2)
		# The node the line comes from stays in front of it.
		_node(_live, need, from, tree.seen(need))
	if _map.is_arriving(id):
		_node(_live, id, at, SkillTree.Seen.SILHOUETTE)
		return
	var share: float = clampf((age - TreeMap.LINE_SECONDS) / TreeMap.POP_SECONDS, 0.0, 1.0)
	_live.draw_set_transform(at, 0.0, Vector2.ONE * (1.0 + POP_OVER * sin(share * PI)))
	_node(_live, id, Vector2.ZERO, tree.seen(id))
	_live.draw_set_transform(Vector2.ZERO)


## The words of one node. Each part is drawn round its own zero point and keeps its size, so another
## zoom only moves them (`place`), and only the nodes on the screen cost anything.
class NodeWords:
	extends RefCounted
	## Its name and price under it, the line under those, its level, and NEW.
	var label: Node2D = Node2D.new()
	var under: Node2D = Node2D.new()
	var badge: Node2D = Node2D.new()
	var fresh: Node2D = Node2D.new()
	## What they say now.
	var says: String = ""

	func parts() -> Array[Node2D]:
		return [label, under, badge, fresh]


func _add_words(id: StringName) -> void:
	var made: NodeWords = NodeWords.new()
	for part: Node2D in made.parts():
		_text.add_child(part)
	made.label.draw.connect(_draw_label.bind(made.label, id))
	made.under.draw.connect(_draw_under.bind(made.under, id))
	made.badge.draw.connect(_draw_level.bind(made.badge, id))
	made.fresh.draw.connect(_draw_fresh.bind(made.fresh))
	_words_of[id] = made


## Draws a node's words again if they say something else now.
func _renew_words(id: StringName) -> void:
	var look: TreeMap.NodeLook = _map.look_of(id)
	var words: NodeWords = _words_of[id]
	var says: String = (
		"%s %s %s %d" % [look.price, look.silhouette, look.pulsing, _map.gear.tree.level(id)]
	)
	if says != words.says:
		words.says = says
		words.label.queue_redraw()
		words.badge.queue_redraw()
	words.under.queue_redraw()
	words.fresh.visible = look.fresh and not _map.opening.has(id)


## Puts every node's words where this zoom has them.
func _place_words() -> void:
	for id: StringName in _words_of:
		var words: NodeWords = _words_of[id]
		var each: SkillNode = _map.gear.tree.node(id)
		var at: Vector2 = (_map.layout.spot(id) * _map.zoom).round()
		var corner: Vector2 = TreeMap.badge_at(each.is_milestone(), _map.zoom).round()
		words.label.position = at + Vector2(0.0, roundf(_map.radius_of(id) + TreeMap.TEXT_GAP))
		words.under.position = (
			words.label.position + Vector2(0.0, TreeMap.ROW * (rows_of(each.title).size() + 1))
		)
		words.under.visible = _map.zoom >= TreeMap.UNDER_ZOOM - 0.01
		words.badge.position = at + corner
		words.fresh.position = at - corner


## A node's name, and its price in the row below.
func _draw_label(canvas: Node2D, id: StringName) -> void:
	var look: TreeMap.NodeLook = _map.look_of(id)
	var wide: float = width_of(look.price) + (TreeMap.GEM_ROOM if look.costs else 0.0)
	for row: String in look.name_rows:
		wide = maxf(wide, width_of(row))
	_clear_behind(canvas, id, wide, look.name_rows.size() + int(not look.price.is_empty()))
	var y: float = PixelArt.FONT_ASCENT * 2.0
	for row: String in look.name_rows:
		_words(canvas, row, Vector2(0.0, y), MenuStyle.GREY if look.silhouette else MenuStyle.INK)
		y += TreeMap.ROW
	if not look.costs:
		_words(canvas, look.price, Vector2(0.0, y), _colour(id))
		return
	var price_at: Vector2 = Vector2(TreeMap.GEM_ROOM / 2.0, y)
	_words(canvas, look.price, price_at, MenuStyle.DIAMOND if look.pulsing else MenuStyle.GREY)
	# The diamond of the press in front of it, two screen pixels per art pixel.
	var gem: Vector2 = Vector2(PixelArt.DIAMOND_CELL)
	var left: float = price_at.x - width_of(look.price) / 2.0 - TreeMap.GEM_ROOM
	var gem_at: Vector2 = Vector2(left, y - PixelFont.HEIGHT - 4.0).round()
	canvas.draw_texture_rect_region(
		PixelArt.texture(PixelArt.DIAMOND), Rect2(gem_at, gem * 2.0), Rect2(Vector2.ZERO, gem)
	)


## The line under the price: the era, or how long until it can be paid.
func _draw_under(canvas: Node2D, id: StringName) -> void:
	var words: String = _map.look_of(id).under
	if not words.is_empty():
		_clear_behind(canvas, id, width_of(words), 1)
		_words(canvas, words, Vector2(0.0, PixelArt.FONT_ASCENT * 2.0), MenuStyle.GREY)


func _draw_level(canvas: Node2D, id: StringName) -> void:
	var most: int = _map.gear.tree.node(id).levels()
	if most > 1:
		var level: String = "%d/%d" % [_map.gear.tree.level(id), most]
		_badge(canvas, level, _colour(id), MenuStyle.DARK)


func _draw_fresh(canvas: Node2D) -> void:
	_badge(canvas, NEW, MenuStyle.DARK, NEW_COLOUR)


## The patch's colour behind `rows` rows of words, so that lines stop before them.
func _clear_behind(canvas: Node2D, id: StringName, wide: float, rows: int) -> void:
	var ground: Color = _map.layout.area_of(_map.gear.tree.node(id)).colour
	var behind: Rect2 = Rect2(-wide / 2.0, 0.0, wide, TreeMap.ROW * rows)
	canvas.draw_rect(behind.grow_side(SIDE_TOP, -4.0), _tinted(ground, PATCH_TINT))


## A small badge with `words` in it.
func _badge(canvas: Node2D, words: String, edge: Color, fill: Color) -> void:
	var box: Vector2 = Vector2(width_of(words) + 4.0 * TreeMap.PIXEL, TreeMap.ROW)
	var rect: Rect2 = Rect2((-box / 2.0).round(), box)
	canvas.draw_rect(rect.grow(TreeMap.PIXEL), edge)
	canvas.draw_rect(rect, fill)
	var baseline: float = PixelArt.FONT_ASCENT * 2.0
	_words(canvas, words, rect.position + Vector2(box.x / 2.0, baseline), MenuStyle.INK)


## The signs of the areas in view, and the box of the node under the mouse in front of them.
func _draw_top() -> void:
	for area: TreeArea in _map.layout.rules.areas:
		var rect: Rect2 = sign_rect(area.id)
		if rect.has_area():
			_sign(area, rect)
	if _map.gear.tree.node(_map.hovered) != null:
		_box.draw(_top, _map.hovered)


## Where an area's sign is (`TreeMap.sign_rect`).
func sign_rect(id: StringName) -> Rect2:
	var patch: Rect2 = _map.patch_of(id)
	var view: Rect2 = Rect2(Vector2.ZERO, _map.size)
	if not patch.intersects(view):
		return Rect2()
	var words: float = width_of(_map.layout.area(id).title, MenuStyle.BIG_SIZE)
	var board: Vector2 = Vector2(SIGN_ICON + words + 3.0 * SIGN_ROOM, SIGN_HEIGHT)
	var at: Vector2 = Vector2(
		patch.get_center().x - board.x / 2.0, patch.position.y + SIGN_FROM_EDGE
	)
	# In view, but never outside its own patch.
	for inside: Rect2 in [view.grow(-SIGN_FROM_EDGE), patch.grow(-SIGN_FROM_EDGE)]:
		at = at.clamp(inside.position, (inside.end - board).max(inside.position))
	return Rect2(at.round(), board)


func _sign(area: TreeArea, rect: Rect2) -> void:
	_top.draw_rect(rect, MenuStyle.DARK)
	_top.draw_rect(rect.grow(-3.0), area.colour)
	_top.draw_rect(rect.grow(-7.0), BOARD)
	var side: float = PixelArt.TREE_ICON * PixelArt.UI_SCALE
	var index: int = PixelArt.TREE_ICON_NAMES.find(String(area.icon))
	var icon_at: Vector2 = rect.position + Vector2(SIGN_ROOM, (rect.size.y - SIGN_ICON) / 2.0)
	if index >= 0:
		_top.draw_texture_rect_region(
			PixelArt.texture(PixelArt.TREE_ICONS),
			Rect2(icon_at.round(), Vector2.ONE * SIGN_ICON),
			Rect2(index * side, 0, side, side)
		)
	var baseline: float = rect.get_center().y + PixelArt.FONT_ASCENT * 1.5 - 1.0
	_top.draw_string(
		_font,
		Vector2(icon_at.x + SIGN_ICON + SIGN_ROOM, baseline).round(),
		area.title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		MenuStyle.BIG_SIZE,
		MenuStyle.INK
	)


## A name in rows no wider than it may be.
func rows_of(title: String) -> PackedStringArray:
	if not _rows.has(title):
		_rows[title] = wrapped(title, TreeMap.NAME_WIDTH)
	return _rows[title]


## `title` in rows no wider than `width`, broken at its spaces.
static func wrapped(title: String, width: float) -> PackedStringArray:
	var rows: PackedStringArray = []
	for word: String in title.split(" ", false):
		var longer: String = word if rows.is_empty() else rows[-1] + " " + word
		if rows.is_empty() or width_of(longer) > width:
			rows.append(word)
		else:
			rows[-1] = longer
	return rows


## How wide `words` are on the screen.
static func width_of(words: String, font_size: int = MenuStyle.TEXT_SIZE) -> float:
	# The font is made of whole pixels: a bigger size is just as much wider.
	if not _widths.has(words):
		_widths[words] = (
			PixelFont
			. font()
			. get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, MenuStyle.TEXT_SIZE)
			. x
		)
	return _widths[words] * font_size / MenuStyle.TEXT_SIZE


## Words centred on `at` (their baseline), on whole screen pixels.
func _words(canvas: Node2D, words: String, at: Vector2, colour: Color) -> void:
	var left: Vector2 = (at - Vector2(width_of(words) / 2.0, 0.0)).round()
	canvas.draw_string(
		_font, left, words, HORIZONTAL_ALIGNMENT_LEFT, -1, MenuStyle.TEXT_SIZE, colour
	)


func _colour(id: StringName) -> Color:
	var each: SkillNode = _map.gear.tree.node(id)
	return START_COLOUR if each.branch == SkillNode.START else _map.layout.area_of(each).colour


## `share` of a colour on the menu's dark ground.
static func _tinted(colour: Color, share: float) -> Color:
	return MenuStyle.DARK.lerp(colour, share)
