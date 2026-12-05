extends SceneTree
## Records a short clip from the real game (spec 05 §7: each PR with animations shows one), as PNG
## frames that `tools/art/gif.js` turns into a GIF. Run it with a window, at a fixed frame rate:
##   Godot_..._console.exe --path . --resolution 1920x1080 --fixed-fps 20 -s tools/clip.gd -- mode=crew out=<folder>
## Modes:
##   crew  a small crew at work up close, cut out around the smasher (`crop`, default 640x360)
##   zoom  the whole screen while the wheel zooms out stop by stop and back in
## Options: `seconds` (how long), `smashers`, `haulers`, `tool` (the smashers' tool level, 0-3),
## `events=1` (a hauler is bonked a quarter of the way in, everyone cheers at 60 %), `bears`,
## `golems` and `trucks` (walking up to the mountain from a little way off), `diggers`,
## `catapults`, `cart` (the haulers' cart level), `pile` (things knocked loose at the foot first),
## `home` (where home is: a short road keeps the trucks' trips in view) and `follow` (smasher,
## hauler, truck, digger or catapult: the camera follows it, `look` world units off).

const WARMUP_FRAMES: int = 40
## Run with `--fixed-fps 20`: the game moves on by a twentieth of a second per recorded frame.
const FPS: float = 20.0
## In zoom mode: one wheel notch every this many frames.
const NOTCH_FRAMES: int = 14

var _main: Main
var _mode: String = "crew"
var _out: String = ""
var _seconds: float = 3.0
var _smashers: int = 3
var _haulers: int = 3
var _tool: int = 0
var _events: bool = false
var _bears: int = 0
var _golems: int = 0
var _trucks: int = 0
var _diggers: int = 0
var _catapults: int = 0
var _cart: int = 0
var _pile: int = 0
var _home: float = NAN
var _follow: String = "smasher"
var _look: Vector2 = Vector2(-60, -40)
## The tree's tool nodes up to each tool level.
var _tools: Array[String] = ["big_mallet", "pickaxe", "drill"]
var _crop: Vector2i = Vector2i(640, 360)
var _frame: int = 0
var _saved: int = 0
var _notches: Array[bool] = [true, true, true, true, false, false, false, false]


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"mode":
				_mode = pair[1]
			"out":
				_out = pair[1]
			"seconds":
				_seconds = pair[1].to_float()
			"smashers":
				_smashers = pair[1].to_int()
			"haulers":
				_haulers = pair[1].to_int()
			"tool":
				_tool = pair[1].to_int()
			"events":
				_events = pair[1] == "1"
			"bears":
				_bears = pair[1].to_int()
			"golems":
				_golems = pair[1].to_int()
			"trucks":
				_trucks = pair[1].to_int()
			"diggers":
				_diggers = pair[1].to_int()
			"catapults":
				_catapults = pair[1].to_int()
			"cart":
				_cart = pair[1].to_int()
			"pile":
				_pile = pair[1].to_int()
			"home":
				_home = pair[1].to_float()
			"follow":
				_follow = pair[1]
			"look":
				var by: PackedStringArray = pair[1].split(",")
				_look = Vector2(by[0].to_float(), by[1].to_float())
			"crop":
				var size: PackedStringArray = pair[1].split("x")
				_crop = Vector2i(size[0].to_int(), size[1].to_int())
	if _out == "":
		push_error("clip.gd needs out=<folder>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	seed(3)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	if not is_nan(_home):
		_main.crew = Main.CREW.duplicate()
		_main.crew.home_x = _home
	root.add_child(_main)
	process_frame.connect(_setup, CONNECT_ONE_SHOT)


func _setup() -> void:
	var levels: Dictionary = {}
	for i: int in mini(_tool, _tools.size()):
		levels[_tools[i]] = 1
	_main.upgrades.tree.load_save(levels)
	for i: int in _smashers - 1:
		_main._add_smasher(randf_range(200.0, 600.0)).spread = randf_range(0.0, 300.0)
	for i: int in _haulers - 1:
		_main._add_hauler(randf_range(150.0, 600.0))
	for i: int in _bears:
		var bear: BigGremlin = _main._add_big(0.0)
		bear.position.x = bear.stand_x() - 260.0 - 90.0 * i
	for i: int in _golems:
		var golem: Golem = _main._add_golem(0.0)
		golem.spread = 60.0 * i
		golem.position.x = golem.stand_x() - 200.0
	# None at all: the first smasher or hauler stands still too.
	if _smashers == 0:
		_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	if _haulers == 0:
		_main.hauler.process_mode = Node.PROCESS_MODE_DISABLED
	if _cart > 0:
		_main.upgrades.load_save({"CART": _cart})
	if _pile > 0:
		var grid: MountainGrid = _main.mountain.grid
		var foot: Vector2 = grid.centre(Vector2i(grid.face(0), 0))
		_main.mountain.loosen(foot, 400.0, _pile, _main._on_loose, true)
	for i: int in _trucks:
		var truck: Truck = _main.fleet.add(Upgrades.Item.TRUCK, 0.0)
		truck.position.x = truck.front_x() - 500.0 - Main.CREW.convoy_gap * i
	for i: int in _diggers:
		var digger: Digger = _main.fleet.add(Upgrades.Item.DIGGER, 0.0)
		digger.position.x = digger._spot() - 300.0
	for i: int in _catapults:
		var catapult: Catapult = _main.fleet.add(Upgrades.Item.CATAPULT, 0.0)
		catapult.position.x = catapult.stand_x() - 150.0
		catapult.rider.position.x = catapult.position.x
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	if _mode == "crew" and _follow != "smasher":
		_main.look_at_point(_followed().position + _look)
	if _frame < WARMUP_FRAMES:
		return
	var recording: int = _frame - WARMUP_FRAMES
	if _events and recording == roundi(_seconds * FPS * 0.25):
		_main.hauler.bonk(1.2, 1.0)
	if _events and recording == roundi(_seconds * FPS * 0.6):
		for each: Gremlin in _main.everyone():
			each.cheer(1.5)
	if _mode == "zoom":
		if recording % NOTCH_FRAMES == 0 and not _notches.is_empty():
			# Around the crew at the foot of the mountain, so that it stays in view.
			_main.step_zoom(_notches.pop_front(), _main.to_screen(_main.smasher.position))
	var picture: Image = root.get_texture().get_image()
	if _mode == "crew":
		var middle: Vector2 = _screen_point(_followed().position + _look)
		var corner: Vector2i = Vector2i(middle) - _crop / 2
		corner = corner.clamp(Vector2i.ZERO, picture.get_size() - _crop)
		picture = picture.get_region(Rect2i(corner, _crop))
	picture.save_png(_out.path_join("frame_%04d.png" % _saved))
	_saved += 1
	var done: bool = recording >= _seconds * FPS
	if _mode == "zoom":
		done = _notches.is_empty() and recording > NOTCH_FRAMES * 9
	if done:
		print("CLIP %d frames in %s" % [_saved, _out])
		quit()


## What the clip looks at.
func _followed() -> Node2D:
	match _follow:
		"hauler":
			return _main.hauler
		"truck":
			return _main.trucks[0]
		"digger":
			return _main.diggers[0]
		"catapult":
			return _main.catapults[0]
	return _main.smasher


## Where a world point is in the window's pixels (the view is 1920x1080, scaled to the window).
func _screen_point(world: Vector2) -> Vector2:
	var window: Vector2 = Vector2(root.size)
	return _main.to_screen(world) * minf(window.x / Main.SCREEN.x, window.y / Main.SCREEN.y)
