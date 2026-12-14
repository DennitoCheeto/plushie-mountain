extends SceneTree
## Records a short clip from the real game (spec 05 §7: each PR with animations shows one), as PNG
## frames that `tools/art/gif.js` turns into a GIF. Run it with a window, at a fixed frame rate:
##   tools/hidden.ps1 --path . --resolution 1920x1080 --fixed-fps 20 -s tools/clip.gd -- mode=crew out=<folder>
## Modes:
##   crew  a small crew at work up close, cut out around the smasher (`crop`, default 640x360)
##   zoom  the whole screen while the wheel zooms out stop by stop and back in
##   screen  the whole screen while loads arrive at the press (the money counts up, "+N" floats
##           up), then the Crew, Tree and Machines menus open in turn; `money` to start with
##   tree  the skill tree open on all of it, or at the node `node` or the area `area`; the mouse on the
##         node `hover` (or none); `with` the nodes bought, `money` what there is to spend, `buy` a node
##         bought a quarter of the way in; `foreman=1` lets the Foreman explain it
##   machines  the Machines menu, the card `card` marked (or none)
##   foreman  the bottom left of the screen: the Foreman walks in, says his three start lines (a
##            click on the bubble each), waves and walks off again
## Options: `seconds` (how long), `smashers`, `haulers`, `tool` (the smashers' tool level, 0-3),
## `events=1` (a hauler is bonked a quarter of the way in, everyone cheers at 60 %), `bears`,
## `golems` and `trucks` (walking up to the mountain from a little way off), `diggers`,
## `catapults`, `cart` (the haulers' cart level), `pile` (things knocked loose at the foot first), `heavy`
## (big things in a thousand, from the front on: cracks to watch),
## `home` (where home is: a short road keeps the trucks' trips in view) and `follow` (smasher,
## hauler, truck, digger, catapult, home or shaft: the camera follows it, `look` world units off).
## The pit: the old node names of machine levels (`Machines.OLD_NODES`) work in `with` too:
## `with=level_1,level_2` opens depths; the crew spreads over them on its own. A lift bought
## with `with=lift` stands from the start, with a stop at every depth; so does a belt home
## (`with=lift,belt`).
## The base: `base=1` (every building stands, a car crusher that presses now and then, string
## lights, three finds in the museum; `statues=N`: the first N finds instead), `build=<node>` (that building goes up from bare
## scaffolding, `buildspeed` times as fast), `with` (more tree nodes bought, e.g. with=workshop),
## `zoom` (screen pixels per art pixel, 1-4) and `pan` (world units a second the camera moves right).

