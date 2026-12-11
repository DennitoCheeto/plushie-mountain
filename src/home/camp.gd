class_name Camp
extends Node2D
## The base, all built from junk (spec 05 §6): the bathtub den, the oil-drum fire, the woodpile and
## the press at the doorstep (a car crusher once a bigger press is bought), string lights along the
## road, and the buildings of the skill tree (more dens, trash-can bunks, the garage, ...), each put
## up in steps by the builders (`BuildSite`). New levels of the dens, the bunks and the fridge
## tower go on top of each other, and each era adds something tall (spec 06 §10); the builders
## climb the stacks by ladders and a small lift (`BaseClimbs`). Haulers tip their load into the
## press at the doorstep (this node's position); it presses, puffs and diamonds pop out of its
## chute. Everything is pixel art from `tools/art/base.js`; the light is drawn into the pictures.

## The money's colour (the diamonds label) and the warm light of the base (effects at the doors).
const WARM: Color = Color("#feae34")
const DIAMOND: Color = Color("#2ce8f5")
## Where things stand, seen from the doorstep. New raccoons come out of the den.
const TENT_X: float = -420.0
const FIRE_X: float = -252.0
const PRESS_X: float = -72.0
const DOOR_X: float = TENT_X + 12.0
## Planks for the builders lie here.
const WOODPILE_X: float = 192.0
## The factory of era 3 stands here; junk golems and vehicles come out of its door.
const FACTORY_X: float = -1440.0
## The left end of the base (the last fridge tower), seen from the doorstep.
const WEST_X: float = -2700.0
## Builders stroll about this far left, past the garage.
const STROLL_WEST: float = -810.0
## The trophy museum stands here, past the bunks, along the road; the finds' pedestals right of it.
const SHRINE_X: float = 2060.0
## Where the buildings of the skill tree stand, by node id: [kind, x of the first, apart]. Seen from
## the doorstep. Stacked buildings (`STACKS`) go `apart` from one stack to the next.
const SPOTS: Dictionary[StringName, Array] = {
	&"tents": [&"den_small", 360.0, 168.0],
	&"bunk_huts": [&"bunks", 880.0, 240.0],
	&"workshop": [&"garage", -840.0, 0.0],
	&"sorting_table": [&"sorting", -600.0, 0.0],
	&"factory": [&"factory", FACTORY_X, 0.0],
	&"furnace": [&"boiler", -1120.0, 0.0],
	&"gremlin_fair": [&"fair", -1692.0, 0.0],
	&"flats": [&"fridge_tower", -1880.0, -168.0],
}
## Buildings whose levels stack upward (spec 06 §10), by node id: [how many levels stand in one
## stack, the kind of the levels above the first, where one climbs it (seen from the stack's x),
## true: by the small lift, else by a ladder]. The bunks and the fridge tower have their ladders in
## their pictures; the dens get one beside them.
const STACKS: Dictionary[StringName, Array] = {
	&"tents": [3, &"den_small", 96.0, false],
	&"bunk_huts": [3, &"bunks", 58.0, false],
	&"flats": [5, &"fridge_floor", -108.0, true],
}
## Something tall each era adds (spec 06 §10), put up together with this building: [kind, x]. The
## water tower comes with the garage (era 2), the crane with the factory (era 3), the chimney stack
## with the boiler furnace.
const TALL: Dictionary[StringName, Array] = {
	&"workshop": [&"water_tower", 600.0],
	&"factory": [&"crane", -2330.0],
	&"furnace": [&"chimney", -1250.0],
}
## String lights stand along the road this far apart (divided by the lights bought), from
## `LANTERNS_FROM` on (past the museum's garden, so no pole stands among the statues); a bulb
## string hangs between two poles.
const LANTERNS_FROM: float = SHRINE_X + Shrine.GARDEN_END + 96.0
const LANTERNS_APART: float = 704.0
const LIGHTS_FPS: float = 3.0
const FIRE_FPS: float = 9.0
## The fire's frames in an uneven order, so that the flicker doesn't look like a loop.
const FIRE_ORDER: PackedInt32Array = [0, 2, 1, 3, 2, 0, 3, 1, 0, 3, 2, 1]
## The press presses for this long; its frames go round `PRESS_FPS` a second meanwhile.
const PRESS_SECONDS: float = 0.6
const PRESS_FPS: float = 8.0
## One press shows at most this many diamonds, and never more than `MOST_SHOWN` fly at once.
const MOST_PER_PRESS: int = 6
const MOST_SHOWN: int = 40
const DIAMOND_SECONDS: float = 1.6
const GRAVITY: float = 1100.0
const PUFF_SECONDS: float = 1.2
## "+120" floats up over the press (spec 05 §9) for this long, this many world units a second, in
## the pixel font with one font pixel an art pixel. Loads pressed within `GAIN_MERGE` seconds of
## the newest number add to it.
const GAIN_SECONDS: float = 1.4
const GAIN_RISE: float = 60.0
const GAIN_MERGE: float = 0.4
const GAIN_START: float = 64.0


