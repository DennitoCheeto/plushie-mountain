extends SceneTree
## Speed check (#44): the game with a big crew, every upgrade and a slide, measured over a few
## seconds. Run it with a window (not headless), vsync off:
##   Godot_..._console.exe --path . --disable-vsync -s tools/bench.gd -- gremlins=200 zoom=1 seconds=15
## Prints the average frames per second, the worst frame and the slowest 1 % of frames.

const WARMUP_SECONDS: float = 3.0

var _main: Main
var _gremlins: int = 200
var _zoom: float = 1.0
var _seconds: float = 15.0
var _shot: String = ""
var _hide: String = ""
var _off: String = ""
var _invisible: String = ""
var _frames: PackedFloat64Array = []
var _last: int = 0
var _started: int = 0
var _elapsed: float = 0.0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"gremlins":
				_gremlins = pair[1].to_int()
			"zoom":
				_zoom = pair[1].to_float()
			"seconds":
				_seconds = pair[1].to_float()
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
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	root.add_child(_main)
	process_frame.connect(_setup, CONNECT_ONE_SHOT)


## Main is ready only once the tree runs its first frame.
func _setup() -> void:
	_main.stock.buttons = 1_000_000_000
	for item: Upgrades.Item in [
		Upgrades.Item.HELMET, Upgrades.Item.TOOL, Upgrades.Item.CART, Upgrades.Item.FIST
	]:
		while _main.upgrades.buy(item, _main.stock):
			pass
	# Six smashers for every four haulers, spread along the road like a real crew.
	for i: int in _gremlins - 2:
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
	process_frame.connect(_on_frame)
	_last = Time.get_ticks_usec()
	_started = _last


func _on_frame() -> void:
	var now: int = Time.get_ticks_usec()
	var frame: float = (now - _last) / 1000.0
	_last = now
	_elapsed = (now - _started) / 1_000_000.0
	if _elapsed < WARMUP_SECONDS:
		return
	# Keep a slide going: knock a column out of the face now and then.
	if _frames.size() % 30 == 0:
		_dig()
	if _frames.size() % 60 == 0:
		_aim()
	_frames.append(frame)
	if frame > 25.0:
		print("SLOW frame %d: %.1f ms" % [_frames.size(), frame])
	if _elapsed >= WARMUP_SECONDS + _seconds:
		_report()


## The view follows the face of the mountain, which sits a third of the way across the screen.
func _aim() -> void:
	var grid: MountainGrid = _main.mountain.grid
	var face_x: float = grid.rules.face_x + grid.face(0) * grid.rules.cell
	var size: Vector2 = Main.SCREEN / _zoom
	_main.zoom_to(_zoom)
	_main.look_at_point(
		Vector2(face_x + size.x * 0.2, grid.rules.ground_y + 120.0 / _zoom - size.y / 2.0)
	)


func _dig() -> void:
	var grid: MountainGrid = _main.mountain.grid
	for row: int in 4:
		var cell: Vector2i = Smasher.cell_in_row(grid, row)
		if cell != Mountain.NONE:
			_main.mountain.remove(cell)


func _report() -> void:
	process_frame.disconnect(_on_frame)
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
			"BENCH gremlins=%d zoom=%.2f frames=%d avg_fps=%.0f worst_ms=%.1f slowest_1pct_ms=%.1f process_ms=%.1f draws=%d objects=%d"
			% [
				_main.bonks.gremlins.size(),
				_zoom,
				_frames.size(),
				_frames.size() / (total / 1000.0),
				sorted[sorted.size() - 1],
				slow_total / slow,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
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
	if _shot != "":
		root.get_texture().get_image().save_png(_shot)
	quit()
