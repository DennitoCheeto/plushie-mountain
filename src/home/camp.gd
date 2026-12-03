class_name Camp
extends Node2D
## The base: a striped tent, a campfire, a woodpile and a hand-cranked junk press, and the buildings
## of the skill tree (more tents, bunk huts, the workshop, ...), each put up piece by piece by the
## builders (`BuildSite`). Haulers tip their load into the press at the doorstep (this node's
## position); it shakes, puffs and diamonds pop out of its chute. Everything is drawn in code.

const WARM: Color = Color("#ffbe5c")
const DIAMOND: Color = Color("#7ff3ff")
const DIAMOND_DARK: Color = Color("#2fb6d9")
const INK: Color = Color("#0b0a1d")
const CANVAS: Color = Color("#6a4fb0")
const STRIPE: Color = Color("#8f73d6")
const METAL: Color = Color("#4b4470")
const METAL_LIGHT: Color = Color("#7b72a8")
const WOOD: Color = Color("#7a5236")
## Where things stand, seen from the doorstep. New gremlins come out of the tent.
const TENT_X: float = -420.0
const FIRE_X: float = -250.0
const PRESS_X: float = -70.0
const DOOR_X: float = TENT_X + 10.0
## Planks for the builders lie here.
const WOODPILE_X: float = 190.0
## The factory of era 3 stands here; junk golems come out of its door.
const FACTORY_X: float = -1440.0
## The left end of the base (the last block of gremlin flats), seen from the doorstep.
const WEST_X: float = -2700.0
## Builders stroll about this far left, past the workshop.
const STROLL_WEST: float = -810.0
## The shrine garden of statues starts here, past the bunk huts, along the road.
const SHRINE_X: float = 2060.0
## Where the buildings of the skill tree stand, by node id: [kind, x of the first, apart, scale].
## Seen from the doorstep.
const SPOTS: Dictionary[StringName, Array] = {
	&"tents": [&"tent", 340.0, 170.0, 0.55],
	&"bunk_huts": [&"hut", 880.0, 240.0, 1.0],
	&"workshop": [&"workshop", -840.0, 0.0, 1.0],
	&"sorting_table": [&"table", -600.0, 0.0, 1.0],
	&"factory": [&"factory", FACTORY_X, 0.0, 1.0],
	&"furnace": [&"furnace", -1120.0, 0.0, 1.0],
	&"flats": [&"flats", -1800.0, -190.0, 1.0],
}
## Lanterns stand along the road this far apart, from `LANTERNS_FROM` on.
const LANTERNS_FROM: float = 1500.0
const LANTERNS_APART: float = 700.0
## The press is drawn this much bigger than its numbers below; each bigger press (the skill tree)
## adds `PRESS_GROWTH` to that.
const PRESS_SCALE: float = 1.3
const PRESS_GROWTH: float = 0.16
## Where diamonds come out of the press, seen from the press.
const CHUTE: Vector2 = Vector2(-69.0, -27.0)
const PRESS_SECONDS: float = 0.6
## One press shows at most this many diamonds, and never more than `MOST_SHOWN` fly at once.
const MOST_PER_PRESS: int = 6
const MOST_SHOWN: int = 40
const DIAMOND_SECONDS: float = 1.6
const GRAVITY: float = 1100.0
const PUFF_SECONDS: float = 1.2


class Pop:
	var at: Vector2
	var speed: Vector2
	var age: float = 0.0
	var spin: float


class Puff:
	var at: Vector2
	var age: float = 0.0
	var size: float


var pops: Array[Pop] = []
var puffs: Array[Puff] = []
## How many bigger presses were bought; the press is drawn bigger with each.
var press_level: int = 0:
	set(value):
		press_level = value
		_press.scale = Vector2.ONE * press_scale()
## How far the road runs to the right, to the foot of the mountain; lanterns stand along it.
var road: float = 0.0
## Lantern levels bought: each one lights the road brighter.
var lanterns: int = 0:
	set(value):
		if value != lanterns:
			lanterns = value
			_add_lanterns()