class Pop:
	var at: Vector2
	var speed: Vector2
	var age: float = 0.0
	var spin: float


class Puff:
	var at: Vector2
	var age: float = 0.0
	var size: float


class Gain:
	var worth: int
	var age: float = 0.0


var pops: Array[Pop] = []
var puffs: Array[Puff] = []
## The diamond numbers floating up, the newest last.
var gains: Array[Gain] = []
## How many bigger presses were bought: 0 is the small press, then the car crusher, bigger each time.
var press_level: int = 0:
	set(value):
		press_level = clampi(value, 0, PixelArt.PRESS_WIDTHS.size() - 1)
## How far the road runs to the right, to the foot of the mountain; string lights stand along it.
var road: float = 0.0
## String light levels bought: each one puts the poles closer together.
var lanterns: int = 0:
	set(value):
		if value != lanterns:
			lanterns = value
			_add_lanterns()

## The ladders and the lift up the stacked buildings.
var climbs: BaseClimbs = BaseClimbs.new()

var _press: Sprite2D
var _fire: Sprite2D
## The buildings of the skill tree, by node id, one per level, in the order they were bought.
var _sites: Dictionary[StringName, Array] = {}
## The tall thing of each era, by the node id it comes with (`TALL`).
var _tall: Dictionary[StringName, BuildSite] = {}
## What the climbs were made for: how many levels stand or are being put up, how many stand.
var _climbs_for: Vector2i = Vector2i(-1, -1)
var _lanterns: Node2D = Node2D.new()
## Diamonds and puffs, drawn in front of the press.
var _bits: Node2D = Node2D.new()
var _press_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	var den: BuildSite = BuildSite.new(&"den", 1.0)
	den.position.x = TENT_X
	add_child(den)
	var woodpile: Sprite2D = PixelArt.part(
		PixelArt.WOODPILE, PixelArt.WOODPILE_CELL, PixelArt.WOODPILE_FOOT, 1, 1
	)
	woodpile.position.x = WOODPILE_X
	add_child(woodpile)
	add_child(_lanterns)
	add_child(climbs)
	_fire = PixelArt.part(
		PixelArt.FIRE, PixelArt.FIRE_CELL, PixelArt.FIRE_FOOT, PixelArt.FIRE_FRAMES, 1
	)
	_fire.position.x = FIRE_X
	add_child(_fire)
	_press = PixelArt.part(
		PixelArt.PRESS,
		PixelArt.PRESS_CELL,
		PixelArt.PRESS_FOOT,
		PixelArt.PRESS_FRAMES,
		PixelArt.PRESS_WIDTHS.size()
	)
	_press.position.x = PRESS_X
	add_child(_press)
	_bits.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bits.draw.connect(_draw_bits)
	add_child(_bits)
	_add_lanterns()


## A load went into the press and came out as `worth` diamonds.
func press(worth: int) -> void:
	_press_left = PRESS_SECONDS
	_add_gain(worth)
	var puff: Puff = Puff.new()
	puff.at = Vector2(PRESS_X, -press_width() * 0.6)
	puff.size = 40.0
	puffs.append(puff)
	var count: int = mini(worth, MOST_PER_PRESS)
	for i: int in count:
		if pops.size() >= MOST_SHOWN:
			break
		var pop: Pop = Pop.new()
		pop.at = chute()
		pop.speed = Vector2(randf_range(-170.0, -50.0), randf_range(-560.0, -320.0))
		# They come out one after the other.
		pop.age = -i * 0.08
		pop.spin = randf_range(6.0, 14.0)
		pops.append(pop)


