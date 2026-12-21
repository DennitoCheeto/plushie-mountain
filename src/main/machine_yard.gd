class_name MachineYard
extends RefCounted
## The machines in the yard (spec 08 §5): levels them up from the Machines menu, says when the shaft
## reaches a new depth, and opens a machine's card when it is clicked.

## Shown when the shaft reaches a new depth of the pit.
const DEPTH_NOTE: String = "Depth %d is open! The crew spreads out over the quarry."
const BOTTOM_NOTE: String = "Depth %d is open: the very bottom of the pit!"
## A card's line about what grew by itself (spec 08b §4).
const GROWN: String = "Grown by itself: %s"
## A click this close to the middle of the junk pipe hits it, and this far above and below the band
## of a belt, in world pixels.
const PIPE_REACH: float = 28.0
const BELT_REACH: float = 30.0
## The builders laying the road (spec 08b §7) work on this much of it behind where they have got to.
const ROAD_SITE: float = 120.0
## The card of the machines the pit is made of.
const LIFT: StringName = &"lift"
const BELT: StringName = &"belt"
const DEPTH_BELTS: StringName = &"depth_belts"
const PIPE: StringName = &"pipe"

var _main: Main


func _init(main: Main) -> void:
	_main = main
	main.menus.machine_chosen.connect(level_up)
	main.menus.machines_page.note_of = note_of
	main.upgrades.machines.finished.connect(_on_finished)


## What the card of a machine says about the yard right now: what the builders added by themselves
## (spec 08b §4), and the belts along the depths say how much further the face is than they reach.
func note_of(id: StringName) -> String:
	var lines: Array[String] = [grown_note(id)]
	if id == DEPTH_BELTS:
		lines.append(BeltSigns.short_text(_main.belts.most_short))
	return "\n".join(lines.filter(func(line: String) -> bool: return not line.is_empty()))


## What the builders added to a machine by themselves, in a few words; "" while nothing grew.
func grown_note(id: StringName) -> String:
	var growth: Growth = _main.pit.growth
	var words: Array[String] = []
	match id:
		BELT:
			words = [_more(growth.of(Growth.LANE), "lane"), _more(growth.of(Growth.BELT), "belt")]
		DEPTH_BELTS:
			words = [_more(growth.of(Growth.LANE), "lane")]
		LIFT:
			if growth.of(Growth.PLATFORM) > 0:
				words = ["a platform for %s" % Short.number(_main.lifts.load_limit())]
		PIPE:
			if growth.of(Growth.PUMP) > 0:
				words = ["a pump for %s/s" % Short.number(roundi(_main.belts.pipe_rate()))]
	words = words.filter(func(each: String) -> bool: return not each.is_empty())
	return "" if words.is_empty() else GROWN % " and ".join(words)


## "2 more lanes", "1 more belt"; "" for none.
static func _more(count: int, what: String) -> String:
	if count <= 0:
		return ""
	return "%d more %s%s" % [count, what, "" if count == 1 else "s"]


## Buys the next level of a machine if the diamonds are there.
func level_up(id: StringName) -> bool:
	if not _main.upgrades.machines.level_up(id, _main.stock):
		return false
	_main.sounds.bump(ThingKind.Stuff.METAL, 0.8)
	_main._show_counts()
	return true


## Spec 08b §7 (A9): shows how far the builders have laid the road, and tells the raccoons where it is.
func lay_road() -> void:
	_main.backdrop.lay_road(road_laid())
	Gremlin.road = Vector2(_main.backdrop.road_from, _main.backdrop.road_to())


## How much of the paved road's next level the builders have laid (0..1, spec 08b §7); below 0 while
## they lay none.
func road_laid() -> float:
	var going: Array[float] = _main.upgrades.tree.progress(&"paved_road")
	return -1.0 if going.is_empty() else going[0]


## Where the builders have work: x where each site starts, how wide it is, and how high it stands (an
## upper level of a stack at the base), in the world.
func build_sites() -> Array[Vector3]:
	var pit: Pit = _main.pit
	var lifts: Lifts = _main.lifts
	var sites: Array[Vector3] = _main.camp.build_spans()
	if pit.needs_builders() or lifts.needs_builders():
		# The shaft and the lift wells beside it.
		var left: float = lifts.left(lifts.all.size() - 1)
		sites.append(Vector3(left, pit.shaft_right() - left, 0.0))
	for span: Vector2 in _main.belts.sites():
		sites.append(Vector3(span.x, span.y, 0.0))
	var laid: float = road_laid()
	if laid >= 0.0:
		# Spec 08b §7 (A9): they lay the road, where they have got to.
		var front: float = _main.backdrop.laid_to(laid)
		sites.append(Vector3(front - ROAD_SITE, ROAD_SITE, 0.0))
	return sites