var _press: Node2D = Node2D.new()
## The buildings of the skill tree, by node id, one per level, in the order they were bought.
var _sites: Dictionary[StringName, Array] = {}
var _lanterns: Node2D = Node2D.new()
var _wheel: Node2D = Node2D.new()
var _fire: Node2D = Node2D.new()
## Diamonds and puffs, drawn in front of the press; their glow is drawn additively.
var _bits: Node2D = Node2D.new()
var _shine: Node2D = Node2D.new()
var _fire_light: Sprite2D
var _press_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	var tent_light: Sprite2D = Glow.light(Color(WARM, 0.35), Vector2(360, 260))
	tent_light.position = Vector2(TENT_X, -60)
	add_child(tent_light)
	_fire_light = Glow.light(Color(WARM, 0.5), Vector2(420, 340))
	_fire_light.position = Vector2(FIRE_X, -40)
	add_child(_fire_light)
	var tent: BuildSite = BuildSite.new(&"tent", 1.0)
	tent.position.x = TENT_X
	add_child(tent)
	var woodpile: Node2D = Node2D.new()
	woodpile.position.x = WOODPILE_X
	woodpile.draw.connect(_draw_woodpile.bind(woodpile))
	add_child(woodpile)
	_lanterns.draw.connect(_draw_lanterns)
	add_child(_lanterns)
	_fire.position.x = FIRE_X
	_fire.draw.connect(_draw_fire)
	add_child(_fire)
	_press.position.x = PRESS_X
	_press.scale = Vector2.ONE * press_scale()
	_press.draw.connect(_draw_press)
	add_child(_press)
	_wheel.position = Vector2(0, -66)
	_wheel.draw.connect(_draw_wheel)
	_press.add_child(_wheel)
	_bits.draw.connect(_draw_bits)
	add_child(_bits)
	_shine.material = Glow.additive()
	_shine.draw.connect(_draw_shine)
	add_child(_shine)


## A load went into the press and came out as `worth` diamonds.
func press(worth: int) -> void:
	_press_left = PRESS_SECONDS
	var puff: Puff = Puff.new()
	puff.at = Vector2(PRESS_X + 40.0, -260.0)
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
		pop.spin = randf_range(-8.0, 8.0)
		pops.append(pop)


## A puff of smoke at this spot (seen from the doorstep), e.g. when the factory lets out a golem.
func puff_at(at: Vector2, size: float) -> void:
	var puff: Puff = Puff.new()
	puff.at = at
	puff.size = size
	puffs.append(puff)


## True while the press is shaking.
func is_pressing() -> bool:
	return _press_left > 0.0


func press_scale() -> float:
	return PRESS_SCALE + PRESS_GROWTH * press_level


## Where diamonds come out of the press, and where they land.
func chute() -> Vector2:
	return Vector2(PRESS_X, 0.0) + CHUTE * press_scale()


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


## The extra tents, standing or being put up.
func tent_count() -> int:
	return _sites.get(&"tents", []).size()


## Every building of the tree, standing or being put up.
func sites() -> Array[BuildSite]:
	var all: Array[BuildSite] = []
	for id: StringName in _sites:
		for site: BuildSite in _sites[id]:
			all.append(site)
	return all


## The buildings the builders are working on.
func sites_being_built() -> Array[BuildSite]:
	var going: Array[BuildSite] = []
	for site: BuildSite in sites():
		if not site.is_done():
			going.append(site)
	return going


## How many lanterns stand along the road.
func lantern_count() -> int:
	return _lantern_spots().size()


func _add_site(id: StringName, sites_of_id: Array, share: float) -> void:
	var spot: Array = SPOTS[id]
	var site: BuildSite = BuildSite.new(spot[0], share)
	site.position.x = spot[1] + sites_of_id.size() * spot[2]
	site.scale = Vector2.ONE * spot[3]
	site.piece_added.connect(_on_piece_added.bind(site))
	site.done.connect(_on_site_done.bind(site))
	add_child(site)
	# Behind the press and the diamonds.
	move_child(site, 0)
	sites_of_id.append(site)
	if site.is_done():
		_light_up(site)


func _on_piece_added(at: Vector2, site: BuildSite) -> void:
	var puff: Puff = Puff.new()
	puff.at = site.position + at * site.scale
	puff.size = 22.0 * site.scale.x
	puffs.append(puff)


