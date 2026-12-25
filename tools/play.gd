extends SceneTree
## Plays the real game by itself and compares it with the balance model (#144): a bot buys the
## cheapest next thing as soon as it can pay, like `Balance.play`, and prints every minute what the
## crew really did (the Work page's numbers) next to what the model says for the same crew.
##   Godot_..._console.exe --headless --path . --fixed-fps 30 -s tools/play.gd -- minutes=120 fist=1 finds=1
## `fist=1`: the fist is held on the ground's face (on a full pile: it grabs) all the time (0.3: for 30 % of every 20 seconds);
## `fist=best`: it is held until it is tired, then rests until it has all its stamina back;
## `finds=1`: every find is clicked at once; `save=<path>`: goes on from a save (only read); `buy=0`
## buys nothing. Saves nothing. "overflow" is what was pressed and paid without anyone carrying it.
## `dug=1700`: starts with the mountain dug back to that column, every machine level and node bought and
## a crew of `crew=200` at the face (what a long game looks like near its end).
## Much faster than real time at first, slower with a big crew: run it in the background.

const MINUTE: float = 60.0
## The dug mountain starts from this file, written and erased again at once.
const DUG_PATH: String = "user://play_dug.dat"
## The fist is held for its share of every this many seconds.
const FIST_SECONDS: float = 20.0

var _main: Main
var _model: Balance
var _meter: PlayMeter
var _minutes: int = 120
var _fist: float = 0.0
## The fist rests whenever it is tired (`fist=best`).
var _rests: bool = false
var _finds: bool = false
var _buys: bool = true
var _save: String = ""
var _dug: int = 0
var _crew: int = 200
var _time: float = 0.0
var _minute: int = 0
var _spent: int = 0
## Pressed and earned by the last line.
var _pressed: int = 0
var _earned: int = 0
## Pressed straight from the ground since the last line, because too much lay around
## (`Main.press_overflow`): paid although nobody carried it.
var _overflow: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=")
		if pair.size() != 2:
			continue
		match pair[0]:
			"minutes":
				_minutes = pair[1].to_int()
			"fist":
				_rests = pair[1] == "best"
				_fist = 1.0 if _rests else pair[1].to_float()
			"finds":
				_finds = pair[1] == "1"
			"buy":
				_buys = pair[1] == "1"
			"dug":
				_dug = pair[1].to_int()
			"crew":
				_crew = pair[1].to_int()
			"save":
				_save = pair[1]
	seed(1)
	_start()
	process_frame.connect(_dig_back if _dug > 0 else _setup, CONNECT_ONE_SHOT)


func _start() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.save_path = _save
	root.add_child(_main)


## Starts again with everything bought, the mountain dug back and the crew at its face.
func _dig_back() -> void:
	_main.save_path = ""
	_save = DUG_PATH
	SaveFile.write(DUG_PATH, DugMountain.late_game(_main, _dug, _crew))
	_main.free()
	_start()
	process_frame.connect(_setup, CONNECT_ONE_SHOT)


## Main is ready only once the tree runs its first frame.
func _setup() -> void:
	# Read only: the bot never writes a save.
	_main.save_path = ""
	SaveFile.erase(DUG_PATH)
	_model = Balance.new(_main.crew, Main.RULES, Main.CAMP, _main.upgrades)
	_model.busy_fist = _fist > 0.0
	_pressed = _main.stock.arrived
	_earned = _main.stock.diamonds
	_meter = PlayMeter.new(_main.belts, _main.lifts)
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	var delta: float = _main.get_process_delta_time()
	_time += delta
	var smashers: Array[Smasher] = []
	smashers.append_array(_main.smashers)
	smashers.append_array(_main.bigs)
	_meter.tick(delta, smashers)
	if _finds and _main.finds.waiting() != null:
		_main.finds.send_home(_main.finds.waiting())
	_count_overflow()
	if _fist > 0.0:
		_punch()
	if _buys:
		_shop()
	if _time >= (_minute + 1) * MINUTE:
		_minute += 1
		_report()
		if _minute >= _minutes:
			quit()


## Buys the cheapest next thing again and again while it can be paid.
func _shop() -> void:
	while true:
		var next: Dictionary[String, int] = _model.next_purchases()
		var name: String = _model._cheapest_of(next)
		if name == "" or _main.stock.diamonds < next[name]:
			return
		var before: int = _main.stock.diamonds
		var done: bool = false
		var machine: StringName = _main.upgrades.machines.machine_of(name)
		if name in Upgrades.Item.keys():
			done = _main.buy(Upgrades.Item[name])
		elif machine != &"":
			done = _main.yard.level_up(machine)
		else:
			done = _main.buy_node(StringName(name))
		if not done:
			return
		_spent += before - _main.stock.diamonds
		print("BUY %6.1f min  %-16s %d" % [_time / MINUTE, name, next[name]])


