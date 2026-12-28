class_name TreeBox
extends RefCounted
## The framed box beside the skill tree node under the mouse (spec 07 §8): its title and level, what it
## does, what it does now and next, the builders, its price and what stops it, and for a milestone
## everything it opens. It never covers its node.

## The width of its text, and its distance from the node and its labels.
const WIDTH: float = 420.0
const GAP: float = 18.0
## Room between the paragraphs.
const SPACING: float = 6.0

var _map: TreeMap
var _font: Font = PixelFont.font()


func _init(map: TreeMap) -> void:
	_map = map


## What a milestone opens: its own words ("Opens bears, carts, the lift and belts"), then the
## nodes of the tree that open with it.
func opens_list(id: StringName) -> PackedStringArray:
	var tree: SkillTree = _map.gear.tree
	var opens: String = tree.node(id).opens
	var lines: PackedStringArray = [opens.left(1).to_upper() + opens.substr(1)]
	var names: PackedStringArray = []
	for other: StringName in tree.opened_by(id):
		names.append(tree.node(other).title)
	if not names.is_empty():
		lines.append("In the tree: " + ", ".join(names))
	return lines


## The paragraphs of a node's box, each a [text, colour].
func paragraphs(id: StringName) -> Array[Array]:
	var tree: SkillTree = _map.gear.tree
	var each: SkillNode = tree.node(id)
	var title: String = each.title
	if each.levels() > 0:
		title += "   level %d of %d" % [tree.level(id), each.levels()]
	var lines: Array[Array] = [[title, MenuStyle.GOLD], [each.hint, MenuStyle.INK]]
	if each.levels() > 0:
		lines.append(["Now: " + NodeText.now(tree, id), MenuStyle.INK])
		lines.append(["Next: " + NodeText.next(tree, id), MenuStyle.INK])
		if tree.level(id) < each.levels():
			lines.append([Upgrades.pays_line(_map.gear.rules.upgrade_pays), MenuStyle.INK])
	if tree.unbuilt(id) > 0:
		var left: int = ceili(tree.seconds_left(id))
		lines.append(["The builders are on it: %d s left" % left, Builder.PINK])
	var price: int = tree.price(id)
	if price >= 0:
		lines.append(_price_line(id, price))
	if each.is_milestone():
		for line: String in opens_list(id):
			lines.append([line, MenuStyle.INK])
	return lines


## The price of the next level and what stops it from being bought, as [text, colour].
func _price_line(id: StringName, price: int) -> Array:
	var tree: SkillTree = _map.gear.tree
	var each: SkillNode = tree.node(id)
	var words: String = "Price: %s diamonds" % Short.number(price)
	if each.era > tree.era():
		words += "  ·  opens in era %d: %s" % [each.era, tree.rules.era_name(each.era)]
	elif not tree.is_open(id):
		var needs: PackedStringArray = []
		for need: StringName in each.needs:
			needs.append(tree.node(need).title)
		words += "  ·  first buy " + " or ".join(needs)
	elif not tree.can_buy(id, _map.money):
		words += "  ·  " + _map.income.wait_text(price - _map.money)
	else:
		return [words, MenuStyle.DIAMOND]
	return [words, MenuStyle.GREY]


## All its text, a paragraph a line.
func text(id: StringName) -> String:
	var texts: PackedStringArray = []
	for paragraph: Array in paragraphs(id):
		texts.append(paragraph[0])
	return "\n".join(texts)


## Where it goes: beside the node, on the right if it fits there, else on the side with more room;
## level with the node, kept inside the map from top to bottom. Its side never reaches over the node.
func rect(id: StringName) -> Rect2:
	var high: float = 0.0
	for paragraph: Array in paragraphs(id):
		high += _height(paragraph[0]) + SPACING
	var box: Vector2 = Vector2(WIDTH, high - SPACING) + MenuStyle.ROOM * 2.0
	var node: Rect2 = _map.node_rect(id)
	var left: float = ceilf(node.end.x + GAP)
	var right_of_left: float = floorf(node.position.x - GAP)
	if left + box.x > _map.size.x and right_of_left > _map.size.x - left:
		left = right_of_left - box.x
	var lowest: float = maxf(_map.size.y - box.y, 0.0)
	var top: float = clampf(_map.spot_of(id).y - box.y / 2.0, 0.0, lowest)
	return Rect2(Vector2(left, roundf(top)), box)


func draw(canvas: CanvasItem, id: StringName) -> void:
	var frame: Rect2 = rect(id)
	canvas.draw_style_box(MenuStyle.frame(&"panel"), frame)
	var y: float = frame.position.y + MenuStyle.ROOM.y
	for paragraph: Array in paragraphs(id):
		var words: String = paragraph[0]
		canvas.draw_multiline_string(
			_font,
			Vector2(frame.position.x + MenuStyle.ROOM.x, y + PixelArt.FONT_ASCENT * 2.0).round(),
			words,
			HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH,
			MenuStyle.TEXT_SIZE,
			-1,
			paragraph[1]
		)
		y += _height(words) + SPACING


## How high `words` are, wrapped to the box's width.
func _height(words: String) -> float:
	return (
		_font
		. get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, MenuStyle.TEXT_SIZE)
		. y
	)
