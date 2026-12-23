class_name Main
extends Node2D
## A massive mountain of lost things at dusk. You knock things loose by hand, a raccoon crew
## smash along and carry it all home, and what rested on a removed thing falls.

const TITLE: String = "Lost & Found Mountain"
const RULES: MountainRules = preload("res://data/mountain_rules.tres")
const SCREEN: Vector2 = Vector2(1920, 1080)
const CREW: CrewRules = preload("res://data/crew_rules.tres")
const SHOP: ShopRules = preload("res://data/shop_rules.tres")
const TREE: TreeRules = preload("res://data/skill_tree.tres")
const CAMP: CampRules = preload("res://data/camp_rules.tres")
const FINDS: FindRules = preload("res://data/finds.tres")
const PIT: PitRules = preload("res://data/pit_rules.tres")
## Where the first two gremlins start, and how far below the ground line they walk.
const SMASHER_AT: float = 300.0
const HAULER_AT: float = 220.0
const GREMLIN_DEPTH: float = 12.0
## The things this many cells around a hit jump (spec 05 §7); around a big hit, a mega hit.
const HIT_JOLT: float = 1.6
const BIG_JOLT: float = 3.2
## Hired smashers wait up to this much further back, so that a big crew spreads out.
const SMASHER_SPREAD: float = 170.0
## Drawn before the crew's dots (Gremlin.DOT_Z), so that the dots show in front of them.
const BEHIND_DOTS_Z: int = -2
const NOTE_SECONDS: float = 1.6
const BURIED_NOTE: String = "Buried! Dig to it first."
const TOO_HEAVY_NOTE: String = "A big thing! Every punch cracks it. A bear or a drill breaks it fast."
## A heavy thing that breaks (or comes loose whole) flashes big in this colour and bursts into this
## many chips of its own colour. A crack that does not break it yet: a small flash this big.
const HEAVY_FLASH: Color = Color("#ffb347")
const HEAVY_CHIPS: int = 26
const CRACK_FLASH_SIZE: float = 60.0
## The grandfather clock is down: the first big moment. The whole crew cheers this long.
const CLOCK_NOTE: String = "The grandfather clock is down! The whole crew cheers."
const CLOCK_CHEER_SECONDS: float = 3.5
const CLOCK_CONFETTI: int = 5
## Shown when the building of a new era stands.
const ERA_NOTE: String = "The %s is built! Era %d: every branch of the skill tree grows."
const ERA_NOTE_AT: Vector2 = Vector2(420, 200)
const ERA_NOTE_SECONDS: float = 6.0
## Shown when a find turns up (when one comes home, `FindToast` says so).
const FIND_NOTE: String = "Something sparkles in the mountain! Click it to send it home."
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
## The ring of your shockwave.
const SHOCKWAVE: Color = Color("#ffd23f")
## How wide the puff of a click on empty air grows.
const PUFF_SIZE: float = 18.0
const HELP: String = (
	"Hold left mouse on a thing to knock it loose  ·  C crew  ·  T skill tree  ·  M machines (or click one)  ·  "
	+ "S statues\n"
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
## Levelling the machines up and clicking them (spec 08 §5).
var yard: MachineYard
## Sending raccoons away and pinning them to levels (spec 07 §10).
var crew_control: CrewControl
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
## Things knocked loose in all, by hand, crew or vehicle (the flow bar, `Flow`).
var loosened: int = 0
## Who knocked loose and carried how much (the Work page).
var work: WorkLog = WorkLog.new()
var menus: Menus
var effects: Effects
var camp: Camp
## The statues of the finds that came home, and the finds out in the world.
var shrine: Shrine
var finds: Finds
var debris: Debris
var bonks: Bonks
## The quarry's levels and the ladders in the shaft (spec 06 §4), and what draws them.
var pit: Pit
var lifts: Lifts
var shaft: Shaft
## The conveyor belts home and along the levels (spec 06 §5), and what draws them.
var belts: Belts
var conveyors: Conveyors
## Never stuck (spec 06 §7): idle workers move on, the hints, the "Next" line.
var guide: Guide
## What every purchase brought, in small rising words (spec 08b §3).
var payoff: PayoffFloats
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
## Everything on the screen above the world; its labels, for short.
var hud: Hud
var title_label: Label
var percent_label: Label
var diamonds_label: Label
var rate_label: Label
var statues_label: Label
var statues_panel: PanelContainer
var note_label: Label
var fps_label: Label
var settings: SettingsCorner
## The Foreman, who explains the start and each big step once (spec 07 §9).
var mascot: Mascot
## Where the game is saved; empty: nothing is saved or loaded. The real game uses
## `SaveFile.PATH`; a test sets its own file before the scene enters the tree.
var save_path: String = ""

## The dusk sky behind the world and the ground under it.
var backdrop: Backdrop
## Bears and golems at the back, raccoons in the middle, vehicles in front.
var lanes: Lanes
## How much the world shakes; the settings' slider sets its strength (spec 07 choice 4A).
var shake: ScreenShake = ScreenShake.new()
## Seconds until the crew is spread over the depths again.
var spread_left: float = 0.0
var _ui: CanvasLayer = CanvasLayer.new()
var _note_left: float = 0.0
var _menu_refresh_left: float = 0.0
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
	shake.load_save(saved.get("settings", {}))
	upgrades.load_save(saved.get("upgrades", {}))
	add_child(world)
	Gremlin.look = Gremlin.Look.NEAR
	_fit_window()
	get_window().size_changed.connect(_on_window_resized)
	camera.position = SCREEN / 2.0
	add_child(camera)
	mountain = Mountain.new(RULES)
	mountain.slid.connect(_on_slid)
	mountain.cracked.connect(_on_cracked)
	saved = OldSave.converted(saved, mountain.grid)
	if saved.has("mountain") and not mountain.grid.load_save(saved["mountain"]):
		push_warning("The saved mountain does not fit this one; it starts untouched.")
	pit = Pit.new(PIT, RULES, upgrades)
	pit.load_save(saved.get("ladders", []))
	Gremlin.pit = pit
	lifts = Lifts.new(pit)
	Gremlin.lifts = lifts
	spread_left = PIT.spread_seconds
	mountain.grid.shaft_bottom = pit.shaft_bottom()
	mountain.view = view_rect()
	backdrop = Backdrop.new(RULES.ground_y, crew.home_x, pit, mountain.grid)
	for each: Node2D in [backdrop, mountain, backdrop.road]:
		world.add_child(each)
	backdrop.fit(pixels.screen_scale)
	shaft = Shaft.new(pit, lifts, mountain.grid)
	world.add_child(shaft)
	belts = Belts.new(pit, lifts, mountain.grid, crew.home_x + Camp.PRESS_X)
	Gremlin.belts = belts
	shaft.belts = belts
	conveyors = Conveyors.new(belts)
	conveyors.delivered.connect(_on_delivered)
	world.add_child(conveyors)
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
	for behind: CanvasItem in [backdrop, mountain, backdrop.road, shaft, conveyors, camp, shrine]:
		behind.z_index = BEHIND_DOTS_Z
	debris = Debris.new(RULES.ground_y, crew.home_x + 90.0)
	debris.pit = pit
	debris.grid = mountain.grid
	debris.belts = belts
	shaft.debris = debris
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
	fleet.set_off.connect(func(_at: Vector2) -> void: sounds.honk())
	fleet.scooped.connect(_on_scooped)
	fleet.knocked.connect(_on_loose)
	fleet.flung.connect(_on_flung)
	fleet.blasted.connect(_on_blasted)
	_add_crew(saved)
	hands = Hands.new(mountain, upgrades, debris, crew)
	hands.belts = belts
	world.add_child(hands)
	_show_base()
	effects = Effects.new()
	world.add_child(effects)
	sounds = Sounds.new()
	add_child(sounds)
	hands.grabbed.connect(func(kind: ThingKind) -> void: sounds.bump(kind.stuff, 0.3))
	hands.pulled.connect(_on_pulled)
	hands.buried.connect(_on_hand_note.bind(BURIED_NOTE))
	hands.too_heavy.connect(_on_hand_note.bind(TOO_HEAVY_NOTE))
	hands.noted.connect(_on_hand_note)
	hands.threw.connect(func(_count: int) -> void: sounds.bump(ThingKind.Stuff.METAL, 0.4))
	hands.delivered.connect(_on_delivered)
	hands.punched.connect(_on_punched)
	hands.puffed.connect(_on_puffed)
	add_child(_ui)
	hud = Hud.new(TITLE, HELP)
	_ui.add_child(hud)
	title_label = hud.title_label
	percent_label = hud.percent_label
	diamonds_label = hud.diamonds_label
	rate_label = hud.rate_label
	statues_label = hud.statues_label
	statues_panel = hud.statues_panel
	note_label = hud.note_label
	fps_label = hud.fps_label
	# Under the menus; a save from before the Foreman has no "foreman": he explains only what is new.
	mascot = Mascot.new()
	mascot.tree = upgrades.tree
	mascot.line_seconds = Guide.RULES.foreman_line_seconds
	mascot.talk.load_save(
		saved.get("foreman", {}), not saved.is_empty() and not saved.has("foreman")
	)
	hud.add_child(mascot)
	menus = Menus.new(upgrades, income, stock)
	mascot.blocked = menus.is_open
	menus.item_chosen.connect(buy)
	menus.node_chosen.connect(buy_node)
	yard = MachineYard.new(self)
	crew_control = CrewControl.new(self)
	work.load_save(saved.get("work", {}))
	work.watch_rest(hands, finds, fleet)
	hud.statues_clicked.connect(menus.open.bind(Menus.Page.STATUES))
	hud.find_toast.clicked.connect(menus.open.bind(Menus.Page.STATUES))
	hud.add_child(menus)
	guide = Guide.new(self)
	settings = SettingsCorner.new()
	settings.start_over.connect(start_over)
	settings.show_shake(shake.strength)
	settings.shake_changed.connect(func(strength: float) -> void: shake.strength = strength)
	settings.show_foreman(mascot.talk.on)
	settings.foreman_changed.connect(mascot.set_on)
	hud.add_child(settings)
	settings.pin_bottom_right(30.0)
	GameSave.load_loose(self, saved)
	add_child(guide)
	payoff = PayoffFloats.new(self)
	add_child(payoff)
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
	upgrades.machines.tick(delta)
	camp.sync(upgrades.tree)
	yard.lay_road()
	pit.tick(delta)
	lifts.tick(delta)
	belts.tick(delta)
	work.tick(delta, lifts, belts)
	press_overflow()
	mountain.grid.shaft_bottom = pit.shaft_bottom()
	spread_left -= delta
	if spread_left <= 0.0:
		spread_left = PIT.spread_seconds
		spread_crew()
	_send_builders()
	_menu_refresh_left -= delta
	if _menu_refresh_left <= 0.0:
		_menu_refresh_left = MENU_REFRESH_SECONDS
		rate_label.text = Income.rate_words(income.rate())
		menus.refresh()
	_note_left = maxf(_note_left - delta, 0.0)
	note_label.visible = _note_left > 0.0
	world.position = shake.tick(delta)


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
			SettingsCorner.toggle_fullscreen()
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
			# A click on the museum or its statues shows the statue list.
			if click.pressed and shrine.contains(to_world(click.position)):
				menus.open(Menus.Page.STATUES)
				return
			if click.pressed and yard.click(to_world(click.position)):
				return
			if click.pressed:
				hands.press(to_world(click.position))
			else:
				hands.release()
		MOUSE_BUTTON_RIGHT:
			_dragging = click.pressed
		# Never the world behind a menu (spec 08b §7): a list passes the wheel on at its ends.
		MOUSE_BUTTON_WHEEL_UP:
			if click.pressed and not menus.is_open():
				step_zoom(false, click.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if click.pressed and not menus.is_open():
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
	var bottom: float = RULES.ground_y + RULES.pit_rows * RULES.cell + BELOW_GROUND
	return Rect2(left, top, right - left, bottom - top)


## The part of the world on screen (without the screen shake).
func view_rect() -> Rect2:
	return Rect2(camera.position - SCREEN / camera.zoom / 2.0, SCREEN / camera.zoom)


## The world point under a point on the screen.
func to_world(screen_point: Vector2) -> Vector2:
	return camera.position + (screen_point - SCREEN / 2.0) / camera.zoom


## Where a world point is on the screen.
func to_screen(world_point: Vector2) -> Vector2:
	return (world_point - camera.position) * camera.zoom + SCREEN / 2.0


## Buys the next level of `item` if the diamonds are there; new hires and vehicles walk or roll out.
func buy(item: Upgrades.Item) -> bool:
	var had: int = upgrades.level(item)
	if not upgrades.buy(item, stock):
		return false
	var door: float = crew.home_x + Camp.DOOR_X
	for i: int in upgrades.level(item) - had:  # A group of hires walks out together.
		match item:
			Upgrades.Item.SMASHER:
				_add_smasher(door).spread = randf_range(0.0, SMASHER_SPREAD)
			Upgrades.Item.HAULER:
				_add_hauler(door)
			Upgrades.Item.BIG:
				_add_big(door).spread = randf_range(0.0, SMASHER_SPREAD)
			Upgrades.Item.GOLEM:
				door = crew.home_x + Camp.FACTORY_X
				_add_golem(door).spread = randf_range(0.0, SMASHER_SPREAD)
				camp.puff_at(Vector2(Camp.FACTORY_X, -120.0), 90.0)
			Upgrades.Item.TRUCK, Upgrades.Item.DIGGER, Upgrades.Item.CATAPULT:
				door = crew.home_x + Camp.FACTORY_X
				fleet.add(item, door)
				camp.puff_at(Vector2(Camp.FACTORY_X, -120.0), 90.0)
			Upgrades.Item.TRUCK_LEVEL, Upgrades.Item.DIGGER_LEVEL, Upgrades.Item.CATAPULT_LEVEL:
				# Every vehicle of the kind shows its new level at once.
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
	sounds.bump(ThingKind.Stuff.METAL, 0.8)
	_show_counts()
	return true


## Writes the game to `save_path`. False when nothing was saved.
func save() -> bool:
	return not save_path.is_empty() and SaveFile.write(save_path, save_data())


## Everything that a fresh start would not bring back (`GameSave`).
func save_data() -> Dictionary:
	return GameSave.data_of(self)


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
	shake.kick(ScreenShake.FIST)
	_on_loose(kind, flyer)


## A thing came loose, by hand or by gremlin. With `land_x` it lands there (from high up).
func _on_loose(kind: ThingKind, flyer: MeshInstance2D, land_x: float = NAN) -> void:
	loosened += 1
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


## Keeps the number of loose things under `MountainRules.most_loose` (spec 07 §4): the ones lying
## longest that no hauler goes for are pressed at once, as if hauled home, so the counter and the
## diamonds lose nothing.
func press_overflow() -> void:
	var most: int = mountain.grid.rules.most_loose
	if most <= 0 or debris.count() <= most:
		return
	var kinds: Array[StringName] = []
	for node: MeshInstance2D in debris.take_oldest(debris.count() - Debris.press_goal(most)):
		kinds.append(node.get_meta(Debris.KIND, &""))
		node.queue_free()
	if not kinds.is_empty():
		_on_delivered(kinds)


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


## A find reached the shrine garden: its statue stands (or grows), a message at the top says what
## it gives, and the builders with nothing to do come over to worship it.
func _on_find_landed(kind: StringName) -> void:
	shrine.raise(kind, upgrades.statues.level(kind))
	var spot: Vector2 = shrine.world_spot(kind)
	effects.impact(spot, Finds.GOLD, 140.0)
	sounds.bump(ThingKind.Stuff.METAL, 1.0)
	hud.find_toast.show_find(kind, FINDS.info(kind).title, upgrades.statues.hint(kind))
	for builder: Builder in builders:
		builder.shrine = shrine.statue_xs()
		if not builder.is_building():
			builder.worship(spot.x)


## One more find is home: the statue's bonus counts from now on. False when nothing changed.
func _add_statue(kind: StringName) -> bool:
	if upgrades.statues.add(kind) == 0:
		return false
	sounds.cheer(Sounds.FOUND)
	_show_counts()
	return true


## A crew's hit barely shakes the screen, a big crew's each hit even less.
func _on_hit(at: Vector2, by: Smasher) -> void:
	effects.impact(at, by.tint, 70.0, minf(1.0, 3.0 / sqrt(smashers.size())))
	mountain.jolt(at, HIT_JOLT * RULES.cell)
	shake.kick_crowd(ScreenShake.CREW_HIT, smashers.size())


## A bear's hit: a deep thud, a big flash and a little shake.
func _on_big_hit(at: Vector2) -> void:
	effects.impact(at, BigGremlin.PURPLE, 190.0, minf(1.0, 2.0 / sqrt(bigs.size())))
	mountain.jolt(at, BIG_JOLT * RULES.cell)
	shake.kick_crowd(ScreenShake.BEAR_HIT, bigs.size())
	sounds.thud(1.0)


## A golem's stomp or landing in the shaft: the ground shakes, a green ring as wide as what came loose.
func _on_stomped(at: Vector2, radius: float) -> void:
	effects.impact(at, Golem.GREEN, radius, minf(1.0, 2.0 / sqrt(golems.size())))
	mountain.jolt(at, radius + RULES.cell)
	shake.kick_crowd(ScreenShake.STOMP, golems.size())
	sounds.thud(0.7)


## A smasher's mega hit: a big flash and a little shake.
func _on_mega_hit(at: Vector2) -> void:
	effects.impact(at, Smasher.TEAL.lightened(0.4), 260.0)
	mountain.jolt(at, BIG_JOLT * RULES.cell)
	shake.kick_crowd(ScreenShake.MEGA_HIT, smashers.size())
	sounds.bump(ThingKind.Stuff.WOOD, 1.0)


## With the shockwave, every punch sends out a ring as wide as its reach.
func _on_punched(at: Vector2, radius: float) -> void:
	if upgrades.tree.levels_of(&"shockwave") > 0:
		effects.impact(at, SHOCKWAVE, radius)
		shake.kick(ScreenShake.SHOCKWAVE)


## A click on empty air: a small puff of dust and nothing else.
func _on_puffed(at: Vector2) -> void:
	effects.impact(at, Effects.DUST, PUFF_SIZE, 0.3)


func _on_bonked(gremlin: Gremlin, at: Vector2) -> void:
	effects.impact(at, gremlin.tint, 56.0)
	shake.kick(ScreenShake.BONK)


## Your fist can't take what it points at: a word about why, next to the pointer.
func _on_hand_note(at: Vector2, note: String) -> void:
	_show_note(note, to_screen(at) + Vector2(24, -50), NOTE_SECONDS)


## The grandfather clock came down: it strikes, confetti flies, the screen shakes and every gremlin
## (builders too) drops its work to cheer for a moment. Then the game goes on.
func _on_clock_down(at: Vector2) -> void:
	effects.impact(at, HEAVY_FLASH, 420.0)
	shake.full()
	sounds.cheer(Sounds.CLOCK)
	sounds.cheer(Sounds.DONE)
	for i: int in CLOCK_CONFETTI:
		var spot: Vector2 = at + Vector2(randf_range(-160.0, 160.0), randf_range(-200.0, 0.0))
		world.add_child(Sparkle.confetti(spot))
	for gremlin: Gremlin in everyone() + builders:
		gremlin.cheer(CLOCK_CHEER_SECONDS)
	_show_note(CLOCK_NOTE, ERA_NOTE_AT, ERA_NOTE_SECONDS)


## A heavy thing cracked (spec 07 §6): a small orange flash and a knock; when that broke it into
## junk, the big moment. The clock's big moment is when it comes down (`_on_clock_down`).
func _on_cracked(at: Vector2, kind: ThingKind, broke: bool) -> void:
	if broke and kind.id != &"clock":
		_on_heavy_broken(kind, at)
		return
	effects.impact(at, HEAVY_FLASH, CRACK_FLASH_SIZE, 0.5)
	sounds.bump(kind.stuff, 0.6)


## A heavy thing broke (or came loose whole): a big moment: it bursts into chips with a flash and a
## thud. No words (spec 08 §7): you see it.
func _on_heavy_broken(kind: ThingKind, at: Vector2) -> void:
	effects.impact(at, HEAVY_FLASH, 220.0)
	effects.burst(at, kind.colors[0], HEAVY_CHIPS)
	shake.kick(ScreenShake.HEAVY)
	sounds.thud(1.0)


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
	var deepest: int = pit.levels() - 1
	Foreman.put_on_levels(smashers, saved.get("smasher_levels", PackedInt32Array()), deepest)
	Foreman.put_on_levels(haulers, saved.get("hauler_levels", PackedInt32Array()), deepest)
	var big_spots: PackedVector2Array = saved.get("bigs", PackedVector2Array())
	for i: int in upgrades.level(Upgrades.Item.BIG):
		var spot: Vector2 = Vector2(door, randf_range(0.0, SMASHER_SPREAD))
		if i < big_spots.size():
			spot = big_spots[i]
		_add_big(spot.x).spread = spot.y
	Foreman.put_on_levels(bigs, saved.get("big_levels", PackedInt32Array()), deepest)
	var golem_spots: PackedVector2Array = saved.get("golems", PackedVector2Array())
	for i: int in upgrades.level(Upgrades.Item.GOLEM):
		var spot: Vector2 = Vector2(crew.home_x + Camp.FACTORY_X, randf_range(0.0, SMASHER_SPREAD))
		if i < golem_spots.size():
			spot = golem_spots[i]
		_add_golem(spot.x).spread = spot.y
	Foreman.put_on_levels(golems, saved.get("golem_levels", PackedInt32Array()), deepest)
	fleet.load_save(saved, crew.home_x + Camp.FACTORY_X)
	smasher = smashers[0]
	hauler = haulers[0]


## Spreads the smashers, haulers, bears and golems over the open levels of the pit a little more (`Foreman`).
func spread_crew() -> void:
	var reach: int = crew.reach_rows
	Foreman.spread(pit, mountain.grid, debris, smashers, haulers, reach, bigs, lifts, golems)


func _add_smasher(x: float) -> Smasher:
	var gremlin: Smasher = Smasher.new(mountain, crew, upgrades)
	gremlin.hit.connect(_on_hit.bind(gremlin))
	gremlin.mega_hit.connect(_on_mega_hit)
	smashers.append(gremlin)
	_put_to_work(gremlin, x)
	return gremlin


func _add_hauler(x: float) -> Hauler:
	var gremlin: Hauler = Hauler.new(debris, crew, upgrades, mountain)
	# With nothing to carry or dig it waits at the foot of the mountain, where the work comes from.
	gremlin.wait_x = HAULER_AT
	gremlin.pawed.connect(func(at: Vector2) -> void: effects.impact(at, Hauler.ORANGE, 40.0, 0.5))
	haulers.append(gremlin)
	_put_to_work(gremlin, x)
	return gremlin


func _add_big(x: float) -> BigGremlin:
	var gremlin: BigGremlin = BigGremlin.new(mountain, crew, upgrades)
	gremlin.hit.connect(_on_big_hit)
	gremlin.stepped.connect(_on_heavy_step)
	bigs.append(gremlin)
	_put_to_work(gremlin, x)
	return gremlin


func _add_golem(x: float) -> Golem:
	var gremlin: Golem = Golem.new(mountain, crew, upgrades)
	gremlin.stomped.connect(_on_stomped)
	gremlin.packed.connect(_on_scooped)
	gremlin.landed.connect(_on_stomped)
	gremlin.stepped.connect(_on_heavy_step)
	golems.append(gremlin)
	_put_to_work(gremlin, x)
	return gremlin


## Everyone knocks things loose and carries, whatever there is more of (spec 08b §4).
func _put_to_work(gremlin: Carrier, x: float) -> void:
	gremlin.connect(&"knocked", _on_loose)
	gremlin.debris = debris
	gremlin.delivered.connect(_on_delivered)
	_place(gremlin, x)


## A bear's or golem's heavy step shakes the ground a little.
func _on_heavy_step(_at: Vector2) -> void:
	shake.kick_crowd(ScreenShake.STEP, bigs.size() + golems.size())


## The arm let go: a creak of wood and a puff.
func _on_flung(at: Vector2) -> void:
	sounds.bump(ThingKind.Stuff.WOOD, 1.0)
	effects.impact(at, Catapult.WOOD, 60.0, 0.5)


## A big slide shakes the screen once, when it can be seen.
func _on_slid(at: Vector2) -> void:
	if view_rect().has_point(at):
		shake.kick(ScreenShake.SLIDE)


## A daredevil came down on the mountain: a red blast as wide as the crater, a deep thud and the
## whole screen shakes.
func _on_blasted(at: Vector2, radius: float) -> void:
	effects.impact(at, Daredevil.RED, radius * 1.6)
	shake.full()
	sounds.thud(1.0)


## A digger's bucket came out of the pile, or a golem stamped a bundle of it: a puff of dust and a rattle.
func _on_scooped(at: Vector2) -> void:
	effects.impact(at, Digger.YELLOW, 50.0, 0.5)
	sounds.bump(ThingKind.Stuff.METAL, 0.4)


## Every hired gremlin: the ones things can bonk and the golems.
func everyone() -> Array[Gremlin]:
	var all: Array[Gremlin] = bonks.gremlins.duplicate()
	all.append_array(golems)
	return all


func _place(gremlin: Gremlin, x: float) -> void:
	gremlin.walk_depth = GREMLIN_DEPTH - Lanes.rise(Lanes.of(gremlin))
	gremlin.floor_y = RULES.ground_y + gremlin.walk_depth
	gremlin.position = Vector2(x, gremlin.floor_y)
	world.add_child(gremlin)
	# In front of the mountain, in its lane, behind the hands and the sparks.
	lanes.put(gremlin, Lanes.of(gremlin))
	work.watch_worker(gremlin)
	# Things coming down never bonk a golem.
	if not gremlin is Golem:
		bonks.gremlins.append(gremlin)


## Tells the mountain and the crew what is in view and how far away it is.
func _follow_view() -> void:
	var zoom: float = camera.zoom.x
	var near: bool = pixels.is_near(zoom)
	mountain.set_view(view_rect(), near)
	shaft.view = view_rect()
	conveyors.view = view_rect()
	conveyors.art_on_screen = zoom * PixelArt.ART
	# What the mouse points at says more about itself, but not while the fist works there.
	var points: bool = _mouse_known and not hands.holding
	conveyors.signs.pointer = to_world(_mouse) if points else Vector2.INF
	hands.zoom = zoom
	finds.zoom = zoom
	Gremlin.dot_size = Gremlin.DOT_PIXELS / zoom
	Gremlin.look = Gremlin.Look.NEAR if near else Gremlin.Look.FAR


func _show_counts() -> void:
	percent_label.text = "Mountain removed: " + Percent.text(stock.arrived, mountain.grid.total)
	hud.show_counts(stock.diamonds, income.rate(), upgrades.statues.count(), FINDS.order.size())
	menus.refresh()


## The base shows what the skill tree built: a bigger press, lanterns, the road, the buildings
## standing or being put up, and as many builders as the era brings.
func _show_base() -> void:
	camp.press_level = upgrades.tree.built(&"press")
	camp.lanterns = upgrades.tree.built(&"lanterns")
	backdrop.show_road(upgrades.tree.built(&"paved_road"))
	camp.sync(upgrades.tree)
	while builders.size() < SHOP.builders_in(upgrades.tree.era()):
		_add_builder()


## The builders hammer at what is being built, spread over each building, the shaft (dug deeper,
## a ladder put up or taken down, a lift or a lift stop put up) and the belts; with nothing to
## build they live their little lives.
func _send_builders() -> void:
	Builder.share_out(builders, yard.build_sites())


## A level of a building stands now. A new era is a big moment: the whole crew cheers and every
## branch of the tree opens its next tier.
func _on_built(id: StringName) -> void:
	_show_base()
	var each: SkillNode = upgrades.tree.node(id)
	if each.effect == &"era":
		var era: int = upgrades.tree.era()
		_show_note(
			ERA_NOTE % [upgrades.tree.rules.era_name(era), era], ERA_NOTE_AT, ERA_NOTE_SECONDS
		)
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
	builder.walk_depth = GREMLIN_DEPTH
	builder.floor_y = RULES.ground_y + GREMLIN_DEPTH
	builder.ground_y = builder.floor_y
	builder.base = camp
	builder.position = Vector2(crew.home_x + Camp.DOOR_X, builder.floor_y)
	builder.hammered.connect(_on_hammered)
	builder.shrine = shrine.statue_xs()
	builder.offered.connect(shrine.offer)
	world.add_child(builder)
	lanes.put(builder, Lanes.Lane.MIDDLE)
	builders.append(builder)
	return builder