const WARMUP_FRAMES: int = 40
## Run with `--fixed-fps 20`: the game moves on by a twentieth of a second per recorded frame.
const FPS: float = 20.0
## In zoom mode: one wheel notch every this many frames.
const NOTCH_FRAMES: int = 14
## In screen mode: a load arrives this often (frames), and the menus open at these shares of the
## clip, then close.
const LOAD_FRAMES: int = 14
const MENU_TIMES: Array[float] = [0.3, 0.5, 0.7, 0.9]
## In foreman mode: the bubble is clicked at these shares of the clip, and the part of the screen
## kept (from the bottom left corner).
const FOREMAN_CLICKS: Array[float] = [0.35, 0.6, 0.8]
const FOREMAN_CROP: Vector2i = Vector2i(1200, 440)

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
## Big things in every thousand things of the mountain from the front on (0: as the game has them).
var _heavy: int = 0
var _home: float = NAN
var _follow: String = "smasher"
var _look: Vector2 = Vector2(-60, -40)
var _base: bool = false
## How many finds are home, the first ones in the order they turn up (-1: the three of `base=1`).
var _statues: int = -1
var _build: String = ""
var _build_speed: float = 1.0
var _zoom: float = 0.0
var _pan: float = 0.0
## More tree nodes bought (level 1), for `with=a,b`.
var _with: PackedStringArray = []
## Every building of the tree at its last level, for `base=1`.
var _buildings: Dictionary = {
	"tents": 3,
	"bunk_huts": 5,
	"workshop": 1,
	"sorting_table": 1,
	"factory": 1,
	"furnace": 1,
	"gremlin_fair": 1,
	"flats": 5,
	"press": 2,
	"lanterns": 1,
}
## The tree's tool nodes up to each tool level.
var _tools: Array[String] = ["big_mallet", "pickaxe", "drill"]
var _crop: Vector2i = Vector2i(640, 360)
var _frame: int = 0
var _saved: int = 0
var _notches: Array[bool] = [true, true, true, true, false, false, false, false]
var _money: int = 0
## In tree mode: the node or area the map looks at (none: all of it), the node bought, whether the
## Foreman explains, and the node under the mouse.
var _node: StringName = &""
var _area: StringName = &""
var _buy: StringName = &""
var _explains: bool = false
var _hover: StringName = &""
## In machines mode: the machine whose card is marked.
var _card: StringName = &""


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
			"heavy":
				_heavy = pair[1].to_int()
			"pile":
				_pile = pair[1].to_int()
			"home":
				_home = pair[1].to_float()
			"area":
				_area = pair[1]
			"buy":
				_buy = pair[1]
			"foreman":
				_explains = pair[1] == "1"
			"follow":
				_follow = pair[1]
			"money":
				_money = pair[1].to_int()
			"node":
				_node = StringName(pair[1])
			"hover":
				_hover = StringName(pair[1])
			"look":
				var by: PackedStringArray = pair[1].split(",")
				_look = Vector2(by[0].to_float(), by[1].to_float())
			"base":
				_base = pair[1] == "1"
			"statues":
				_statues = pair[1].to_int()
			"build":
				_build = pair[1]
			"buildspeed":
				_build_speed = pair[1].to_float()
			"zoom":
				_zoom = pair[1].to_float()
			"with":
				_with = pair[1].split(",")
			"card":
				_card = StringName(pair[1])
			"pan":
				_pan = pair[1].to_float()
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
	if _base:
		levels.merge(_buildings)
	for id: String in _with:
		levels[id] = 1
	if _build != "" and not levels.has(_build):
		levels[_build] = 1
	_main.upgrades.tree.load_save(levels)
	_main.upgrades.machines.load_old(levels)
	if _build != "":
		var node: SkillNode = _main.upgrades.tree.node(_build)
		_main.upgrades.tree.load_jobs([[_build, node.build_seconds]])
	_main._show_base()
	_main.lifts.tick(0.0)
	for lift: Lift in _main.lifts.all:
		lift.build = Pit.Build.UP
		lift.share = 1.0
		lift.stops = _main.pit.levels()
	_main.belts.tick(0.0)
	for belt: Belt in _main.belts.all:
		belt.build = Pit.Build.UP
		belt.left = _main.belts.press_x
	var home: Array[StringName] = []
	if _statues >= 0:
		home.assign(Main.FINDS.order.slice(0, _statues))
	elif _base:
		home = [&"duck", &"gnome", &"shoe", &"shoe"]
	for kind: StringName in home:
		_main.upgrades.statues.add(kind)
		_main.shrine.raise(kind, _main.upgrades.statues.level(kind), true)
	if _zoom > 0.0:
		_main.zoom_to(_zoom / PixelArt.ART)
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
		var bought: Dictionary = _main.upgrades.to_save()
		bought["CART"] = _cart
		_main.upgrades.load_save(bought)
	if _pile > 0:
		var grid: MountainGrid = _main.mountain.grid
		var foot: Vector2 = grid.centre(Vector2i(grid.face(0), 0))
		_main.mountain.loosen(foot, 400.0, _pile, _main._on_loose, true)
	if _heavy > 0:
		var heavy: MountainRules = _main.mountain.grid.rules.duplicate()
		heavy.heavy_first_column = -heavy.apron
		heavy.heavy_per_mille = _heavy
		heavy.pit_heavy_per_mille = 0
		_main.mountain.grid.rules = heavy
		# Reloading the grid forgets its pictures; drawn again, the big things show.
		_main.mountain.grid.load_save(_main.mountain.grid.to_save())
		var view: Rect2 = _main.mountain.view
		_main.mountain.set_view(view, false)
		_main.mountain.set_view(view, true)
		_main.mountain.fill_all()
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
	_main.stock.diamonds += _money
	if _mode == "machines":
		_main.menus.show_machine(_card)
	if _mode == "tree":
		if not _explains:
			_main.mascot.talk.say(ForemanTalk.TREE)
		_main.menus.open(Menus.Page.TREE)
		if _node != &"":
			_main.menus.tree_map.look_at_node(_node)
	if _mode == "foreman":
		# Kept away during the warm-up, so that the clip shows him walking in.
		_main.mascot.set_on(false)
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	if (_mode == "crew" or _mode == "screen") and _follow != "smasher":
		_main.look_at_point(_followed().position + _look)
	# The crew at work, not the Foreman's bubble in front of it.
	_main.hud.visible = _mode != "crew"
	if _frame < WARMUP_FRAMES:
		return
	var recording: int = _frame - WARMUP_FRAMES
	_look.x += _pan / FPS
	if _build != "":
		_main.upgrades.tree.tick((_build_speed - 1.0) / FPS)
	if _base and recording % 32 == 0:
		_main.camp.press(4)
	if _events and recording == roundi(_seconds * FPS * 0.25):
		_main.hauler.bonk(1.2, 1.0)
	if _events and recording == roundi(_seconds * FPS * 0.6):
		for each: Gremlin in _main.everyone():
			each.cheer(1.5)
	if _mode == "zoom":
		if recording % NOTCH_FRAMES == 0 and not _notches.is_empty():
			# Around the crew at the foot of the mountain, so that it stays in view.
			_main.step_zoom(_notches.pop_front(), _main.to_screen(_main.smasher.position))
	if _mode == "screen":
		_screen_events(recording)
	if _mode == "tree":
		if recording == 0:
			_main.stock.diamonds = _money
			_main.menus.refresh()
			# The window has its size by now.
			if _area != &"":
				_main.menus.tree_map.look_at_area(_area)
		# The mouse moves onto the node half way through.
		if _hover != &"" and recording >= roundi(_seconds * FPS * 0.5):
			_main.menus.tree_map.point_at(_hover)
		if _buy != &"" and recording == roundi(_seconds * FPS * 0.25):
			_main.buy_node(_buy)
			_main.upgrades.tree.tick(1000.0)
	if _mode == "foreman":
		_foreman_events(recording)
	var picture: Image = root.get_texture().get_image()
	if _mode == "foreman":
		var size: Vector2i = picture.get_size()
		picture = picture.get_region(
			Rect2i(0, size.y - FOREMAN_CROP.y, FOREMAN_CROP.x, FOREMAN_CROP.y)
		)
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