func _add_gain(worth: int) -> void:
	if worth <= 0:
		return
	if not gains.is_empty() and gains[-1].age < GAIN_MERGE:
		gains[-1].worth += worth
		return
	var gain: Gain = Gain.new()
	gain.worth = worth
	gains.append(gain)


## Where a diamond number floats now: over the press, rising (seen from the doorstep).
func gain_at(gain: Gain) -> Vector2:
	return _on_pixels(Vector2(PRESS_X, -press_width() - GAIN_START - gain.age * GAIN_RISE))


## A puff of smoke at this spot (seen from the doorstep), e.g. when the factory lets out a golem.
func puff_at(at: Vector2, size: float) -> void:
	var puff: Puff = Puff.new()
	puff.at = at
	puff.size = size
	puffs.append(puff)


## True while the press is pressing.
func is_pressing() -> bool:
	return _press_left > 0.0


## How wide the press stands (world units): bigger with every bigger press.
func press_width() -> float:
	return PixelArt.PRESS_WIDTHS[press_level] * PixelArt.ART


## The picture the press shows: a row per level, a frame of pressing.
func press_picture() -> int:
	return _press.frame


## Where diamonds come out of the press, and where they land.
func chute() -> Vector2:
	return Vector2(PRESS_X, 0.0) + Vector2(PixelArt.press_chute(press_level)) * PixelArt.ART


## Shows every bought level of every building of the tree: standing, or as far as the builders
## have come. A new one starts as bare scaffolding.
func sync(tree: SkillTree) -> void:
	for id: StringName in SPOTS:
		if tree.node(id) == null:
			continue
		var sites: Array = _sites.get_or_add(id, [])
		while sites.size() < tree.level(id):
			_add_site(id, sites, 0.0 if sites.size() >= tree.built(id) else 1.0)
		var going: Array[float] = tree.progress(id)
		for i: int in sites.size():
			var site: BuildSite = sites[i]
			var unbuilt_index: int = i - tree.built(id)
			site.share = 1.0 if unbuilt_index < 0 else going[unbuilt_index]
		if TALL.has(id) and not sites.is_empty():
			if not _tall.has(id):
				_tall[id] = _new_site(TALL[id][0], TALL[id][1], sites[0].share)
				move_child(_tall[id], 0)
			_tall[id].share = sites[0].share
	_update_climbs()


## The extra dens, standing or being put up.
func tent_count() -> int:
	return _sites.get(&"tents", []).size()


## Every building of the tree, standing or being put up: the tall things of the eras first.
func sites() -> Array[BuildSite]:
	var all: Array[BuildSite] = []
	for id: StringName in _tall:
		all.append(_tall[id])
	for id: StringName in _sites:
		for site: BuildSite in _sites[id]:
			all.append(site)
	return all


## The tall thing of each era that stands or is being put up, by the node id it comes with.
func tall() -> Dictionary[StringName, BuildSite]:
	return _tall


## The levels of a stacked building, by node id, in stacks (bottom first).
func stacks(id: StringName) -> Array[Array]:
	var all: Array[Array] = []
	var per: int = STACKS[id][0]
	var sites_of_id: Array = _sites.get(id, [])
	for i: int in sites_of_id.size():
		if i % per == 0:
			all.append([])
		all[-1].append(sites_of_id[i])
	return all


## The way up the stack nearest to this world x, if there is one close by.
func climb_at(world_x: float) -> BaseClimbs.Climb:
	return climbs.nearest(world_x - position.x)


## The buildings the builders are working on.
func sites_being_built() -> Array[BuildSite]:
	var going: Array[BuildSite] = []
	for site: BuildSite in sites():
		if not site.is_done():
			going.append(site)
	return going


## Where the buildings being put up stand in the world: [x where each starts, how wide it is, how
## high over the ground it stands (an upper level of a stack)].
func build_spans() -> Array[Vector3]:
	var spans: Array[Vector3] = []
	for site: BuildSite in sites_being_built():
		var box: Rect2 = site.box()
		var left: float = position.x + site.position.x + box.position.x
		spans.append(Vector3(left, box.size.x, -site.position.y))
	return spans


## How many poles of string lights stand along the road.
func lantern_count() -> int:
	return _lantern_spots().size()


## The string lights' poles, for tests: each shows its row and blink frame.
func light_poles() -> Array[Sprite2D]:
	var poles: Array[Sprite2D] = []
	for pole: Node in _lanterns.get_children():
		if not pole.is_queued_for_deletion():
			poles.append(pole as Sprite2D)
	return poles


