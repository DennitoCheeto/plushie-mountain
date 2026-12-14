extends SceneTree
## Speed check (#44): the game with a big crew, every upgrade and a slide, measured over a few
## seconds. Run it from Git Bash in a hidden window (not headless), vsync off:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . --disable-vsync -s tools/bench.gd -- gremlins=200 zoom=1 seconds=15
## Add `trucks=8 diggers=4 catapults=3` for vehicles (trucks start along the road), `bigs=33 golems=21`
## for the big kinds (counted in `gremlins`). The crew the balance check ends with (spec 04):
##   gremlins=200 bigs=33 golems=21 trucks=8 diggers=4 catapults=3
## Add `pit=1` for the quarry (spec 06): every level of the shaft open, and the builders put up the
## ladders, lifts and belts at once; measuring starts when the lifts reach the bottom and a belt runs.
## The end-of-spec-06 check: gremlins=200 bigs=33 golems=21 trucks=8 diggers=4 catapults=3 pit=1
## Add `save=<path>` to play a real save instead (spec 07, #113): the crew, tree, piles and belts come
## from it and nothing is added; the file is only read, never written. `fist=1` holds the fist on the
## face and moves it along, `zooms=1` steps the zoom out and in again and again (instead of `zoom`).
## It prints how long the near view took to be drawn after each zoom (FILLED).
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . --disable-vsync --resolution 1920x1080 -s tools/bench.gd --
##     save=C:/saves/late.dat fist=1
## `dug=1400` starts with everything bought, the mountain dug back to that column and the belts at full
## length (#149); it measures after `warm=60` seconds, once the belts are full.
## `level=12`: the view follows the face of that depth instead of the ground's (#150).
## `tree=1`: the skill tree is open, dragged without a break and zoomed every 30 frames (#151); it is
## held with the mouse like a player does. `treefill=40` fills every area with so many test nodes.
## Prints the average frames per second, the worst frame, the slowest 1 % of frames, and per frame
## the time the game update (scripts) took and the time spent preparing and drawing the picture.

## The dug mountain starts from this file, written and erased again at once.
const DUG_PATH: String = "user://bench_dug.dat"
const WARMUP_SECONDS: float = 3.0
## How long the builders may take with the quarry before measuring starts anyway.
const PIT_WARMUP_SECONDS: float = 30.0

var _main: Main
var _gremlins: int = 200
var _trucks: int = 0
var _diggers: int = 0
var _catapults: int = 0
var _bigs: int = 0
var _golems: int = 0
var _zoom: float = 1.0
var _seconds: float = 15.0
var _pit: bool = false
var _save: String = ""
var _dug: int = 0
var _fist: bool = false
var _zooms: bool = false
var _fill_start: int = 0
var _warm: float = WARMUP_SECONDS
var _level: int = 0
var _tree: bool = false
var _fill: int = 0
var _shot: String = ""
var _hide: String = ""
var _off: String = ""
var _invisible: String = ""
var _frames: PackedFloat64Array = []
var _last: int = 0
var _started: int = 0
var _elapsed: float = 0.0
## Per measured frame: when its update began, and the update, render (CPU) and GPU times added up.
var _update_began: int = 0
var _update_ms: float = 0.0
var _render_ms: float = 0.0
var _gpu_ms: float = 0.0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"gremlins":
				_gremlins = pair[1].to_int()
			"trucks":
				_trucks = pair[1].to_int()
			"diggers":
				_diggers = pair[1].to_int()
			"catapults":
				_catapults = pair[1].to_int()
			"bigs":
				_bigs = pair[1].to_int()
			"golems":
				_golems = pair[1].to_int()
			"zoom":
				_zoom = pair[1].to_float()
			"seconds":
				_seconds = pair[1].to_float()
			"pit":
				_pit = pair[1] == "1"
			"dug":
				_dug = pair[1].to_int()
			"level":
				_level = pair[1].to_int()
			"tree":
				_tree = pair[1] == "1"
			"treefill":
				_fill = pair[1].to_int()
			"warm":
				_warm = pair[1].to_float()
			"save":
				_save = pair[1]
			"fist":
				_fist = pair[1] == "1"
			"zooms":
				_zooms = pair[1] == "1"
			"shot":
				_shot = pair[1]
			"invisible":
				_invisible = pair[1]
			"off":
				_off = pair[1]
			"hide":
				_hide = pair[1]
	# The same crew and the same hits every run, so that runs can be compared.
	seed(1)
	Engine.max_fps = 0
	_start()
	process_frame.connect(_dig_back if _dug > 0 else _setup, CONNECT_ONE_SHOT)


