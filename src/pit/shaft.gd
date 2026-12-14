class_name Shaft
extends Node2D
## Draws the quarry's machinery (spec 06 §4, §5): the shaft dug into the hard ground in front of the
## pit, its headframe, the ladders in it (growing rung by rung while the builders put one up), a
## plank landing at every level and the walkway out to that level's face, on a floor of packed junk
## (spec 07 §8) and posts down to the junk below. Raccoons walk on the planks. Left of the ladders
## hang the lifts, each in its own well under its frame, with a ledge at every stop, its rope, its
## platform and a sign of how full it is. The things waiting at the lift stops and riding the
## platforms are its children. Everything in art pixels from `tools/art/pit.js`.

## The walkway's planks start this far below a level's floor line (the crew walks a little below
## it, `Main.GREMLIN_DEPTH`).
const PLANK_BELOW: float = 4.0
## A post every this many columns, under a walkway that has air below it.
const POST_EVERY: int = 3
## From far away there are fewer posts: at most this many across the view.
const POSTS_IN_VIEW: int = 160
## The inside of the shaft: a little lighter than the deep ground around it, so that it reads as
## a hole lined with timber.
const HOLE: Color = Color("#262b44")
## The ladders reach this far above the ground, to step off at the top.
const LADDER_ABOVE: float = 24.0
## The rope and the sign's letters.
const ROPE: Color = Color("#181425")
const SIGN: Color = Color("#fee761")
## How many things of a pile at a lift stop are drawn (the rest lie under them; a sign counts them),
## and how they are heaped: so many side by side, each this far apart.
const PILE_SHOWN: int = 12
const PILE_ROW: int = 4
const PILE_STEP: Vector2 = Vector2(14.0, -12.0)
## Things on a platform lie in rows of this many, this far apart.
const LOAD_ROW: int = 8
const LOAD_STEP: Vector2 = Vector2(16.0, -12.0)
## Only so many of a load are drawn, as many as fit under the sign that counts them all.
const LOAD_SHOWN: int = 56
## Without a belt home the lifts tip out until this many times `PitRules.waiting_most` lie at the top.
const TOP_PILES: int = 3

var pit: Pit
var lifts: Lifts
var grid: MountainGrid
## What the lifts bring up rides home on a home belt once one runs (spec 06 §5).
var belts: Belts
## Where what the lifts bring up is tipped out; nothing is tipped out without it.
var debris: Debris
## The part of the world in view: only that much is drawn.
var view: Rect2 = Rect2(0, 0, 1920, 1080)
## Per level, from where to where (world x) its floor was drawn last time; for the tests.
var _floors: Dictionary[int, Vector2] = {}
## How many things each lift had on board when last looked.
var _loads: Dictionary[Lift, int] = {}
## How many columns from the shaft on were dug out below the ground when last looked.
var _dug: int = 0


func _init(new_pit: Pit, new_lifts: Lifts, new_grid: MountainGrid) -> void:
	pit = new_pit
	lifts = new_lifts
	grid = new_grid
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## True once there is a shaft: a level below the ground is open or being dug.
func is_dug() -> bool:
	return pit.levels() > 1 or pit.digging() >= 0.0


## Where the walkway of a level runs (world x): from the shaft's far wall to the level's face.
## Level 0's runs over the part of the pit dug out below the ground, if any.
func walkway(level: int) -> Vector2:
	var row: int = pit.level_row(level)
	var face: int = grid.face(row)
	var to: float = grid.rules.face_x + face * grid.rules.cell
	if level == 0:
		# From where it was last time: late in the game more than a thousand columns are dug out.
		_dug = mini(_dug, face)
		while _dug > 0 and grid.height(_dug - 1) >= 0:
			_dug -= 1
		while _dug < face and grid.height(_dug) < 0:
			_dug += 1
		to = grid.rules.face_x + _dug * grid.rules.cell
	return Vector2(pit.shaft_left(), maxf(to, pit.shaft_right()))


## How long each ladder shows (from the top down), oldest first, in world units.
func ladder_lengths() -> PackedFloat32Array:
	var full: float = pit.shaft_y() - pit.level_y(0) + LADDER_ABOVE
	var lengths: PackedFloat32Array = []
	for ladder: Pit.Ladder in pit.ladders:
		lengths.append(full * ladder.share)
	return lengths


