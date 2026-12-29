class_name BeltSigns
extends Node2D
## The signs of the belts and the junk pipe (spec 08b §6). At each belt's start stands one small board:
## an arrow, or a "!" when the belt is too short for its face and longer belts can be bought now.
## Pointing at the belt's start shows one bigger board with everything about it, in front of the crew:
## what it carries a second, how many things wait, how much further the face is. One board at a time,
## never over another depth. Pointing at the junk pipe's top shows the pipe's. When a machine grew by
## itself a board says so above it and rises.
## All boards are wood with pixel letters.

## On the small board.
const RUNS: String = "<"
const SHORT_OF: String = "!"
## How much further the face is, on the belt's board and on its card.
const TOO_SHORT: String = "The face is %s further on"
const WAITING: String = "%s waiting"
## What is up and what will help, below `TOO_SHORT`.
const CARRIED: String = "The crew carries it to the belt"
const BUY_LONGER: String = "Longer belts: Machines > Depth belts"
const LATER: String = "Longer belts come in era %d: %s"
const DEPTH_BELTS: StringName = &"depth_belts"
## At every near zoom stop each pixel of the letters is at least this many screen pixels (bigger letters
## further out), as on the menus.
const SCREEN_PIXELS: float = 2.0
## The small board's bottom is this many art pixels above the belt's topmost lane; the big one stands
## this far above the small one, and stays this far under the walkway of the depth above.
const RISE: float = 8.0
const APART: float = 2.0
## Pointing so far left and right of a belt's start (world pixels, and at least screen pixels) means it.
const POINT_REACH: float = 70.0
const POINT_SCREEN: float = 26.0
## Pointing this close to the middle of the junk pipe's top means the pipe.
const PIPE_REACH: float = 28.0
## Seen from further away than this (view pixels per art pixel) there are no boards: they would cover
## the depths around them.
const NEAR: float = 0.9
## Room around the letters on a board, in font pixels.
const ROOM: Vector2 = Vector2(3.0, 2.0)
## Yellow letters with a dark shadow, so that they read bold, on wood with a darker edge.
const LETTERS: Color = Color("#fee761")
const WARNING: Color = Color("#ffffff")
const WARNING_BOARD: Color = Color("#e43b44")
const BOARD: Color = Color("#b86f50")
const EDGE: Color = Color("#733e39")
const SHADOW: Color = Color("#181425")
## In front of everyone in the world.
const FRONT_Z: int = 10
## The board of a machine that grew by itself rises this many world pixels a second for so long.
const GROWN_WORDS: Dictionary[StringName, String] = {
	Growth.LANE: "+1 lane",
	Growth.BELT: "+1 belt",
	Growth.PLATFORM: "Bigger platform",
	Growth.PUMP: "Stronger pump",
}
const GROWN_SECONDS: float = 3.0
const GROWN_RISE: float = 20.0

var conveyors: Conveyors
var belts: Belts
## What the mouse points at (world); INF: nothing, or the fist is at work.
var pointer: Vector2 = Vector2.INF

## The boards of what grew, [words, where their bottom middle started (world), seconds shown] each.
var _grown: Array[Array] = []
## Draws what must never be hidden by the crew.
var _front: Node2D = Node2D.new()


func _init(new_conveyors: Conveyors) -> void:
	conveyors = new_conveyors
	belts = conveyors.belts
	belts.pit.growth.grown.connect(_on_grown)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_front.z_as_relative = false
	_front.z_index = FRONT_Z
	_front.draw.connect(_draw_front)
	add_child(_front)


func _process(delta: float) -> void:
	for board: Array in _grown:
		board[2] += delta
	_grown = _grown.filter(func(board: Array) -> bool: return board[2] < GROWN_SECONDS)
	queue_redraw()
	_front.queue_redraw()


## How many things a second a belt carries (spec 06 §5: the limit you can see).
func belt_sign() -> String:
	var rate: float = snappedf(belts.per_second(), 0.1)
	return ("%d/s" % roundi(rate)) if rate == roundf(rate) else ("%.1f/s" % rate)


## How many things wait at the start of `belt`; "" when none do.
func waiting_sign(belt: Belt) -> String:
	var waiting: int = belts.pile_of(belt).size()
	return "" if waiting == 0 else WAITING % Short.number(waiting)


## How much further the face is than `belt` reaches; "" when it reaches it.
func short_sign(belt: Belt) -> String:
	if belt.home or belt.extending:
		return ""
	return short_text(belts.short_by(belt.level))


## "The face is 800 further on"; "" when nothing is missing.
static func short_text(missing: float) -> String:
	return "" if missing <= 0.0 else TOO_SHORT % Short.number(roundi(missing))


