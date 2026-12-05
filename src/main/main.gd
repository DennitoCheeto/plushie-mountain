class_name Main
extends Node2D
## A massive mountain of lost things at night. You knock things loose by hand, glowing gremlins
## smash along and carry it all home, and what rested on a removed thing falls.

const TITLE: String = "Lost & Found Mountain"
const RULES: MountainRules = preload("res://data/mountain_rules.tres")
const SCREEN: Vector2 = Vector2(1920, 1080)
const CREW: CrewRules = preload("res://data/crew_rules.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const TREE: TreeRules = preload("res://data/skill_tree.tres")
const CAMP: CampRules = preload("res://data/camp_rules.tres")
const FINDS: FindRules = preload("res://data/finds.tres")
## Where the first two gremlins start, and how far below the ground line they walk.
const SMASHER_AT: float = 300.0
const HAULER_AT: float = 220.0
const GREMLIN_DEPTH: float = 12.0
## How much each heavy step of a bear or golem shakes the ground (less in a crowd of them).
const STEP_SHAKE: float = 1.2
## The things this many cells around a hit jump (spec 05 §7); around a big hit, a mega hit.
const HIT_JOLT: float = 1.6
const BIG_JOLT: float = 3.2
## Hired smashers wait up to this much further back, so that a big crew spreads out.
const SMASHER_SPREAD: float = 170.0
## Below this many gremlins every light shines fully; above it they are dimmed together.
const FULL_GLOW_CREW: float = 9.0
const MAX_SHAKE: float = 9.0
const SHAKE_FADE: float = 30.0
## Down to the last pixel stop (`PixelZoom.is_near`) the mountain is drawn thing by thing and the
## crew in full; further out the mountain is one coarse picture and the crew dots of light. Glowing
## blobs (not yet pixel art) leave out their faces and tools below `FACE_ZOOM`.
const FACE_ZOOM: float = 0.5
## Drawn before the crew's lights (Gremlin.LIGHT_Z), so that those lights shine on them.
const BEHIND_LIGHTS_Z: int = -2
## The screen's panels and texts (spec 05 §9): the title, money and statues top left, how much of
## the mountain is gone top middle, the keys bottom left.
const HUD_MARGIN: Vector2 = Vector2(30, 20)
const PERCENT_WIDTH: float = 560.0
const NOTE_SECONDS: float = 1.6
const BURIED_NOTE: String = "Buried! Dig to it first."
const TOO_HEAVY_NOTE: String = "Too heavy! A bear or a drill can break it."
## Shown where a heavy thing breaks loose, with a big flash in this colour.
const HEAVY_NOTE: String = "Crack! The %s broke loose."
const HEAVY_FLASH: Color = Color("#ffb347")
## The grandfather clock is down: the first big moment. The whole crew cheers this long.
const CLOCK_NOTE: String = "The grandfather clock is down! The whole crew cheers."
const CLOCK_CHEER_SECONDS: float = 3.5
const CLOCK_CONFETTI: int = 5
## Shown when the building of a new era stands.
const ERA_NOTE: String = "The %s is built! Era %d: every branch of the skill tree grows."
const ERA_NOTE_AT: Vector2 = Vector2(420, 200)
const ERA_NOTE_SECONDS: float = 6.0
## Shown when a find turns up, and when one comes home.
const FIND_NOTE: String = "Something sparkles in the mountain! Click it to send it home."
const HOME_NOTE: String = "%s is home: a new statue! %s"
## Builders stay at the base, away from the crowd, so they glow a little less than a lone gremlin.
const BUILDER_BRIGHTNESS: float = 0.8
## Moving the view with the keys, in screen pixels per second.
const PAN_SPEED: float = 1600.0
## Room left around the base and the mountain when zoomed all the way out, and how much ground shows
## below the ground line at most, in world pixels.
const WORLD_MARGIN: float = 500.0
const BELOW_GROUND: float = 260.0
const PAN_LEFT_KEYS: Array[Key] = [KEY_A, KEY_LEFT]
const PAN_RIGHT_KEYS: Array[Key] = [KEY_D, KEY_RIGHT]
## The game saves itself this often, and when it is closed.
const AUTOSAVE_SECONDS: float = 30.0
## Prices in the menus and their waits are updated this often.
const MENU_REFRESH_SECONDS: float = 0.5
## The ring of your shockwave, and how much a mega hit shakes.
const SHOCKWAVE: Color = Color("#ffd23f")
const MEGA_SHAKE: float = 8.0
## How much a big gremlin's hit or a golem's stomp shakes (less in a crowd of them).
const BIG_SHAKE: float = 6.0
const HELP: String = (
	"Hold left mouse on a thing to knock it loose  ·  C crew  ·  T skill tree  ·  V vehicles\n"
	+ "Wheel zoom  ·  right mouse or A/D move  ·  F3 speed  ·  F11 fullscreen  ·  Esc quit"
)

var mountain: Mountain
var hands: Hands
var sounds: Sounds
## The first smasher and hauler; every gremlin is in `smashers` and `haulers`.
var smasher: Smasher
var hauler: Hauler
var smashers: Array[Smasher] = []
var haulers: Array[Hauler] = []
## The big gremlins and the junk golems (never bonked, so not in `bonks.gremlins`).
var bigs: Array[BigGremlin] = []
var golems: Array[Golem] = []
## The pink builders of the base; they are not hired and need no room.
var builders: Array[Builder] = []
## The vehicles (`Fleet`); these lists are the fleet's own.
var fleet: Fleet
var trucks: Array[Truck] = []
var diggers: Array[Digger] = []
var catapults: Array[Catapult] = []
var daredevils: Array[Daredevil] = []
var stock: Stock = Stock.new()
var upgrades: Upgrades = Upgrades.new(SHOP, TREE, FINDS)
## Diamonds that came in lately, for "in 40 s" next to prices.
var income: Income = Income.new()
var menus: Menus
var effects: Effects
var camp: Camp
## The statues of the finds that came home, and the finds out in the world.
var shrine: Shrine
var finds: Finds
var debris: Debris
var bonks: Bonks
## Everything that shakes on a hit (all but the interface).
var world: Node2D = Node2D.new()
## Looks at the world; zoom and position say what part of it the player sees.
var camera: Camera2D = Camera2D.new()
## How far the view may zoom and move.
var bounds: ViewBounds
## The zoom stops the view rests on (whole screen pixels per art pixel).
var pixels: PixelZoom
## Balance of the crew. A test may swap in a copy (a short road) before the scene enters the tree.
var crew: CrewRules = CREW
## Everything on the screen above the world, in the pixel style (`MenuStyle`).
var hud: Control = Control.new()
var title_label: Label
var percent_label: Label
var diamonds_label: Label
## Diamonds per second lately ("+4/s").
var rate_label: Label
var statues_label: Label
var statues_panel: PanelContainer
var note_label: Label
var fps_label: Label
var settings: SettingsCorner
## Where the game is saved; empty: nothing is saved or loaded. The real game uses
## `SaveFile.PATH`; a test sets its own file before the scene enters the tree.
var save_path: String = ""

## The dusk sky behind the world and the ground under it.
var backdrop: Backdrop
## Bears and golems at the back, raccoons in the middle, vehicles in front.
var lanes: Lanes
var _face_light: Sprite2D
var _ui: CanvasLayer = CanvasLayer.new()
var _note_left: float = 0.0
var _menu_refresh_left: float = 0.0
var _shake: float = 0.0
## 0..1: how much hitting is going on at the face.
var _heat: float = 0.0
## The right mouse button is held: moving the mouse drags the view.
var _dragging: bool = false
var _pan_left: bool = false
var _pan_right: bool = false
## A slide from one zoom stop to the next: where it goes, where it started, around which screen
## point, and how long it has left.
var _zoom_goal: float = 1.0
var _zoom_from: float = 1.0
var _zoom_around: Vector2 = SCREEN / 2.0
var _slide_left: float = 0.0
## Where the mouse is on the screen, once it has moved.
var _mouse: Vector2 = Vector2.ZERO
var _mouse_known: bool = false


## Only the game itself (the scene it starts with) uses the player's save; a test sets its own.
func _enter_tree() -> void:
	if save_path.is_empty() and get_tree().current_scene == self:
		save_path = SaveFile.PATH


func _ready() -> void:
	var saved: Dictionary = {} if save_path.is_empty() else SaveFile.read(save_path)
	stock.load_save(saved.get("stock", {}))
	upgrades.load_save(saved.get("upgrades", {}))
	add_child(world)
	Gremlin.look = Gremlin.Look.NEAR
	_fit_window()
	get_window().size_changed.connect(_on_window_resized)
	camera.position = SCREEN / 2.0
	add_child(camera)
	backdrop = Backdrop.new(RULES.ground_y, crew.home_x, RULES.face_x)
	world.add_child(backdrop)
	backdrop.fit(pixels.screen_scale)
	mountain = Mountain.new(RULES)
	if saved.has("mountain") and not mountain.grid.load_save(saved["mountain"]):
		push_warning("The saved mountain does not fit this one; it starts untouched.")
	mountain.view = view_rect()
	world.add_child(mountain)
	_face_light = Glow.light(Color(Smasher.TEAL, 0.0), Vector2(620, 620))
	world.add_child(_face_light)
	camp = Camp.new()
	camp.position = Vector2(crew.home_x, RULES.ground_y)
	camp.road = RULES.face_x - crew.home_x
	world.add_child(camp)
	shrine = Shrine.new(upgrades.statues)
	shrine.position = Vector2(crew.home_x + Camp.SHRINE_X, RULES.ground_y)
	world.add_child(shrine)
	for kind: StringName in upgrades.statues.order:
		shrine.raise(kind, upgrades.statues.level(kind), true)
	upgrades.tree.finished.connect(_on_built)
	for behind: CanvasItem in [backdrop, mountain, _face_light, camp, shrine]:
		behind.z_index = BEHIND_LIGHTS_Z
	debris = Debris.new(RULES.ground_y, crew.home_x + 90.0)
	world.add_child(debris)
	finds = Finds.new(FINDS, mountain, debris, upgrades)
	finds.home_of = shrine.world_spot
	finds.load_save(saved.get("finds", {}))
	finds.appeared.connect(_on_find_appeared)
	finds.sent_home.connect(_on_find_sent_home)
	finds.landed.connect(_on_find_landed)
	world.add_child(finds)
	bonks = Bonks.new(mountain, debris, crew, upgrades)
	bonks.bonked.connect(_on_bonked)
	add_child(bonks)
	lanes = Lanes.new(world)
	fleet = Fleet.new(
		world, debris, mountain, crew, upgrades, RULES.ground_y + GREMLIN_DEPTH, lanes.front_spot
	)
	trucks = fleet.trucks
	diggers = fleet.diggers
	catapults = fleet.catapults
	daredevils = fleet.daredevils
	fleet.delivered.connect(_on_delivered)
	fleet.set_off.connect(_on_truck_set_off)
	fleet.scooped.connect(_on_scooped)
	fleet.knocked.connect(_on_loose)
	fleet.flung.connect(_on_flung)
	fleet.blasted.connect(_on_blasted)
	_add_crew(saved)
	hands = Hands.new(mountain, upgrades)
	world.add_child(hands)
	_show_base()
	effects = Effects.new()
	world.add_child(effects)
	sounds = Sounds.new()
	add_child(sounds)
	hands.grabbed.connect(func(kind: ThingKind) -> void: sounds.bump(kind.stuff, 0.3))
	hands.pulled.connect(_on_pulled)
	hands.buried.connect(_on_buried)
	hands.too_heavy.connect(_on_too_heavy)
	hands.punched.connect(_on_punched)
	add_child(_ui)
	_build_hud()
	menus = Menus.new(upgrades, income, stock)
	menus.item_chosen.connect(buy)
	menus.node_chosen.connect(buy_node)
	hud.add_child(menus)
	settings = SettingsCorner.new()
	settings.start_over.connect(start_over)
	hud.add_child(settings)
	# Pinned to the bottom right corner; it grows up and to the left when it opens.
	settings.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	settings.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	settings.grow_vertical = Control.GROW_DIRECTION_BEGIN
	settings.offset_left = -30.0
	settings.offset_right = -30.0
	settings.offset_top = -24.0
	settings.offset_bottom = -24.0
	_load_loose(saved)
	var view: Dictionary = saved.get("view", {})
	zoom_to(pixels.nearest(view.get("zoom", bounds.closest)))
	_zoom_goal = camera.zoom.x
	look_at_point(view.get("centre", camera.position))
	var autosave: Timer = Timer.new()
	autosave.wait_time = AUTOSAVE_SECONDS
	autosave.autostart = true
	autosave.timeout.connect(save)
	add_child(autosave)
	_show_counts()


func _process(delta: float) -> void:
	_slide_zoom(delta)
	var pan: float = float(_pan_right) - float(_pan_left)
	if pan != 0.0:
		look_at_point(camera.position + Vector2(pan * PAN_SPEED * delta / camera.zoom.x, 0.0))
	_follow_view()
	if fps_label.visible:
		fps_label.text = "%d fps" % Engine.get_frames_per_second()
	income.tick(delta)
	upgrades.tree.tick(delta)
	camp.sync(upgrades.tree)
	_send_builders()
	_menu_refresh_left -= delta
	if _menu_refresh_left <= 0.0:
		_menu_refresh_left = MENU_REFRESH_SECONDS
		rate_label.text = Income.rate_words(income.rate())
		menus.refresh()
	_note_left = maxf(_note_left - delta, 0.0)
	note_label.visible = _note_left > 0.0
	_shake = move_toward(_shake, 0.0, delta * SHAKE_FADE)
	world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	_heat = move_toward(_heat, 0.0, delta * 0.8)
	_face_light.position = mountain.grid.centre(Vector2i(mountain.grid.face(2), 2))
	_face_light.modulate.a = 0.08 + 0.2 * _heat


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null:
		_on_mouse_button(click)
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_mouse = motion.position
		_mouse_known = true
		if _dragging:
			look_at_point(camera.position - motion.relative / camera.zoom.x)
		hands.move(to_world(motion.position))
		return
	var key: InputEventKey = event as InputEventKey
	if key == null:
		return
	if key.keycode in PAN_LEFT_KEYS:
		_pan_left = key.pressed
	elif key.keycode in PAN_RIGHT_KEYS:
		_pan_right = key.pressed
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			# Esc closes an open menu first; with none open it saves and quits.
			if menus.is_open():
				menus.close()
			else:
				save()
				get_tree().quit()
		KEY_F3:
			fps_label.visible = not fps_label.visible
		KEY_F11:
			_toggle_fullscreen()
		_:
			if Menus.KEYS.has(key.keycode):
				menus.toggle(Menus.KEYS[key.keycode])


## Left: your hands. Right: drag the view. Wheel: zoom around the pointer.
func _on_mouse_button(click: InputEventMouseButton) -> void:
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			# A click on a find sends it home instead of grabbing what lies there.
			if click.pressed and finds.click(to_world(click.position)):
				return
			if click.pressed:
				hands.press(to_world(click.position))
			else:
				hands.release()
		MOUSE_BUTTON_RIGHT:
			_dragging = click.pressed
		MOUSE_BUTTON_WHEEL_UP:
			if click.pressed:
				step_zoom(false, click.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if click.pressed:
				step_zoom(true, click.position)


## A held key would stay held while another window has the keys.
func _notification(what: int) -> void:
	# Closing the window saves, so that the next start continues right here.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pan_left = false
		_pan_right = false
		_dragging = false


## Zooms the view (1: as close as the game starts, smaller: further out) so that the world point
## under `around` (a screen point, the middle by default) stays put. Stays within `bounds`.
func zoom_to(zoom: float, around: Vector2 = SCREEN / 2.0) -> void:
	var old: float = camera.zoom.x
	var new_zoom: float = bounds.clamp_zoom(zoom)
	camera.zoom = Vector2.ONE * new_zoom
	look_at_point(bounds.zoom_around(camera.position, old, new_zoom, around))


## Slides the view to the next zoom stop out (or in) around the screen point `around`. A notch
## during a slide goes on from where that slide was going.
func step_zoom(outwards: bool, around: Vector2 = SCREEN / 2.0) -> void:
	var goal: float = pixels.next(_zoom_goal if is_sliding() else camera.zoom.x, outwards)
	if goal == camera.zoom.x:
		return
	_zoom_from = camera.zoom.x
	_zoom_goal = goal
	_zoom_around = around
	_slide_left = PixelZoom.SLIDE_SECONDS


## True while the view slides between two zoom stops.
func is_sliding() -> bool:
	return _slide_left > 0.0


func _slide_zoom(delta: float) -> void:
	if _slide_left <= 0.0:
		return
	_slide_left = maxf(_slide_left - delta, 0.0)
	var share: float = ease(1.0 - _slide_left / PixelZoom.SLIDE_SECONDS, -2.0)
	# Evenly in ratio, so that zooming out feels as fast as zooming in.
	var zoom: float = _zoom_from * pow(_zoom_goal / _zoom_from, share)
	zoom_to(_zoom_goal if _slide_left <= 0.0 else zoom, _zoom_around)


## The window's size sets how many screen pixels an art pixel can take: new stops and bounds.
func _fit_window() -> void:
	var window: Vector2 = Vector2(get_window().size)
	var screen_scale: float = minf(window.x / SCREEN.x, window.y / SCREEN.y)
	# Without a screen (headless tests) the game counts as shown on a 1920x1080 one.
	if DisplayServer.get_name() == "headless":
		screen_scale = 1.0
	var whole: ViewBounds = ViewBounds.new(world_rect(), SCREEN)
	pixels = PixelZoom.new(screen_scale, whole.farthest())
	bounds = ViewBounds.new(world_rect(), SCREEN, pixels.stops()[0])
	if backdrop != null:
		backdrop.fit(screen_scale)


func _on_window_resized() -> void:
	_fit_window()
	_slide_left = 0.0
	_zoom_goal = pixels.nearest(camera.zoom.x)
	zoom_to(_zoom_goal)


## Moves the middle of the view to this world point, or as near as the edges of the world allow.
func look_at_point(centre: Vector2) -> void:
	camera.position = bounds.clamp_centre(centre, camera.zoom.x)
	_follow_view()
	# The world moved under a resting pointer.
	if _mouse_known:
		hands.move(to_world(_mouse))


## Everything worth seeing: the base, the road and the whole mountain, with some room around.
func world_rect() -> Rect2:
	var left: float = crew.home_x + Camp.WEST_X - WORLD_MARGIN
	var right: float = RULES.face_x + RULES.columns * RULES.cell + WORLD_MARGIN
	var top: float = RULES.ground_y - RULES.rows * RULES.cell - WORLD_MARGIN
	return Rect2(left, top, right - left, RULES.ground_y + BELOW_GROUND - top)


## The part of the world on screen (without the screen shake).
func view_rect() -> Rect2:
	var size: Vector2 = SCREEN / camera.zoom
	return Rect2(camera.position - size / 2.0, size)


## The world point under a point on the screen.
func to_world(screen_point: Vector2) -> Vector2:
	return camera.position + (screen_point - SCREEN / 2.0) / camera.zoom


## Where a world point is on the screen.
func to_screen(world_point: Vector2) -> Vector2:
	return (world_point - camera.position) * camera.zoom + SCREEN / 2.0


## Buys the next level of `item` if the diamonds are there; a hire walks out of the tent.
func buy(item: Upgrades.Item) -> bool:
	if not upgrades.buy(item, stock):
		return false
	var door: float = crew.home_x + Camp.DOOR_X
	match item:
		Upgrades.Item.SMASHER:
			_add_smasher(door).spread = randf_range(0.0, SMASHER_SPREAD)
		Upgrades.Item.HAULER:
			_add_hauler(door)
		Upgrades.Item.BIG:
			_add_big(door).spread = randf_range(0.0, SMASHER_SPREAD)
		Upgrades.Item.GOLEM:
			# Golems are made by the factory, out of trash, and stomp out of its door.
			door = crew.home_x + Camp.FACTORY_X
			_add_golem(door).spread = randf_range(0.0, SMASHER_SPREAD)
			camp.puff_at(Vector2(Camp.FACTORY_X, -120.0), 90.0)
		Upgrades.Item.TRUCK, Upgrades.Item.DIGGER, Upgrades.Item.CATAPULT:
			# Vehicles roll out of the factory.
			door = crew.home_x + Camp.FACTORY_X
			fleet.add(item, door)
			camp.puff_at(Vector2(Camp.FACTORY_X, -120.0), 90.0)
		Upgrades.Item.TRUCK_LEVEL, Upgrades.Item.DIGGER_LEVEL, Upgrades.Item.CATAPULT_LEVEL:
			# Every vehicle of the kind shows its new level at once; the flash is where they are.
			for vehicle: Node2D in fleet.of(item):
				effects.impact(vehicle.position + Vector2(0, -60), Truck.AMBER, 120.0)
	sounds.bump(ThingKind.Stuff.METAL, 0.6)
	effects.impact(Vector2(door, RULES.ground_y - 60.0), Camp.WARM, 60.0)
	_show_counts()
	return true


## Buys the next level of a skill tree node if the diamonds are there. The whole crew cheers, and
## the base shows what was built.
func buy_node(id: StringName) -> bool:
	if not upgrades.buy_node(id, stock):
		return false
	_show_base()
	for gremlin: Gremlin in everyone():
		gremlin.flash = 0.6
		gremlin.kick(6.0)
	sounds.bump(ThingKind.Stuff.METAL, 0.8)
	_show_counts()
	return true


## Writes the game to `save_path`. False when nothing was saved.
func save() -> bool:
	return not save_path.is_empty() and SaveFile.write(save_path, save_data())


## Everything that a fresh start would not bring back: the mountain, what lies around, the
## diamonds and the percentage, what was bought, where each gremlin is and what it carries, and
## the view.
func save_data() -> Dictionary:
	var smasher_spots: PackedVector2Array = []
	for each: Smasher in smashers:
		smasher_spots.append(Vector2(each.position.x, each.spread))
	var big_spots: PackedVector2Array = []
	for each: BigGremlin in bigs:
		big_spots.append(Vector2(each.position.x, each.spread))
	var golem_spots: PackedVector2Array = []
	for each: Golem in golems:
		golem_spots.append(Vector2(each.position.x, each.spread))
	var hauler_spots: PackedFloat32Array = []
	var loads: Array = []
	for each: Hauler in haulers:
		hauler_spots.append(each.position.x)
		loads.append(each.load_ids())
	var saved: Dictionary = {
		"mountain": mountain.grid.to_save(),
		"loose": debris.to_save(),
		"stock": stock.to_save(),
		"upgrades": upgrades.to_save(),
		"smashers": smasher_spots,
		"bigs": big_spots,
		"golems": golem_spots,
		"haulers": hauler_spots,
		"loads": loads,
		"view": {"centre": camera.position, "zoom": camera.zoom.x},
		"finds": finds.to_save(),
	}
	# The vehicles: "trucks", "truck_loads", "diggers", "digger_loads", "catapults".
	saved.merge(fleet.to_save())
	return saved


## Forgets the save and starts the game afresh.
func start_over() -> void:
	if not save_path.is_empty():
		SaveFile.erase(save_path)
	# Nothing of this game may be saved again, not even on the way out.
	save_path = ""
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


## Your own hand pulled something out.
func _on_pulled(kind: ThingKind, flyer: MeshInstance2D) -> void:
	effects.impact(flyer.position, Smasher.TEAL, 46.0)
	_shake = minf(MAX_SHAKE, _shake + 1.5)
	_on_loose(kind, flyer)


## A thing came loose, by hand or by gremlin. With `land_x` it lands there (from high up).
func _on_loose(kind: ThingKind, flyer: MeshInstance2D, land_x: float = NAN) -> void:
	var id: int = flyer.get_meta(Mountain.THING, -1)
	if mountain.grid.is_clock(id):
		_on_clock_down(flyer.position)
	elif kind.heavy:
		_on_heavy_broken(kind, flyer.position)
	sounds.bump(kind.stuff, 1.0)
	debris.throw(flyer, land_x)
	finds.track(flyer)


## Only what arrives at the base counts: the press turns it into diamonds. A find in the load is
## no junk: it becomes a statue.
func _on_delivered(kinds: Array[StringName]) -> void:
	var junk: Array[StringName] = []
	for kind: StringName in kinds:
		if FindBook.kind(kind) == null:
			junk.append(kind)
	for kind: StringName in finds.arrived(kinds):
		if _add_statue(kind):
			_on_find_landed(kind)
	var worth: int = roundi(CAMP.worth_of_load(junk) * upgrades.press_factor())
	stock.deliver(kinds.size(), worth)
	income.add(worth)
	camp.press(worth)
	sounds.bump(ThingKind.Stuff.METAL, 0.5)
	_show_counts()


## A find sparkles in the mountain: a chime, and a word on where to look.
func _on_find_appeared(_at: Vector2) -> void:
	sounds.cheer(Sounds.FOUND)
	_show_note(FIND_NOTE, ERA_NOTE_AT, ERA_NOTE_SECONDS)


## The player clicked a find: confetti, and its statue helps from now on. It counts as removed
## (it never reaches the press); its statue shows once it has flown home.
func _on_find_sent_home(kind: StringName, at: Vector2) -> void:
	var confetti: Sparkle = Sparkle.confetti(at)
	world.add_child(confetti)
	stock.deliver(1, 0)
	_add_statue(kind)


## A find reached the shrine garden: its statue stands (or grows), and the builders with nothing
## to do come over to worship it.
func _on_find_landed(kind: StringName) -> void:
	shrine.raise(kind, upgrades.statues.level(kind))
	var spot: Vector2 = shrine.world_spot(kind)
	effects.impact(spot, Finds.GLOW, 140.0)
	sounds.bump(ThingKind.Stuff.METAL, 1.0)
	for builder: Builder in builders:
		builder.shrine = shrine.statue_xs()
		if not builder.is_building():
			builder.worship(spot.x)


## One more find is home: the statue's bonus counts from now on. False when nothing changed.
func _add_statue(kind: StringName) -> bool:
	if upgrades.statues.add(kind) == 0:
		return false
	var title: String = FINDS.info(kind).title
	_show_note(HOME_NOTE % [title, upgrades.statues.hint(kind)], ERA_NOTE_AT, ERA_NOTE_SECONDS)
	sounds.cheer(Sounds.FOUND)
	for gremlin: Gremlin in everyone():
		gremlin.flash = 0.6
	_show_counts()
	return true


## A big crew hits all the time, so each hit shakes the screen less.
func _on_hit(at: Vector2, by: Smasher) -> void:
	effects.impact(at, by.tint, 70.0, minf(1.0, 3.0 / sqrt(smashers.size())))
	mountain.jolt(at, HIT_JOLT * RULES.cell)
	_shake = minf(MAX_SHAKE, _shake + 3.5 / sqrt(smashers.size()))
	_heat = minf(1.0, _heat + 0.4)


## A big gremlin's hit: a deep thud, a big flash and a big shake.
func _on_big_hit(at: Vector2) -> void:
	effects.impact(at, BigGremlin.PURPLE, 190.0, minf(1.0, 2.0 / sqrt(bigs.size())))
	mountain.jolt(at, BIG_JOLT * RULES.cell)
	_shake = minf(MAX_SHAKE, _shake + BIG_SHAKE / sqrt(bigs.size()))
	_heat = minf(1.0, _heat + 0.6)
	sounds.thud(1.0)


## A golem's stomp: the ground shakes, a green ring as wide as what came loose.
func _on_stomped(at: Vector2, radius: float) -> void:
	effects.impact(at, Golem.GREEN, radius, minf(1.0, 2.0 / sqrt(golems.size())))
	mountain.jolt(at, radius + RULES.cell)
	_shake = minf(MAX_SHAKE, _shake + BIG_SHAKE / sqrt(golems.size()))
	sounds.thud(0.7)


## A mega hit: a big flash and a big shake.
func _on_mega_hit(at: Vector2) -> void:
	effects.impact(at, Smasher.TEAL.lightened(0.4), 260.0)
	mountain.jolt(at, BIG_JOLT * RULES.cell)
	_shake = minf(MAX_SHAKE, _shake + MEGA_SHAKE)
	sounds.bump(ThingKind.Stuff.WOOD, 1.0)


## With the shockwave, every punch sends out a ring as wide as its reach.
func _on_punched(at: Vector2, radius: float) -> void:
	if upgrades.has_shockwave():
		effects.impact(at, SHOCKWAVE, radius)
		_shake = minf(MAX_SHAKE, _shake + 2.5)


func _on_bonked(gremlin: Gremlin, at: Vector2) -> void:
	effects.impact(at, gremlin.tint, 56.0)
	_shake = minf(MAX_SHAKE, _shake + 3.0)


func _on_buried(at: Vector2) -> void:
	_show_note(BURIED_NOTE, to_screen(at) + Vector2(24, -50), NOTE_SECONDS)


func _on_too_heavy(at: Vector2) -> void:
	_show_note(TOO_HEAVY_NOTE, to_screen(at) + Vector2(24, -50), NOTE_SECONDS)


## The grandfather clock came down: it strikes, confetti flies, the screen shakes and every gremlin
## (builders too) drops its work to cheer for a moment. Then the game goes on.
func _on_clock_down(at: Vector2) -> void:
	effects.impact(at, HEAVY_FLASH, 420.0)
	_shake = MAX_SHAKE
	sounds.cheer(Sounds.CLOCK)
	sounds.cheer(Sounds.DONE)
	for i: int in CLOCK_CONFETTI:
		var spot: Vector2 = at + Vector2(randf_range(-160.0, 160.0), randf_range(-200.0, 0.0))
		world.add_child(Sparkle.confetti(spot))
	for gremlin: Gremlin in everyone() + builders:
		gremlin.cheer(CLOCK_CHEER_SECONDS)
	_show_note(CLOCK_NOTE, ERA_NOTE_AT, ERA_NOTE_SECONDS)


## A heavy thing broke loose: a big moment, with a flash, a thud and a word where it happened.
func _on_heavy_broken(kind: ThingKind, at: Vector2) -> void:
	effects.impact(at, HEAVY_FLASH, 220.0)
	_shake = minf(MAX_SHAKE, _shake + BIG_SHAKE)
	sounds.thud(1.0)
	_show_note(HEAVY_NOTE % kind.id, to_screen(at) + Vector2(24, -80), NOTE_SECONDS)


## A short note on the screen, at `at`, for `seconds`.
func _show_note(text: String, at: Vector2, seconds: float) -> void:
	note_label.text = text
	note_label.position = at
	note_label.visible = true
	_note_left = seconds


## The first smasher and hauler and everyone hired since, where they were when the game was saved
## (hires without a saved spot come out of the tent, golems out of the factory).
func _add_crew(saved: Dictionary) -> void:
	var door: float = crew.home_x + Camp.DOOR_X
	var smasher_spots: PackedVector2Array = saved.get("smashers", PackedVector2Array())
	for i: int in 1 + upgrades.level(Upgrades.Item.SMASHER):
		var spot: Vector2 = Vector2(SMASHER_AT if i == 0 else door, 0.0)
		if i < smasher_spots.size():
			spot = smasher_spots[i]
		elif i > 0:
			spot.y = randf_range(0.0, SMASHER_SPREAD)
		_add_smasher(spot.x).spread = spot.y
	var hauler_spots: PackedFloat32Array = saved.get("haulers", PackedFloat32Array())
	for i: int in 1 + upgrades.level(Upgrades.Item.HAULER):
		var x: float = HAULER_AT if i == 0 else door
		_add_hauler(hauler_spots[i] if i < hauler_spots.size() else x)
	var big_spots: PackedVector2Array = saved.get("bigs", PackedVector2Array())
	for i: int in upgrades.level(Upgrades.Item.BIG):
		var spot: Vector2 = Vector2(door, randf_range(0.0, SMASHER_SPREAD))
		if i < big_spots.size():
			spot = big_spots[i]
		_add_big(spot.x).spread = spot.y
	var golem_spots: PackedVector2Array = saved.get("golems", PackedVector2Array())
	for i: int in upgrades.level(Upgrades.Item.GOLEM):
		var spot: Vector2 = Vector2(crew.home_x + Camp.FACTORY_X, randf_range(0.0, SMASHER_SPREAD))
		if i < golem_spots.size():
			spot = golem_spots[i]
		_add_golem(spot.x).spread = spot.y
	fleet.load_save(saved, crew.home_x + Camp.FACTORY_X)
	smasher = smashers[0]
	hauler = haulers[0]


## Lays down again what lay around and puts back on the haulers what they carried.
func _load_loose(saved: Dictionary) -> void:
	var loose: Dictionary = saved.get("loose", {})
	var ids: PackedInt32Array = loose.get("ids", PackedInt32Array())
	var spots: PackedVector2Array = loose.get("spots", PackedVector2Array())
	var turns: PackedFloat32Array = loose.get("turns", PackedFloat32Array())
	for i: int in mini(ids.size(), mini(spots.size(), turns.size())):
		if _is_thing(ids[i]):
			var node: MeshInstance2D = mountain.drawing_of(ids[i])
			node.position = spots[i]
			node.rotation = turns[i]
			debris.lay(node)
			finds.track(node)
	var loads: Array = saved.get("loads", [])
	for i: int in mini(loads.size(), haulers.size()):
		var load_ids: PackedInt32Array = loads[i]
		for id: int in load_ids:
			if _is_thing(id):
				var node: MeshInstance2D = mountain.drawing_of(id)
				haulers[i].carry_again(node)
				finds.track(node)
	fleet.load_loads(saved, mountain.drawing_of, finds.track, _is_thing)
	finds.forget_lost()


func _is_thing(id: int) -> bool:
	return id >= 0 and id < RULES.columns * RULES.rows


func _add_smasher(x: float) -> Smasher:
	var gremlin: Smasher = Smasher.new(mountain, crew, upgrades)
	gremlin.knocked.connect(_on_loose)
	gremlin.hit.connect(_on_hit.bind(gremlin))
	gremlin.mega_hit.connect(_on_mega_hit)
	smashers.append(gremlin)
	_place(gremlin, x)
	return gremlin


func _add_hauler(x: float) -> Hauler:
	var gremlin: Hauler = Hauler.new(debris, crew, upgrades)
	# With nothing to carry it waits at the foot of the mountain, where the work comes from.
	gremlin.wait_x = HAULER_AT
	gremlin.delivered.connect(_on_delivered)
	haulers.append(gremlin)
	_place(gremlin, x)
	return gremlin


func _add_big(x: float) -> BigGremlin:
	var gremlin: BigGremlin = BigGremlin.new(mountain, crew, upgrades)
	gremlin.knocked.connect(_on_loose)
	gremlin.hit.connect(_on_big_hit)
	gremlin.stepped.connect(_on_heavy_step)
	bigs.append(gremlin)
	_place(gremlin, x)
	return gremlin


func _add_golem(x: float) -> Golem:
	var gremlin: Golem = Golem.new(mountain, crew, upgrades)
	gremlin.knocked.connect(_on_loose)
	gremlin.stomped.connect(_on_stomped)
	gremlin.stepped.connect(_on_heavy_step)
	golems.append(gremlin)
	_place(gremlin, x)
	return gremlin


## A bear's or golem's heavy step shakes the ground a little.
func _on_heavy_step(_at: Vector2) -> void:
	_shake = minf(MAX_SHAKE, _shake + STEP_SHAKE / sqrt(bigs.size() + golems.size()))


## The arm let go: a creak of wood and a puff.
func _on_flung(at: Vector2) -> void:
	sounds.bump(ThingKind.Stuff.WOOD, 1.0)
	effects.impact(at, Catapult.WOOD, 60.0, 0.5)


## A daredevil came down on the mountain: a red blast as wide as the crater, a deep thud and the
## whole screen shakes.
func _on_blasted(at: Vector2, radius: float) -> void:
	effects.impact(at, Daredevil.RED, radius * 1.6)
	_shake = MAX_SHAKE
	_heat = 1.0
	sounds.thud(1.0)


## A full truck leaves the pile: a honk.
func _on_truck_set_off(_at: Vector2) -> void:
	sounds.honk()


## A digger's bucket came out of the pile: a puff of dust and a rattle.
func _on_scooped(at: Vector2) -> void:
	effects.impact(at, Digger.YELLOW, 50.0, 0.5)
	sounds.bump(ThingKind.Stuff.METAL, 0.4)


## Every hired gremlin: the ones things can bonk and the golems.
func everyone() -> Array[Gremlin]:
	var all: Array[Gremlin] = bonks.gremlins.duplicate()
	all.append_array(golems)
	return all


func _place(gremlin: Gremlin, x: float) -> void:
	gremlin.floor_y = RULES.ground_y + GREMLIN_DEPTH - Lanes.rise(Lanes.of(gremlin))
	gremlin.position = Vector2(x, gremlin.floor_y)
	world.add_child(gremlin)
	# In front of the mountain, in its lane, behind the hands and the sparks.
	lanes.put(gremlin, Lanes.of(gremlin))
	gremlin.kick(8.0)
	# Things coming down never bonk a golem.
	if not gremlin is Golem:
		bonks.gremlins.append(gremlin)
	var crowd: Array[Gremlin] = everyone()
	var glow: float = minf(1.0, sqrt(FULL_GLOW_CREW / crowd.size()))
	for each: Gremlin in crowd:
		each.brightness = glow


## Tells the mountain and the crew what is in view and how far away it is.
func _follow_view() -> void:
	var zoom: float = camera.zoom.x
	var near: bool = pixels.is_near(zoom)
	mountain.set_view(view_rect(), near)
	effects.view = view_rect()
	hands.zoom = zoom
	finds.zoom = zoom
	Gremlin.dot_size = Gremlin.DOT_PIXELS / zoom
	Gremlin.look = (
		Gremlin.Look.NEAR
		if zoom >= FACE_ZOOM
		else Gremlin.Look.MIDDLE if near else Gremlin.Look.FAR
	)


func _show_counts() -> void:
	var share: String = Percent.text(stock.arrived, RULES.total_things)
	percent_label.text = "Mountain removed: " + share
	diamonds_label.text = Short.number(stock.diamonds)
	rate_label.text = Income.rate_words(income.rate())
	var home: int = upgrades.statues.count()
	statues_label.text = "Statues %d / %d" % [home, FINDS.order.size()]
	statues_panel.visible = home > 0
	menus.refresh()


## The base shows what the skill tree built: a bigger press, lanterns, the buildings standing or
## being put up, and as many builders as the era brings.
func _show_base() -> void:
	camp.press_level = upgrades.tree.built(&"press")
	camp.lanterns = upgrades.tree.built(&"lanterns")
	camp.sync(upgrades.tree)
	while builders.size() < SHOP.builders_in(upgrades.tree.era()):
		_add_builder()


## The builders hammer at what is being built, spread over each building; with nothing to build
## they live their little lives.
func _send_builders() -> void:
	var sites: Array[BuildSite] = camp.sites_being_built()
	for i: int in builders.size():
		if sites.is_empty():
			builders[i].site_x = NAN
			continue
		var site: BuildSite = sites[i % sites.size()]
		var per_site: int = ceili(float(builders.size()) / sites.size())
		var box: Rect2 = site.box()
		var share: float = (floorf(float(i) / sites.size()) + 0.5) / per_site
		var left: float = camp.position.x + site.position.x + box.position.x * site.scale.x
		builders[i].site_x = left + box.size.x * site.scale.x * share


## A level of a building stands now. A new era is a big moment: the whole crew cheers and every
## branch of the tree opens its next tier.
func _on_built(id: StringName) -> void:
	_show_base()
	var each: SkillNode = upgrades.tree.node(id)
	for gremlin: Gremlin in everyone() + builders:
		gremlin.flash = 0.6
		gremlin.kick(6.0)
	if each.effect == &"era":
		var era: int = upgrades.tree.era()
		_show_note(ERA_NOTE % [SkillTree.ERA_NAMES[era], era], ERA_NOTE_AT, ERA_NOTE_SECONDS)
		sounds.cheer(Sounds.DONE)
	else:
		sounds.bump(ThingKind.Stuff.WOOD, 1.0)
	_show_counts()


func _on_hammered(at: Vector2) -> void:
	effects.impact(at, Builder.PINK, 30.0, 0.5)
	sounds.bump(ThingKind.Stuff.WOOD, 0.35)


## A pink builder comes out of the tent.
func _add_builder() -> Builder:
	var builder: Builder = Builder.new(crew, upgrades)
	builder.home_x = crew.home_x
	builder.fire_x = crew.home_x + Camp.FIRE_X
	builder.woodpile_x = crew.home_x + Camp.WOODPILE_X
	builder.stroll = Vector2(Camp.STROLL_WEST, Camp.WOODPILE_X + 200.0)
	builder.floor_y = RULES.ground_y + GREMLIN_DEPTH
	builder.position = Vector2(crew.home_x + Camp.DOOR_X, builder.floor_y)
	builder.brightness = BUILDER_BRIGHTNESS
	builder.hammered.connect(_on_hammered)
	builder.shrine = shrine.statue_xs()
	builder.offered.connect(shrine.offer)
	world.add_child(builder)
	lanes.put(builder, Lanes.Lane.MIDDLE)
	builder.kick(8.0)
	builders.append(builder)
	return builder


func _toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


## The panels and texts of the screen; the menus and the settings go on top of them.
func _build_hud() -> void:
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyle.dress(hud)
	_ui.add_child(hud)
	var corner: VBoxContainer = VBoxContainer.new()
	corner.position = HUD_MARGIN
	corner.add_theme_constant_override("separation", 10)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(corner)
	title_label = MenuStyle.label(TITLE, MenuStyle.TEXT_SIZE, MenuStyle.GOLD)
	corner.add_child(title_label)
	var money: HBoxContainer = _row(&"diamond")
	diamonds_label = MenuStyle.label("", MenuStyle.HUGE_SIZE, MenuStyle.DIAMOND)
	diamonds_label.size_flags_vertical = Control.SIZE_SHRINK_END
	money.add_child(diamonds_label)
	rate_label = MenuStyle.label("", MenuStyle.TEXT_SIZE, MenuStyle.GREY)
	# On the money's baseline: lifted by what hangs below the bigger letters' baseline.
	rate_label.size_flags_vertical = Control.SIZE_SHRINK_END
	var lift: StyleBoxEmpty = StyleBoxEmpty.new()
	lift.content_margin_bottom = (
		(MenuStyle.HUGE_SIZE - MenuStyle.TEXT_SIZE) * (PixelFont.HEIGHT - PixelArt.FONT_ASCENT)
		/ float(PixelFont.HEIGHT)
	)
	rate_label.add_theme_stylebox_override("normal", lift)
	money.add_child(rate_label)
	corner.add_child(_panel_of(money))
	var statues: HBoxContainer = _row(&"statue")
	statues_label = MenuStyle.label("", MenuStyle.BIG_SIZE, MenuStyle.GOLD)
	statues.add_child(statues_label)
	statues_panel = _panel_of(statues)
	statues_panel.visible = false
	corner.add_child(statues_panel)
	fps_label = MenuStyle.label("")
	fps_label.visible = false
	corner.add_child(fps_label)
	percent_label = MenuStyle.label("", MenuStyle.BIG_SIZE)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var percent: PanelContainer = MenuStyle.panel(percent_label)
	percent.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	percent.custom_minimum_size = Vector2(PERCENT_WIDTH, 0)
	percent.position = Vector2((SCREEN.x - PERCENT_WIDTH) / 2.0, HUD_MARGIN.y)
	hud.add_child(percent)
	var bottom: VBoxContainer = VBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = HUD_MARGIN.x
	bottom.offset_top = -HUD_MARGIN.y
	bottom.offset_bottom = -HUD_MARGIN.y
	bottom.add_child(MenuStyle.label(HELP))
	hud.add_child(bottom)
	note_label = MenuStyle.label("", MenuStyle.BIG_SIZE)
	note_label.visible = false
	hud.add_child(note_label)


## A row with an icon in front.
func _row(icon: StringName) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture: TextureRect = MenuStyle.icon_rect(icon)
	row.add_child(picture)
	return row


func _panel_of(inside: Control) -> PanelContainer:
	var made: PanelContainer = MenuStyle.panel(inside, &"panel", Vector2(16, 6))
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return made