func _start() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.save_path = _save
	root.add_child(_main)


## Starts again near the end of a game (`DugMountain.late_game`).
func _dig_back() -> void:
	_save = DUG_PATH
	var saved: Dictionary = DugMountain.late_game(_main, _dug, _gremlins)
	SaveFile.write(DUG_PATH, saved)
	_main.free()
	_start()
	process_frame.connect(_setup, CONNECT_ONE_SHOT)


## Main is ready only once the tree runs its first frame.
func _setup() -> void:
	# Read only: the bench never writes the player's save.
	_main.save_path = ""
	SaveFile.erase(DUG_PATH)
	if _save != "":
		_aim()
		_start_measuring()
		return
	_main.stock.diamonds = 1_000_000_000
	# Every node of the tree and machine level, as if built long ago, and all vehicle levels.
	var tree: SkillTree = _main.upgrades.tree
	var levels: Dictionary = {}
	for id: StringName in tree.ids():
		levels[String(id)] = tree.node(id).levels()
	tree.load_save(levels)
	for id: StringName in _main.upgrades.machines.ids():
		while _main.upgrades.machines.level_up(id, _main.stock):
			_main.upgrades.machines.tick(1000.0)
	_main._show_base()
	if _pit:
		_open_pit()
	for item: Upgrades.Item in [Upgrades.Item.CART, Upgrades.Item.TRUCK_LEVEL]:
		while _main.upgrades.buy(item, _main.stock):
			pass
	for i: int in _trucks:
		_main.buy(Upgrades.Item.TRUCK)
	for i: int in _diggers:
		_main.buy(Upgrades.Item.DIGGER)
	while _main.upgrades.buy(Upgrades.Item.DIGGER_LEVEL, _main.stock):
		pass
	for i: int in _catapults:
		_main.buy(Upgrades.Item.CATAPULT)
	while _main.upgrades.buy(Upgrades.Item.CATAPULT_LEVEL, _main.stock):
		pass
	for truck: Truck in _main.trucks:
		truck.position.x = randf_range(-3000.0, 0.0)
	for i: int in _bigs:
		_main._add_big(randf_range(200.0, 900.0)).spread = randf_range(0.0, 600.0)
	for i: int in _golems:
		_main._add_golem(randf_range(200.0, 900.0)).spread = randf_range(0.0, 600.0)
	# Six smashers for every four haulers, spread along the road like a real crew.
	for i: int in _gremlins - 2 - _bigs - _golems:
		if i % 5 < 3:
			_main._add_smasher(randf_range(200.0, 900.0)).spread = randf_range(0.0, 600.0)
		else:
			_main._add_hauler(randf_range(150.0, 900.0))
	_aim()
	for name: String in _invisible.split(",", false):
		(_main.get(name) as CanvasItem).visible = false
	for name: String in _off.split(",", false):
		(_main.get(name) as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if _hide != "":
		for gremlin: Gremlin in _main.bonks.gremlins:
			for child: Node in gremlin.get_children():
				if child.get_class() in _hide.split(","):
					(child as CanvasItem).visible = false
	_start_measuring()


func _start_measuring() -> void:
	process_frame.connect(_on_frame)
	RenderingServer.frame_pre_draw.connect(_on_update_done)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	_last = Time.get_ticks_usec()
	_started = _last


func _on_frame() -> void:
	var now: int = Time.get_ticks_usec()
	var frame: float = (now - _last) / 1000.0
	_last = now
	_elapsed = (now - _started) / 1_000_000.0
	if _frames.is_empty() and _elapsed < PIT_WARMUP_SECONDS and _pit and not _quarry_runs():
		_warm = _elapsed + WARMUP_SECONDS
	if _elapsed < _warm:
		return
	# Keep a slide going: knock a column out of the face now and then.
	if _save == "" and _frames.size() % 30 == 0:
		_dig()
	if _zooms:
		if _frames.size() % 40 == 0:
			_main.step_zoom(_frames.size() % 400 < 200)
	elif _frames.size() % 60 == 0:
		_aim()
	if _fist:
		_punch()
	if _tree:
		_move_tree()
	if _main.mountain.is_filling() and _fill_start == 0:
		_fill_start = now
	elif not _main.mountain.is_filling() and _fill_start > 0:
		print("FILLED in %.0f ms" % ((now - _fill_start) / 1000.0))
		_fill_start = 0
	_frames.append(frame)
	var viewport: RID = root.get_viewport_rid()
	_render_ms += (
		RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		+ RenderingServer.get_frame_setup_time_cpu()
	)
	_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	_update_began = Time.get_ticks_usec()
	if frame > 25.0:
		print("SLOW frame %d: %.1f ms zoom %.3f" % [_frames.size(), frame, _main.camera.zoom.x])
	if _elapsed >= _warm + _seconds:
		_report()


## Every level of the shaft open as if dug long ago; the builders put up the ladders, lifts and
## belts almost at once.
func _open_pit() -> void:
	_main.mountain.grid.shaft_bottom = _main.pit.shaft_bottom()
	var rules: PitRules = _main.pit.rules.duplicate()
	rules.ladder_build_seconds = 0.2
	rules.lift_build_seconds = 0.2
	rules.stop_build_seconds = 0.2
	rules.belt_lay_speed = 20000.0
	_main.pit.rules = rules


## True when every lift reaches the deepest level and a belt runs home.
func _quarry_runs() -> bool:
	var deepest: int = _main.pit.levels() - 1
	if _main.lifts.all.size() < _main.lifts.most() or not _main.belts.home_running():
		return false
	for i: int in _main.lifts.all.size():
		if not _main.lifts.all[i].reaches(deepest):
			return false
	return true


## The game update of this frame is done (all scripts ran); drawing comes next.
func _on_update_done() -> void:
	if _update_began > 0:
		_update_ms += (Time.get_ticks_usec() - _update_began) / 1000.0
		_update_began = 0


## The view follows the face of the mountain, which sits a third of the way across the screen.
func _aim() -> void:
	var grid: MountainGrid = _main.mountain.grid
	var face_x: float = _main.pit.face_x(grid, _level)
	var size: Vector2 = Main.SCREEN / _zoom
	_main.zoom_to(_zoom)
	_main.look_at_point(
		Vector2(face_x + size.x * 0.2, _main.pit.level_y(_level) + 120.0 / _zoom - size.y / 2.0)
	)


## The fist held on the face of the mountain, moving along it, as a player does.
func _punch() -> void:
	var grid: MountainGrid = _main.mountain.grid
	var cell: Vector2i = Smasher.cell_in_row(grid, (_frames.size() / 20) % 30)
	if cell == Mountain.NONE:
		_main.hands.release()
		return
	var point: Vector2 = grid.centre(cell)
	if not _main.hands.holding:
		_main.hands.press(point)
	else:
		_main.hands.move(point)


## Drags the open skill tree round in a circle and turns the wheel now and then.
func _move_tree() -> void:
	var map: TreeMap = _main.menus.tree_map
	var middle: Vector2 = map.size / 2.0
	if not _main.menus.is_open():
		# The map alone, not the Foreman in front of it.
		_main.mascot.talk.say(ForemanTalk.TREE)
		if _fill > 0:
			_fill_tree()
			map = _main.menus.tree_map
			middle = Main.SCREEN / 2.0
		_main.menus.open(Menus.Page.TREE)
		var press: InputEventMouseButton = InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = middle
		map._gui_input(press)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = middle
	move.relative = Vector2.from_angle(_frames.size() * 0.05) * 14.0
	map._gui_input(move)
	if _frames.size() % 30 == 0:
		var wheel: InputEventMouseButton = InputEventMouseButton.new()
		var inwards: bool = _frames.size() % 240 < 120
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP if inwards else MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		wheel.position = middle
		map._gui_input(wheel)


## Puts a tree with `_fill` nodes in every area into the menu, all but the last era bought.
func _fill_tree() -> void:
	var old: TreeMap = _main.menus.tree_map
	var gear: Upgrades = Upgrades.new(Main.SHOP, FullTree.rules(_fill))
	var levels: Dictionary = gear.to_save()
	levels["tree"] = _main.upgrades.tree.to_save()
	gear.load_save(levels)
	_main.menus.tree_map = TreeMap.new(gear, _main.income)
	_main.menus.pages[Menus.Page.TREE] = _main.menus.tree_map
	old.add_sibling(_main.menus.tree_map)
	old.visible = false


func _dig() -> void:
	var grid: MountainGrid = _main.mountain.grid
	for row: int in 4:
		var cell: Vector2i = Smasher.cell_in_row(grid, row)
		if cell != Mountain.NONE:
			_main.mountain.remove(cell)


func _report() -> void:
	process_frame.disconnect(_on_frame)
	RenderingServer.frame_pre_draw.disconnect(_on_update_done)
	var sorted: PackedFloat64Array = _frames.duplicate()
	sorted.sort()
	var total: float = 0.0
	for frame: float in _frames:
		total += frame
	var slow: int = maxi(1, sorted.size() / 100)
	var slow_total: float = 0.0
	for i: int in slow:
		slow_total += sorted[sorted.size() - 1 - i]
	print(
		(
			"BENCH gremlins=%d zoom=%.2f frames=%d avg_fps=%.0f worst_ms=%.1f slowest_1pct_ms=%.1f update_ms=%.1f render_cpu_ms=%.1f gpu_ms=%.1f draws=%d objects=%d"
			% [
				(
					_main.smashers.size()
					+ _main.haulers.size()
					+ _main.bigs.size()
					+ _main.golems.size()
				),
				_zoom,
				_frames.size(),
				_frames.size() / (total / 1000.0),
				sorted[sorted.size() - 1],
				slow_total / slow,
				_update_ms / _frames.size(),
				_render_ms / _frames.size(),
				_gpu_ms / _frames.size(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			]
		)
	)
	print(
		(
			"COUNTS flying=%d lying=%d sparks=%d rings=%d mountain_sprites=%d moving=%d carried=%d"
			% [
				_main.debris.count() - _main.debris.lying_count(),
				_main.debris.lying_count(),
				_main.effects.sparks.size(),
				_main.effects.rings.size(),
				_main.mountain.drawn_count(),
				_main.mountain.moving_count(),
				_main.haulers.reduce(func(sum: int, h: Hauler) -> int: return sum + h.carried(), 0),
			]
		)
	)
	var per_level: PackedStringArray = []
	for level: int in _main.pit.levels():
		per_level.append("%d:%d" % [level, _main.debris.lying_on(level)])
	var belt_piles: PackedStringArray = []
	for belt: Belt in _main.belts.all:
		belt_piles.append(str(belt.pile.size()))
	print("PILES home=%d belts=%s" % [_main.belts.home_pile.size(), ", ".join(belt_piles)])
	print("LYING per level ", ", ".join(per_level))
	if _pit or _dug > 0:
		var on_belts: int = 0
		for belt: Belt in _main.belts.all:
			on_belts += belt.count()
		print(
			(
				"PIT levels=%d lifts=%d belts=%d on_belts=%d quarry_runs=%s warmup_s=%.1f"
				% [
					_main.pit.levels(),
					_main.lifts.all.size(),
					_main.belts.all.size(),
					on_belts,
					_quarry_runs(),
					_warm,
				]
			)
		)
	if _shot != "":
		root.get_texture().get_image().save_png(_shot)
	quit()