## The last piece is up: a big puff, and its windows light up.
func _on_site_done(site: BuildSite) -> void:
	var box: Rect2 = site.box()
	for i: int in 3:
		var puff: Puff = Puff.new()
		puff.at = site.position + Vector2(box.position.x + box.size.x * (0.2 + 0.3 * i), -40.0)
		puff.size = 70.0 * site.scale.x
		puffs.append(puff)
	_light_up(site)


func _light_up(site: BuildSite) -> void:
	var box: Rect2 = site.box()
	var light: Sprite2D = Glow.light(Color(WARM, 0.3), box.size * site.scale * 1.6)
	light.position = site.position + box.get_center() * site.scale
	add_child(light)
	move_child(light, 0)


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
	for x: float in _lantern_spots():
		var light: Sprite2D = Glow.light(Color(WARM, 0.4), Vector2(300, 300))
		light.position = Vector2(x, -150)
		_lanterns.add_child(light)
	_lanterns.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_press_left = maxf(_press_left - delta, 0.0)
	var shake: float = _press_left / PRESS_SECONDS
	_press.position = Vector2(PRESS_X + randf_range(-3.0, 3.0) * shake, -6.0 * shake)
	_wheel.rotation += delta * (0.6 + 9.0 * shake)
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
	var flicker: float = 0.5 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 23.0)
	_fire_light.modulate.a = flicker
	_fire.queue_redraw()
	_bits.queue_redraw()
	_shine.queue_redraw()


## Planks stacked crosswise.
func _draw_woodpile(on: Node2D) -> void:
	for row: int in 3:
		var y: float = -10.0 - row * 16.0
		var half: float = 46.0 - row * 10.0
		on.draw_line(Vector2(-half, y), Vector2(half, y), INK, 18.0)
		on.draw_line(Vector2(-half, y), Vector2(half, y), WOOD.lightened(0.1 * row), 12.0)
	on.draw_circle(Vector2(-46, -10), 7.0, WOOD.darkened(0.3), true, -1.0, true)


## A post with a little lamp at each spot along the road.
func _draw_lanterns() -> void:
	for x: float in _lantern_spots():
		_lanterns.draw_line(Vector2(x, 0), Vector2(x, -150), INK, 9.0)
		_lanterns.draw_line(Vector2(x, 0), Vector2(x, -150), WOOD, 5.0)
		_lanterns.draw_line(Vector2(x, -150), Vector2(x + 22, -150), WOOD, 5.0)
		_lanterns.draw_rect(Rect2(x + 12, -150, 20, 26), INK)
		_lanterns.draw_rect(Rect2(x + 15, -146, 14, 18), WARM)


func _draw_fire() -> void:
	# Logs and a ring of stones.
	_fire.draw_line(Vector2(-34, -6), Vector2(30, -18), WOOD, 12.0)
	_fire.draw_line(Vector2(-30, -18), Vector2(34, -6), WOOD.darkened(0.2), 12.0)
	for x: float in [-44.0, -24.0, 0.0, 24.0, 44.0]:
		_fire.draw_circle(Vector2(x, -4), 10.0, METAL_LIGHT, true, -1.0, true)
	# Three flames that sway.
	for i: int in 3:
		var phase: float = _time * (7.0 + i * 2.3) + i * 2.0
		var height: float = 62.0 - i * 14.0 + 10.0 * sin(phase)
		var sway: float = 6.0 * sin(phase * 0.7)
		var width: float = 24.0 - i * 6.0
		var colour: Color = [Color("#ff7a2f"), Color("#ffb347"), Color("#fff0a8")][i]
		var flame: PackedVector2Array = [
			Vector2(-width, -14),
			Vector2(-width * 0.5, -14 - height * 0.5),
			Vector2(sway, -14 - height),
			Vector2(width * 0.5, -14 - height * 0.5),
			Vector2(width, -14),
		]
		_fire.draw_colored_polygon(flame, colour)