func _process(_delta: float) -> void:
	_tip_out()
	_place_things()
	queue_redraw()


## What the lifts brought up goes on the home belt; without one it is tipped out onto the ground
## left of their wells, for the haulers up there to take home. It never lands on anyone's head.
func _tip_out() -> void:
	if debris == null:
		return
	if belts != null and belts.home_running():
		lifts.top_full = belts.home_full
		var things: Array = []
		for each: Array in lifts.take_unloaded():
			things.append(each[0])
		belts.drop_home(things)
		return
	lifts.top_full = debris.loose_on(0) >= TOP_PILES * pit.rules.waiting_most
	for each: Array in lifts.take_unloaded():
		var node: MeshInstance2D = each[0]
		_set_aside(node)
		node.remove_meta(Conveyors.ASIDE)
		node.visible = true
		node.position = Vector2(lifts.middle(each[1]), pit.level_y(0) - 20.0)
		node.set_meta(Bonks.SPENT, true)
		node.set_meta(Debris.LIFTED, true)
		debris.throw(node, lifts.left(each[1]) - randf_range(20.0, 140.0))


## How deep a lift's well shows, in world y: down to its deepest stop, and further while the builders
## put up the next one; while they put up the lift, as far as they got.
func lift_bottom(lift: Lift) -> float:
	var top: float = pit.level_y(0)
	if lift.build != Pit.Build.UP:
		return top + (pit.shaft_y() - top) * lift.share
	return pit.depths.y_of(maxi(lift.stops - 1, 0) + lift.stop_share)


## Where the thing at `index` of the pile at a level's lift stop lies.
func pile_spot(level: int, index: int) -> Vector2:
	var at: Vector2 = Vector2(lifts.drop_x() - 6.0, pit.level_y(level) + PLANK_BELOW - 8.0)
	return at + Vector2(index % PILE_ROW, floori(float(index) / PILE_ROW)) * PILE_STEP


## Where the thing at `index` of a lift's load lies on its platform.
func load_spot(lift: Lift, index: int) -> Vector2:
	var at: Vector2 = Vector2(lifts.left(lift.spot) + 24.0, lifts.floor_y(lift) + PLANK_BELOW - 8.0)
	return at + Vector2(index % LOAD_ROW, floori(float(index) / LOAD_ROW)) * LOAD_STEP


## The text of a lift's sign: what it carries and how much fits (spec 06 §5: the limit you can see).
func lift_sign(lift: Lift) -> String:
	return "%d/%d" % [lift.load.size(), lifts.load_limit()]


## Keeps the things at the lift stops and on the platforms where they lie; only the top of a pile or
## load is drawn, the rest wait outside the scene (every node in it costs on every frame, even hidden).
func _place_things() -> void:
	for level: int in lifts.piles:
		var pile: Array = lifts.piles[level]
		# New things lie at the end: the rest of a full pile is held already.
		for i: int in range(pile.size() - 1, -1, -1):
			var node: Node2D = pile[i]
			if node.get_parent() == self or node.has_meta(Conveyors.ASIDE):
				break
			_set_aside(node)
		for i: int in mini(pile.size(), PILE_SHOWN):
			_hold(pile[i], pile_spot(level, i))
	for lift: Lift in lifts.all:
		if _loads.get(lift, 0) != lift.load.size():
			_loads[lift] = lift.load.size()
			for i: int in range(LOAD_SHOWN, lift.load.size()):
				_set_aside(lift.load[i])
		for i: int in mini(lift.load.size(), LOAD_SHOWN):
			_hold(lift.load[i], load_spot(lift, i))


## Draws a thing at `at`, taken over from whoever drew it (a hauler's paws, a pile).
func _hold(node: Node2D, at: Vector2) -> void:
	if node.get_parent() != self:
		_set_aside(node)
		node.remove_meta(Conveyors.ASIDE)
		node.scale = Vector2.ONE * Debris.LYING_SCALE
		node.visible = true
		add_child(node)
	node.position = at


## Takes a thing out of the scene (`Conveyors.ASIDE`).
func _set_aside(node: Node2D) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.set_meta(Conveyors.ASIDE, true)


## What waits outside the scene is freed with the shaft.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or lifts == null:
		return
	var all: Array = lifts.piles.values()
	for lift: Lift in lifts.all:
		all.append(lift.load)
	for things: Array in all:
		for node: Variant in things:
			if is_instance_valid(node) and node is Node and (node as Node).get_parent() == null:
				(node as Node).free()