## The Foreman comes back on and explains the start; the bubble is clicked at `FOREMAN_CLICKS`, the
## last click after his last line, so he waves and goes.
func _foreman_events(recording: int) -> void:
	var mascot: Mascot = _main.mascot
	if recording == 0:
		mascot.talk.said.clear()
		mascot.set_on(true)
		mascot.look([ForemanTalk.START])
	for share: float in FOREMAN_CLICKS:
		if recording == roundi(_seconds * FPS * share):
			mascot.next_line()


## Loads arrive; the menus open one after the other, then close.
func _screen_events(recording: int) -> void:
	if recording % LOAD_FRAMES == 0:
		_main._on_delivered([&"sock", &"book", &"car"] as Array[StringName])
	var pages: Array[Menus.Page] = [
		Menus.Page.CREW, Menus.Page.TREE, Menus.Page.MACHINES, Menus.Page.NONE
	]
	for i: int in MENU_TIMES.size():
		if recording == roundi(_seconds * FPS * MENU_TIMES[i]):
			_main.menus.open(pages[i])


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
		"home":
			return _main.camp
		"shaft":
			return _main.shaft
	return _main.smasher


## Where a world point is in the window's pixels (the view is 1920x1080, scaled to the window).
func _screen_point(world: Vector2) -> Vector2:
	var window: Vector2 = Vector2(root.size)
	return _main.to_screen(world) * minf(window.x / Main.SCREEN.x, window.y / Main.SCREEN.y)