## What helps with a belt that is too short, said calmly in one line: where to buy longer belts, from
## which era on, or else that the crew carries the rest anyway.
func help_line() -> String:
	var gear: Upgrades = belts.pit.gear
	var next: MachineStep = gear.machines.next_step(DEPTH_BELTS)
	if can_lengthen():
		return BUY_LONGER
	if next != null and next.era > gear.tree.era():
		return LATER % [next.era, gear.tree.rules.era_name(next.era)]
	return CARRIED


## A longer depth belt can be bought in this era.
func can_lengthen() -> bool:
	return belts.pit.gear.machines.is_open(DEPTH_BELTS)


## How many things a second the junk pipe sucks up.
func pipe_sign() -> String:
	return "%d/s" % roundi(belts.pipe_rate())


## What is on the small board of `belt`.
func small_sign(belt: Belt) -> String:
	return SHORT_OF if can_lengthen() and not short_sign(belt).is_empty() else RUNS


## Everything about `belt`, a line each.
func details(belt: Belt) -> String:
	var lines: Array[String] = [belt_sign(), waiting_sign(belt), short_sign(belt)]
	if not short_sign(belt).is_empty():
		lines.append(help_line())
	return "\n".join(lines.filter(func(line: String) -> bool: return not line.is_empty()))


## The belts that show a sign (none from far away): one for the home belts (the highest that runs,
## as they share their pile), one per belt along a level.
func signed_belts() -> Array[Belt]:
	var by_key: Dictionary[int, Belt] = {}
	if conveyors.art_on_screen < NEAR:
		return []
	for belt: Belt in belts.all:
		if not belt.is_running():
			continue
		var key: int = -1 if belt.home else belt.level
		if not by_key.has(key) or conveyors.band_y(belt) < conveyors.band_y(by_key[key]):
			by_key[key] = belt
	var result: Array[Belt] = []
	result.assign(by_key.values())
	return result


## The belt whose start the mouse points at, or null.
func pointed_belt() -> Belt:
	if not pointer.is_finite():
		return null
	var reach: float = maxf(POINT_REACH, POINT_SCREEN * PixelArt.ART / conveyors.art_on_screen)
	var best: Belt = null
	for belt: Belt in signed_belts():
		var top: float = small_rect(belt).position.y
		if pointer.y < top or pointer.y > conveyors.floor_y(belt):
			continue
		var off: float = absf(pointer.x - belt.right)
		if off <= reach and (best == null or off < absf(pointer.x - best.right)):
			best = belt
	return best


## True when the mouse points at the junk pipe where it bends over to the belts home.
func points_at_pipe() -> bool:
	var path: PackedVector2Array = belts.pipe_path()
	if path.is_empty() or not pointer.is_finite() or conveyors.art_on_screen < NEAR:
		return false
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(pointer, path[2], path[3])
	return near.distance_to(pointer) <= PIPE_REACH


## The boards that stand in the world right now, small and big (not those that rise for a moment).
func boards() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for belt: Belt in signed_belts():
		found.append(small_rect(belt))
	var pointed: Belt = pointed_belt()
	if pointed != null:
		found.append(details_rect(pointed))
	elif points_at_pipe():
		found.append(pipe_rect())
	return found


## The words on the boards of what grew that show now.
func grown_boards() -> Array[String]:
	var words: Array[String] = []
	for board: Array in _grown:
		words.append(board[0])
	return words


## How many art pixels each pixel of the letters is at the zoom of now.
func sign_scale() -> int:
	return maxi(1, ceili(SCREEN_PIXELS / maxf(conveyors.art_on_screen, 0.001) - 0.001))


## Where the small board of `belt` stands (world): above its start.
func small_rect(belt: Belt) -> Rect2:
	var lanes: float = Conveyors.LANE_RISE * (belts.lanes() - 1)
	var bottom: float = conveyors.band_y(belt) - (lanes + RISE) * PixelArt.ART
	return _board_rect(small_sign(belt), belt.right, bottom)


## Where the board with everything about `belt` stands (world): above the small one, lower where the
## depth above would be in the way, and inside the view.
func details_rect(belt: Belt) -> Rect2:
	var bottom: float = small_rect(belt).position.y - APART * PixelArt.ART
	var board: Rect2 = _board_rect(details(belt), belt.right, bottom)
	if belt.level > 0:
		board.position.y = maxf(board.position.y, ceiling(belt.level))
		# Beside the small board where there is no room above it.
		if board.intersects(small_rect(belt)):
			board.position.x = small_rect(belt).position.x - board.size.x - APART * PixelArt.ART
	return _in_view(board)


## How high a board of `level` may reach (world y): just under the walkway of the depth above.
func ceiling(level: int) -> float:
	var walkway: float = belts.pit.level_y(level - 1) + Shaft.PLANK_BELOW
	return _snap(Vector2(0.0, walkway + (PixelArt.GRATE_TILE.y + APART) * PixelArt.ART)).y