func _draw() -> void:
	_floors.clear()
	if not is_dug():
		return
	# In art pixels, so that the tiles' pixels line up with everything else.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PixelArt.ART)
	var top: float = pit.level_y(0)
	var left: float = pit.shaft_left()
	var width: float = pit.shaft_right() - left
	var depth: float = pit.shaft_y() - top + 16.0
	_rect_at(Rect2(left, top - 16.0, width, depth), HOLE)
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	var post_width: float = PixelArt.POST_TILE.x * PixelArt.ART
	for x: float in [left, left + width - post_width]:
		_tile(post, Rect2(x, top - 16.0, post_width, depth))
	for level: int in pit.levels():
		_draw_walkway(level)
	var lengths: PackedFloat32Array = ladder_lengths()
	var rung: Texture2D = PixelArt.texture(PixelArt.LADDER)
	for i: int in pit.ladders.size():
		var x: float = pit.spot_x(pit.ladders[i].spot) - PixelArt.LADDER_TILE.x * PixelArt.ART / 2.0
		var area: Rect2 = Rect2(
			x, top - LADDER_ABOVE, PixelArt.LADDER_TILE.x * PixelArt.ART, lengths[i]
		)
		_tile(rung, area)
	for lift: Lift in lifts.all:
		_draw_lift(lift)
	var frame: Texture2D = PixelArt.texture(PixelArt.HEADFRAME)
	var size: Vector2 = Vector2(PixelArt.HEADFRAME_CELL) * PixelArt.ART
	var corner: Vector2 = Vector2(left + width / 2.0 - size.x / 2.0, top + PLANK_BELOW - size.y)
	draw_texture(frame, _snap(corner) / PixelArt.ART)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_signs()


## A lift: its well, a ledge at every stop, the deck over the well at the top, the frame, the rope
## and the platform (once it stands).
func _draw_lift(lift: Lift) -> void:
	var top: float = pit.level_y(0)
	var left: float = lifts.left(lift.spot)
	var width: float = pit.rules.lift_width
	var depth: float = lift_bottom(lift) - top + 16.0
	_rect_at(Rect2(left, top - 16.0, width, depth + 16.0), HOLE)
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	var post_width: float = PixelArt.POST_TILE.x * PixelArt.ART
	_tile(post, Rect2(left, top - 16.0, post_width, depth + 16.0))
	var planks: Texture2D = PixelArt.texture(PixelArt.PLANKS)
	var plank: Vector2 = Vector2(PixelArt.PLANKS_TILE) * PixelArt.ART
	for level: int in range(1, lift.stops):
		var y: float = pit.level_y(level) + PLANK_BELOW
		_tile(planks, Rect2(left, y, plank.x, plank.y))
		_tile(planks, Rect2(left + width - plank.x, y, plank.x, plank.y))
	_tile(planks, Rect2(left, top + PLANK_BELOW, width, plank.y))
	if lift.share < 0.5:
		return
	var frame_size: Vector2 = Vector2(PixelArt.LIFT_FRAME_CELL) * PixelArt.ART
	var middle: float = lifts.middle(lift.spot)
	var frame_at: Vector2 = Vector2(middle - frame_size.x / 2.0, top + PLANK_BELOW - frame_size.y)
	draw_texture(PixelArt.texture(PixelArt.LIFT_FRAME), _snap(frame_at) / PixelArt.ART)
	if lift.build != Pit.Build.UP:
		return
	var platform: Vector2 = Vector2(
		left, lifts.floor_y(lift) + PLANK_BELOW - PixelArt.LIFT_FLOOR * PixelArt.ART
	)
	# The rope runs from the pulley (the middle of the frame's wheel) down to the hook.
	var pulley: float = frame_at.y + 6.0 * PixelArt.ART
	_rect_at(Rect2(middle, pulley, PixelArt.ART, platform.y - pulley), ROPE)
	draw_texture(PixelArt.texture(PixelArt.LIFT), _snap(platform) / PixelArt.ART)