## Holds the fist on the ground's face, a little up the slope; while the pile there is full and can be
## thrown somewhere, on the pile instead (spec 08b §5).
func _punch() -> void:
	var hands: Hands = _main.hands
	var pause: bool = fmod(_time, FIST_SECONDS) >= _fist * FIST_SECONDS
	if _rests:
		pause = hands.is_tired() or (not hands.holding and not hands.stamina.is_full())
	if pause:
		hands.release()
		return
	var grid: MountainGrid = _main.mountain.grid
	var at: Vector2 = grid.centre(Vector2i(grid.face(1), 1))
	var pile: MeshInstance2D = _main.debris.oldest_on(0)
	if (
		pile != null
		and _main.debris.loose_on(0) >= Smasher.pile_limit_of(_main.crew, _main.upgrades)
	):
		if hands._grab_level_at(pile.position) == 0:
			at = pile.position
	if not _main.hands.holding:
		_main.hands.press(at)
	elif _main.hands.pointer.distance_to(at) > grid.rules.cell:
		_main.hands.move(at)


## What `Main` is about to press because too much lies around.
func _count_overflow() -> void:
	var most: int = _main.mountain.grid.rules.most_loose
	var loose: int = _main.debris.count()
	if loose > most:
		_overflow += loose - Debris.press_goal(most)


## One line: the real game's last minute, then the model's for this same crew and mountain.
func _report() -> void:
	var loose: WorkLog.List = WorkLog.List.LOOSE
	var work: WorkLog = _main.work
	var earned: int = _main.stock.diamonds + _spent
	_model.removed = _main.stock.arrived
	_model.sliding = (_main.stock.arrived - _pressed) / MINUTE
	var rates: Dictionary[Balance.Stage, float] = _model.rates()
	var limit: Balance.Stage = _model.bottleneck()
	print(
		(
			(
				"MIN %3d crew %3d (%d s %d h) levels %d | real dig %.2f fist %.2f pressed %.2f (overflow %.2f) money %.2f"
				% [
					_minute,
					_main.upgrades.gremlins(),
					_main.smashers.size(),
					_main.haulers.size(),
					_main.pit.levels(),
					work.all_last_minute(loose) / MINUTE,
					work.last_minute(loose, &"fist") / MINUTE,
					(_main.stock.arrived - _pressed) / MINUTE,
					_overflow / MINUTE,
					(earned - _earned) / MINUTE,
				]
			)
			+ (
				" | model dig %.2f haul %.2f lift %.2f belt %.2f money %.2f limit %s"
				% [
					rates[Balance.Stage.DIG],
					rates[Balance.Stage.HAUL],
					rates[Balance.Stage.LIFT],
					rates[Balance.Stage.BELT],
					_model.income(),
					Balance.Stage.keys()[limit],
				]
			)
			+ (
				" | gone %.2f%% loose %d belt pile %d"
				% [
					100.0 * _main.stock.arrived / _main.mountain.grid.total,
					_main.debris.count(),
					_main.belts.home_pile.size(),
				]
			)
		)
	)
	var who: PackedStringArray = []
	for kind: StringName in WorkLog.LOOSE_KINDS:
		who.append("%s %.1f" % [kind, work.last_minute(loose, kind) / MINUTE])
	var grid: MountainGrid = _main.mountain.grid
	var columns: PackedStringArray = []
	for level: int in _main.pit.levels():
		columns.append(str(grid.face(_main.pit.level_row(level))))
	var backs: Array = [", ".join(columns), _model.face_back() / grid.rules.cell]
	backs.append_array([_model.walk_to_belt(), _main.belts.most_short])
	print("    faces at columns %s, model %.0f | model walks %.0f s, belts %.0f short" % backs)
	var limit_each: int = Smasher.pile_limit_of(_main.crew, _main.upgrades)
	var room: Array = [", ".join(who), limit_each, limit_each * _main.pit.levels()]
	room.append(_main.mountain.grid.rules.most_loose)
	var walking: int = 0
	for hauler: Hauler in _main.haulers:
		walking += int(hauler.goal != hauler.level)
	print("    haulers on their way to another level: %d" % walking)
	print("    loose a second: %s | a pile takes %d, all %d, pressed over %d" % room)
	var fill: float = _meter.belt_fill()
	var full: String = "no motor yet" if fill < 0.0 else "%.0f %% full" % (fill * 100.0)
	var measured: Array = [full, _meter.longest_held, _meter.grown]
	measured.append(_meter.carrying_share() * 100.0)
	print(
		(
			"    home belts %s (spec 08c: 70 %%), held at most %.0f s (60), grew %d times,"
			+ " smashers carrying at a pile not full %.0f %% (10)"
		)
		% measured
	)
	_pressed = _main.stock.arrived
	_earned = earned
	_overflow = 0