## Where the junk pipe's board hangs (world): on the pipe where it bends over, above the top.
func pipe_rect() -> Rect2:
	var bend: Vector2 = belts.pipe_path()[2]
	return _board_rect(pipe_sign(), bend.x, bend.y - PixelArt.PIPE_TILE.x * PixelArt.ART)


## Where the board of what grew starts (world, its bottom middle): above the signs of the belts home,
## over the lift wells, or over the pipe.
func grown_at(kind: StringName) -> Vector2:
	var apart: float = 4.0 * APART * PixelArt.ART
	if kind == Growth.PUMP and not belts.pipe_path().is_empty():
		return Vector2(pipe_rect().get_center().x, pipe_rect().position.y - apart)
	var ground: float = belts.pit.level_y(0)
	if kind == Growth.PLATFORM or kind == Growth.PUMP:
		var frame: float = PixelArt.LIFT_FRAME_CELL.y * PixelArt.ART
		return Vector2(belts.lifts.middle(0), ground - frame - apart)
	var top: float = ground - 60.0 * PixelArt.ART
	for belt: Belt in signed_belts():
		if belt.home:
			top = minf(top, details_rect(belt).position.y - apart)
	return Vector2(belts.home_x(), top)


func _on_grown(kind: StringName) -> void:
	_grown.append([GROWN_WORDS.get(kind, ""), grown_at(kind), 0.0])


## A board around `text`, its middle at `middle`, its bottom at `bottom` (world).
func _board_rect(text: String, middle: float, bottom: float) -> Rect2:
	var pixel: float = sign_scale() * PixelArt.ART
	var font_size: int = PixelFont.size(sign_scale() * int(PixelArt.ART))
	var words: Vector2 = Vector2.ZERO
	for line: String in text.split("\n"):
		var size: Vector2 = PixelFont.font().get_string_size(
			line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
		)
		words = Vector2(maxf(words.x, size.x), words.y + size.y)
	var board: Vector2 = _snap(words + 2.0 * ROOM * pixel)
	return Rect2(_snap(Vector2(middle - board.x / 2.0, bottom - board.y)), board)


## The same board moved sideways into the view.
func _in_view(board: Rect2) -> Rect2:
	var edge: float = 4.0 * PixelArt.ART
	var left: float = conveyors.view.position.x + edge
	var right: float = conveyors.view.end.x - edge - board.size.x
	if right > left:
		board.position.x = _snap(Vector2(clampf(board.position.x, left, right), 0.0)).x
	return board


## The small boards stand behind the crew.
func _draw() -> void:
	for belt: Belt in signed_belts():
		var board: Rect2 = small_rect(belt)
		if not conveyors.view.grow(200.0).intersects(board):
			continue
		var wide: float = PixelArt.POST_TILE.x * PixelArt.ART
		var foot: float = conveyors.band_y(belt) - board.end.y
		var post: Rect2 = Rect2(board.get_center().x - wide / 2.0, board.end.y, wide, foot)
		draw_texture_rect(
			PixelArt.texture(PixelArt.POST), Rect2(_snap(post.position), post.size), false
		)
		var short: bool = small_sign(belt) == SHORT_OF
		_draw_board(self, board, small_sign(belt), short)


func _draw_front() -> void:
	var belt: Belt = pointed_belt()
	if belt != null:
		_draw_board(_front, details_rect(belt), details(belt))
	elif points_at_pipe():
		_draw_board(_front, pipe_rect(), pipe_sign())
	for board: Array in _grown:
		var start: Vector2 = board[1]
		var rect: Rect2 = _board_rect(board[0], start.x, start.y - board[2] * GROWN_RISE)
		_draw_board(_front, rect, board[0])


## A board of wood (red: a warning) with the lines of `text` on it in bold pixel letters.
func _draw_board(canvas: CanvasItem, board: Rect2, text: String, warning: bool = false) -> void:
	var font: Font = PixelFont.font()
	var pixel: float = sign_scale() * PixelArt.ART
	var size: int = PixelFont.size(sign_scale() * int(PixelArt.ART))
	canvas.draw_rect(board, EDGE)
	canvas.draw_rect(board.grow(-PixelArt.ART), WARNING_BOARD if warning else BOARD)
	var at: Vector2 = board.position + ROOM * pixel + Vector2(0.0, font.get_ascent(size))
	for line: String in text.split("\n"):
		for shadow: bool in [true, false]:
			var spot: Vector2 = _snap(at + Vector2.ONE * (pixel if shadow else 0.0))
			var colour: Color = SHADOW if shadow else (WARNING if warning else LETTERS)
			canvas.draw_string(font, spot, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
		at.y += font.get_height(size)


static func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * PixelArt.ART)