func _draw_press() -> void:
	# The hopper leans to the right, over the doorstep where the haulers tip their load.
	var hopper: PackedVector2Array = [
		Vector2(-30, -132), Vector2(30, -132), Vector2(110, -200), Vector2(-10, -200)
	]
	_press.draw_colored_polygon(_grown(hopper, 6.0), INK)
	_press.draw_colored_polygon(hopper, METAL_LIGHT)
	_press.draw_rect(Rect2(-62, -138, 124, 138).grow(6.0), INK)
	_press.draw_rect(Rect2(-62, -138, 124, 138), METAL)
	_press.draw_rect(Rect2(-62, -138, 124, 14), METAL_LIGHT)
	# The chute on the left, glowing a little.
	_press.draw_rect(Rect2(-80, -40, 22, 26), INK)
	_press.draw_rect(Rect2(-76, -36, 14, 18), DIAMOND_DARK)
	for x: float in [-50.0, 50.0]:
		for y: float in [-112.0, -14.0]:
			_press.draw_circle(Vector2(x, y), 4.0, METAL_LIGHT, true, -1.0, true)
	# The crank handle sticks out of the wheel's middle.
	_press.draw_circle(Vector2(0, -66), 40.0, INK, true, -1.0, true)


func _draw_wheel() -> void:
	_wheel.draw_circle(Vector2.ZERO, 34.0, WOOD, true, -1.0, true)
	_wheel.draw_circle(Vector2.ZERO, 26.0, METAL, true, -1.0, true)
	for i: int in 4:
		var spoke: Vector2 = Vector2.from_angle(i * PI / 2.0) * 30.0
		_wheel.draw_line(-spoke, spoke, WOOD, 7.0)
	_wheel.draw_circle(Vector2.ZERO, 7.0, METAL_LIGHT, true, -1.0, true)
	_wheel.draw_line(Vector2(30, 0), Vector2(30, -26), WOOD, 8.0)
	_wheel.draw_circle(Vector2(30, -26), 7.0, WARM, true, -1.0, true)


func _draw_bits() -> void:
	for puff: Puff in puffs:
		var share: float = puff.age / PUFF_SECONDS
		var radius: float = puff.size * (0.6 + share)
		var smoke: Color = Color(0.55, 0.52, 0.7, 0.45 * (1.0 - share))
		_bits.draw_circle(puff.at, radius, smoke, true, -1.0, true)
	for pop: Pop in pops:
		if pop.age < 0.0:
			continue
		var fade: float = minf(1.0, (DIAMOND_SECONDS - pop.age) * 3.0)
		var turn: float = sin(pop.age * pop.spin)
		_bits.draw_colored_polygon(_diamond(pop.at, 13.0, turn), Color(DIAMOND_DARK, fade))
		_bits.draw_colored_polygon(_diamond(pop.at, 8.0, turn), Color(DIAMOND, fade))


func _draw_shine() -> void:
	var soft: Texture2D = Glow.soft()
	for pop: Pop in pops:
		if pop.age < 0.0:
			continue
		var fade: float = minf(1.0, (DIAMOND_SECONDS - pop.age) * 3.0)
		var box: Rect2 = Rect2(pop.at - Vector2(36, 36), Vector2(72, 72))
		_shine.draw_texture_rect(soft, box, false, Color(DIAMOND, 0.6 * fade))
	var at: Vector2 = chute() + _press.position - Vector2(PRESS_X, 0.0)
	var chute: Rect2 = Rect2(at - Vector2(40, 40), Vector2(80, 80))
	_shine.draw_texture_rect(soft, chute, false, Color(DIAMOND, 0.25))


## A cut gem: four points around `at`, narrower as it turns.
static func _diamond(at: Vector2, size: float, turn: float) -> PackedVector2Array:
	var wide: float = size * (0.35 + 0.65 * absf(turn))
	return [
		at + Vector2(0, -size), at + Vector2(wide, 0), at + Vector2(0, size), at + Vector2(-wide, 0)
	]


## The polygon pushed out from its middle by `by` pixels, for an outline.
static func _grown(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in shape:
		middle += point
	middle /= shape.size()
	var grown: PackedVector2Array = []
	for point: Vector2 in shape:
		grown.append(point + (point - middle).normalized() * by)
	return grown