func fire_picture() -> int:
	return _fire.frame


## A new level of a building of the tree: beside the last one, or on top of it if it stacks.
func _add_site(id: StringName, sites_of_id: Array, share: float) -> void:
	var spot: Array = SPOTS[id]
	var index: int = sites_of_id.size()
	var per: int = STACKS[id][0] if STACKS.has(id) else 1
	var on_top: bool = index % per != 0
	var kind: StringName = STACKS[id][1] if on_top else spot[0]
	var site: BuildSite = _new_site(kind, spot[1] + floori(float(index) / per) * spot[2], share)
	if on_top:
		# It stands on the deck of the level below, in front of it.
		var below: BuildSite = sites_of_id[index - 1]
		below.look = BuildSite.low_of(below.kind)
		site.position.y = below.position.y + below.box().position.y
		move_child(site, below.get_index() + 1)
	else:
		# Behind the press and the diamonds.
		move_child(site, 0)
	sites_of_id.append(site)


func _new_site(kind: StringName, x: float, share: float) -> BuildSite:
	var site: BuildSite = BuildSite.new(kind, share)
	site.position.x = x
	site.piece_added.connect(_on_piece_added.bind(site))
	site.done.connect(_on_site_done.bind(site))
	add_child(site)
	return site


## A ladder or the lift for every stack with more than one level, once something changed.
func _update_climbs() -> void:
	var count: Vector2i = Vector2i.ZERO
	for site: BuildSite in sites():
		count += Vector2i(1, int(site.is_done()))
	if count == _climbs_for:
		return
	_climbs_for = count
	climbs.all.clear()
	for id: StringName in STACKS:
		for stack: Array in stacks(id):
			if stack.size() < 2:
				continue
			var bottom: BuildSite = stack[0]
			var climb: BaseClimbs.Climb = BaseClimbs.Climb.new()
			climb.x = bottom.position.x + STACKS[id][2]
			climb.lift = STACKS[id][3]
			climb.board = climb.x + (BaseClimbs.LIFT_BOARD if climb.lift else 0.0)
			climb.left = bottom.position.x + bottom.box().position.x
			climb.right = bottom.position.x + bottom.box().end.x
			for level: int in range(1, stack.size()):
				var site: BuildSite = stack[level]
				climb.floors.append(-site.position.y)
				climb.standing.append(site.is_done())
			climbs.all.append(climb)
	climbs.queue_redraw()


func _on_piece_added(at: Vector2, site: BuildSite) -> void:
	puff_at(site.position + at, 22.0)


## The last step is up: puffs all along it.
func _on_site_done(site: BuildSite) -> void:
	var box: Rect2 = site.box()
	for i: int in 3:
		var at: Vector2 = Vector2(box.position.x + box.size.x * (0.2 + 0.3 * i), -40.0)
		puff_at(site.position + at, 70.0)


func _lantern_spots() -> Array[float]:
	var spots: Array[float] = []
	if lanterns <= 0:
		return spots
	var x: float = LANTERNS_FROM
	while x < road - 300.0:
		spots.append(x)
		x += LANTERNS_APART / lanterns
	return spots


func _add_lanterns() -> void:
	for old: Node in _lanterns.get_children():
		old.queue_free()
	var spots: Array[float] = _lantern_spots()
	var rows: int = PixelArt.LIGHT_SPANS.size() + 1
	for i: int in spots.size():
		var pole: Sprite2D = PixelArt.part(
			PixelArt.LIGHTS, PixelArt.LIGHTS_CELL, PixelArt.LIGHTS_FOOT, PixelArt.LIGHT_FRAMES, rows
		)
		pole.position.x = spots[i]
		# The last pole has no string to a next one.
		var row: int = rows - 1 if i == spots.size() - 1 else clampi(lanterns - 1, 0, rows - 2)
		pole.set_meta(&"row", row)
		_lanterns.add_child(pole)
	_blink_lights()


func _blink_lights() -> void:
	var blink: int = int(_time * LIGHTS_FPS) % PixelArt.LIGHT_FRAMES
	for pole: Node in _lanterns.get_children():
		var sprite: Sprite2D = pole as Sprite2D
		sprite.frame = int(sprite.get_meta(&"row")) * PixelArt.LIGHT_FRAMES + blink