## The signs in pixel letters: how full each platform is, and how many things wait at a stop under
## the ones drawn.
func _draw_signs() -> void:
	var font: Font = PixelFont.font()
	var size: int = PixelFont.size(int(PixelArt.ART))
	for lift: Lift in lifts.all:
		if lift.build != Pit.Build.UP:
			continue
		var top: float = lifts.floor_y(lift) + PLANK_BELOW - PixelArt.LIFT_FLOOR * PixelArt.ART
		var at: Vector2 = Vector2(lifts.left(lift.spot) + 2.0 * PixelArt.ART, top - PixelArt.ART)
		draw_string(font, _snap(at), lift_sign(lift), HORIZONTAL_ALIGNMENT_LEFT, -1, size, SIGN)
	for level: int in lifts.piles:
		var hidden: int = lifts.waiting_at(level) - PILE_SHOWN
		if hidden > 0:
			var at: Vector2 = pile_spot(level, PILE_SHOWN) + Vector2(0.0, -8.0)
			draw_string(font, _snap(at), "+%d" % hidden, HORIZONTAL_ALIGNMENT_LEFT, -1, size, SIGN)


## From where to where (world x) the floor of `level` was drawn last time, or an empty span when
## it was not drawn (out of view, or no shaft yet).
func floor_drawn(level: int) -> Vector2:
	return _floors.get(level, Vector2.ZERO)


## The planks of a level from the shaft's far wall to its face, the packed junk under them, and
## posts down to the junk where there is air below.
func _draw_walkway(level: int) -> void:
	var span: Vector2 = walkway(level)
	var y: float = pit.level_y(level) + PLANK_BELOW
	var from: float = maxf(span.x, view.position.x - grid.rules.cell)
	var to: float = minf(span.y, view.end.x + grid.rules.cell)
	if to <= from or y > view.end.y + 40.0 or y < view.position.y - 40.0 - pit.spacing(level + 1):
		return
	var planks: Texture2D = PixelArt.texture(PixelArt.PLANKS)
	_tile(planks, Rect2(from, y, to - from, PixelArt.PLANKS_TILE.y * PixelArt.ART))
	var packed: float = y + PixelArt.PLANKS_TILE.y * PixelArt.ART
	var floor_tile: Texture2D = PixelArt.texture(PixelArt.FLOOR)
	_tile(floor_tile, Rect2(from, packed, to - from, PixelArt.FLOOR_TILE.y * PixelArt.ART))
	_floors[level] = Vector2(from, to)
	var post: Texture2D = PixelArt.texture(PixelArt.POST)
	# The floor's ragged bottom row hangs down; the posts start just above it.
	var below: float = packed + (PixelArt.FLOOR_TILE.y - 1) * PixelArt.ART
	var first: int = maxi(0, floori((from - grid.rules.face_x) / grid.rules.cell))
	var last: int = floori((to - grid.rules.face_x) / grid.rules.cell)
	var every: int = post_every()
	for column: int in range(first - first % every, last, every):
		var surface: float = grid.rules.ground_y - grid.height(column) * grid.rules.cell
		if surface <= below:
			continue
		var x: float = grid.rules.face_x + (column + 0.5) * grid.rules.cell
		x -= PixelArt.POST_TILE.x * PixelArt.ART / 2.0
		_tile(post, Rect2(x, below, PixelArt.POST_TILE.x * PixelArt.ART, surface - below))


## Every how many columns a post stands in the view of now (`POSTS_IN_VIEW`).
func post_every() -> int:
	var columns: float = view.size.x / grid.rules.cell
	return POST_EVERY * maxi(1, ceili(columns / POST_EVERY / POSTS_IN_VIEW))


## A repeating tile over a world rectangle, on whole art pixels.
func _tile(texture: Texture2D, area: Rect2) -> void:
	var corner: Vector2 = _snap(area.position)
	var end: Vector2 = _snap(area.end)
	if end.x <= corner.x or end.y <= corner.y:
		return
	draw_texture_rect(texture, _in_art(Rect2(corner, end - corner)), true)


func _rect_at(area: Rect2, colour: Color) -> void:
	var corner: Vector2 = _snap(area.position)
	draw_rect(_in_art(Rect2(corner, _snap(area.end) - corner)), colour)


## A world rectangle in art pixels (what is drawn is scaled up by `PixelArt.ART`).
static func _in_art(area: Rect2) -> Rect2:
	return Rect2(area.position / PixelArt.ART, area.size / PixelArt.ART)


static func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * PixelArt.ART)