## The shaft reached a new depth: the crew spreads out at once.
func _on_finished(id: StringName) -> void:
	if id == Pit.SHAFT:
		var pit: Pit = _main.pit
		_main.mountain.grid.shaft_bottom = pit.shaft_bottom()
		var note: String = BOTTOM_NOTE if pit.depths.is_bottom(pit.levels() - 1) else DEPTH_NOTE
		_main._show_note(note % (pit.levels() - 1), Main.ERA_NOTE_AT, Main.ERA_NOTE_SECONDS)
		_main.sounds.cheer(Sounds.DONE)
		_main.spread_left = 0.0
	_main._show_counts()


## A click at this world point: opens the card of the machine there. False when there is none, or when
## the fist can take something there: digging always comes first.
func click(point: Vector2) -> bool:
	var id: StringName = machine_at(point)
	if id == &"" or _main.mountain.aim(point, _main.hands.radius()) != Mountain.NONE:
		return false
	_main.menus.show_machine(id)
	return true


## The machine at this world point, what is drawn in front first; &"" for none.
func machine_at(point: Vector2) -> StringName:
	var vehicle: StringName = _vehicle_at(point)
	if vehicle != &"":
		return vehicle
	var path: PackedVector2Array = _main.belts.pipe_path()
	for i: int in range(1, path.size()):
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(point, path[i - 1], path[i])
		if near.distance_to(point) <= PIPE_REACH:
			return PIPE
	for belt: Belt in _main.belts.all:
		var off: float = absf(point.y - _main.conveyors.band_y(belt))
		if point.x >= belt.left and point.x <= belt.right and off <= BELT_REACH:
			return BELT if belt.home else DEPTH_BELTS
	return _in_the_shaft(point)


func _vehicle_at(point: Vector2) -> StringName:
	var kinds: Array[Array] = [
		[&"truck", _main.trucks, PixelArt.TRUCK_CELL, PixelArt.TRUCK_FOOT],
		[&"digger", _main.diggers, PixelArt.DIGGER_CELL, PixelArt.DIGGER_FOOT],
		[&"catapult", _main.catapults, PixelArt.CATAPULT_CELL, PixelArt.CATAPULT_FOOT],
	]
	for kind: Array in kinds:
		var size: Vector2 = Vector2(kind[2] as Vector2i) * PixelArt.ART
		var foot: Vector2 = Vector2(kind[3] as Vector2i) * PixelArt.ART
		for vehicle: Node2D in kind[1]:
			if Rect2(vehicle.position - foot, size).has_point(point):
				return kind[0]
	return &""


## The lifts in their wells and the ladders are one card, the rest of the shaft the other.
func _in_the_shaft(point: Vector2) -> StringName:
	var pit: Pit = _main.pit
	if not _main.shaft.is_dug():
		return &""
	var ground: float = pit.level_y(0)
	for lift: Lift in _main.lifts.all:
		var top: float = ground - PixelArt.LIFT_FRAME_CELL.y * PixelArt.ART
		var left: float = _main.lifts.left(lift.spot)
		var deep: float = _main.shaft.lift_bottom(lift) - top
		if Rect2(left, top, pit.rules.lift_width, deep).has_point(point):
			return LIFT
	var lengths: PackedFloat32Array = _main.shaft.ladder_lengths()
	for i: int in pit.ladders.size():
		var off: float = absf(point.x - pit.spot_x(pit.ladders[i].spot))
		var top: float = ground - Shaft.LADDER_ABOVE
		if off <= PixelArt.LADDER_TILE.x * PixelArt.ART / 2.0 and point.y >= top:
			if point.y <= top + lengths[i]:
				return LIFT
	var frame: float = ground - PixelArt.HEADFRAME_CELL.y * PixelArt.ART
	var width: float = pit.shaft_right() - pit.shaft_left()
	var hole: Rect2 = Rect2(pit.shaft_left(), frame, width, pit.shaft_y() - frame)
	return Pit.SHAFT if hole.has_point(point) else &""