func _process(delta: float) -> void:
	_time += delta
	var pressing: float = PRESS_SECONDS - _press_left
	_press_left = maxf(_press_left - delta, 0.0)
	var step: int = 0
	var shake: float = roundf(randf_range(-1.0, 1.0)) * PixelArt.ART
	if is_pressing():
		step = (1 + int(pressing * PRESS_FPS)) % PixelArt.PRESS_FRAMES
	else:
		shake = 0.0
	_press.frame = press_level * PixelArt.PRESS_FRAMES + step
	_press.position.x = PRESS_X + shake
	_fire.frame = FIRE_ORDER[int(_time * FIRE_FPS) % FIRE_ORDER.size()]
	_blink_lights()
	for pop: Pop in pops:
		pop.age += delta
		if pop.age > 0.0:
			pop.speed.y += GRAVITY * delta
			pop.at += pop.speed * delta
			# They land on the ground and slide a little.
			if pop.at.y > -8.0:
				pop.at.y = -8.0
				pop.speed = Vector2(pop.speed.x * 0.5, -pop.speed.y * 0.3)
	pops = pops.filter(func(pop: Pop) -> bool: return pop.age < DIAMOND_SECONDS)
	for puff: Puff in puffs:
		puff.age += delta
		puff.at += Vector2(12.0, -60.0) * delta
	puffs = puffs.filter(func(puff: Puff) -> bool: return puff.age < PUFF_SECONDS)
	for gain: Gain in gains:
		gain.age += delta
	gains = gains.filter(func(gain: Gain) -> bool: return gain.age < GAIN_SECONDS)
	_bits.queue_redraw()


## Puffs of smoke, spinning diamonds and the numbers over the press, each on whole art pixels.
func _draw_bits() -> void:
	var puff_sheet: Texture2D = PixelArt.texture(PixelArt.PUFF)
	var puff_cell: Vector2 = Vector2(PixelArt.PUFF_CELL)
	for puff: Puff in puffs:
		var frame: int = mini(
			floori(puff.age / PUFF_SECONDS * PixelArt.PUFF_FRAMES), PixelArt.PUFF_FRAMES - 1
		)
		var corner: Vector2 = _on_pixels(puff.at) - Vector2(PixelArt.PUFF_AT) * PixelArt.ART
		_bits.draw_texture_rect_region(
			puff_sheet,
			Rect2(corner, puff_cell * PixelArt.ART),
			Rect2(Vector2(frame * puff_cell.x, 0.0), puff_cell)
		)
	var gem: Texture2D = PixelArt.texture(PixelArt.DIAMOND)
	var gem_cell: Vector2 = Vector2(PixelArt.DIAMOND_CELL)
	for pop: Pop in pops:
		if pop.age < 0.0:
			continue
		var frame: int = int(pop.age * pop.spin) % PixelArt.DIAMOND_FRAMES
		var corner: Vector2 = _on_pixels(pop.at) - Vector2(PixelArt.DIAMOND_MIDDLE) * PixelArt.ART
		_bits.draw_texture_rect_region(
			gem,
			Rect2(corner, gem_cell * PixelArt.ART),
			Rect2(Vector2(frame * gem_cell.x, 0.0), gem_cell)
		)
	_draw_gains()


## "+120" and a diamond, centred over the press.
func _draw_gains() -> void:
	var font: Font = PixelFont.font()
	var size: int = PixelFont.size(int(PixelArt.ART))
	var gem_cell: Vector2 = Vector2(PixelArt.DIAMOND_CELL)
	for gain: Gain in gains:
		var text: String = "+" + Short.number(gain.worth)
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var whole: float = width + (gem_cell.x + 2.0) * PixelArt.ART
		var at: Vector2 = gain_at(gain)
		var left: Vector2 = _on_pixels(at - Vector2(whole / 2.0, 0.0))
		_bits.draw_string(font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, DIAMOND)
		var gem: Vector2 = left + Vector2(width + 2.0 * PixelArt.ART, -gem_cell.y * PixelArt.ART)
		_bits.draw_texture_rect_region(
			PixelArt.texture(PixelArt.DIAMOND),
			Rect2(gem, gem_cell * PixelArt.ART),
			Rect2(Vector2.ZERO, gem_cell)
		)


static func _on_pixels(at: Vector2) -> Vector2:
	return (at / PixelArt.ART).round() * PixelArt.ART
