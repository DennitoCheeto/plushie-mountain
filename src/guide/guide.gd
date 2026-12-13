class_name Guide
extends Node
## Never stuck (spec 06 §7). Twice a second it sends smashers and bears that found nothing to hit
## to a level where there is something (`Foreman.move_idle`), looks whether the crew is blocked and
## shows the hint for it (`Hints`, `HintBox`: what fixes it, an arrow at the menu, then at the card
## or node inside), keeps the flow bar under the counter (`Flow`, `FlowBar`) and the "Next"
## line under it up to date (`NextStep`), and tells the Foreman what has happened so far
## (`Mascot`).

## The guide looks this often, in seconds.
const LOOK_SECONDS: float = 0.5
const RULES: GuideRules = preload("res://data/guide_rules.tres")
const CROWDED_TEXT: String = "Too many raccoons, too little room. Open %s in the tree."
const HAULING_TEXT: String = "Your haulers can't keep up. Hire haulers or build a belt."
const BELT_TEXT: String = "The belt is full. Make it faster in the tree (%s)."
## The flow bar's line under its red link (spec 07 §8).
const DIG_LIMIT: String = "Digging is the limit: hire smashers."
const CARRY_LIMIT: String = "Carrying is the limit: hire haulers."
const LIFT_LIMIT: String = "The lift is the limit: buy %s in the tree."
const BELT_LIMIT: String = "The belt is the limit: buy %s in the tree."
## The tree nodes that make each link faster, the one to buy first first.
const LIFT_NODES: Array[StringName] = [&"fast_lift", &"big_platform", &"lift", &"junk_pipe"]
const BELT_NODES: Array[StringName] = [&"fast_belt", &"wide_belts", &"belt", &"crank_belt"]


## What fixes a problem: the words, and the menu and card or node where it is bought.
class Fix:
	var text: String
	var page: Menus.Page
	var key: StringName

	func _init(new_text: String, new_page: Menus.Page, new_key: StringName) -> void:
		text = new_text
		page = new_page
		key = new_key


var rules: GuideRules = RULES
var main: Main
var hints: Hints
var hint_box: HintBox = HintBox.new()
var next_line: NextLine = NextLine.new()
var flow_bar: FlowBar = FlowBar.new()
## The "PILE FULL" signs at the faces (spec 07 §5), in the world.
var pile_signs: PileSigns
var flow: Flow
## The link the flow bar shows red.
var flow_limit: Flow.Link = Flow.Link.DIG
## The node the "Next" line names now (&"": none).
var next_id: StringName = &""

var _left: float = 0.0


func _init(new_main: Main) -> void:
	main = new_main


func _ready() -> void:
	hints = Hints.new(rules)
	flow = Flow.new(rules.flow_seconds)
	pile_signs = PileSigns.new(main.conveyors)
	main.world.add_child(pile_signs)
	main.hud.add_child(flow_bar)
	flow_bar.chosen.connect(open_link)
	main.hud.add_child(next_line)
	main.hud.add_child(hint_box)
	next_line.clicked.connect(func() -> void: main.menus.show_node(next_id))
	hint_box.clicked.connect(_open_fix)
	look(0.0)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = LOOK_SECONDS
	look(LOOK_SECONDS)


## `seconds` passed: idle workers move on, the hint and the "Next" line show what they should.
func look(seconds: float) -> void:
	var grid: MountainGrid = main.mountain.grid
	var reach: int = main.crew.reach_rows
	Foreman.move_idle(main.pit, grid, main.smashers, reach, rules.idle_seconds)
	var bears: Array[Smasher] = []
	bears.assign(main.bigs)
	Foreman.move_idle(main.pit, grid, bears, reach, rules.idle_seconds, main.lifts)
	_show_hint(hints.tick(seconds, problems()))
	_show_flow(seconds)
	var full: Dictionary[int, Vector2] = full_piles()
	pile_signs.show_full(full)
	_show_next()
	if main.mascot != null:
		main.mascot.look(happened(not full.is_empty()))


## Every big moment of the game so far, in the order the Foreman explains them (spec 07 §9): the
## start, the eras, the new kinds, ladders, lift, belts and the junk pipe, the levels, the first
## find and the first full pile (`full_pile`: a face's pile is full now).
func happened(full_pile: bool) -> Array[StringName]:
	var tree: SkillTree = main.upgrades.tree
	var seen: Array[StringName] = [ForemanTalk.START]
	for era: int in range(2, tree.era() + 1):
		seen.append(ForemanTalk.era_moment(era))
	for item: Upgrades.Item in ForemanTalk.KINDS:
		if main.upgrades.level(item) > 0:
			seen.append(ForemanTalk.KINDS[item])
	for id: StringName in ForemanTalk.NODES:
		if tree.node(id) != null and tree.built(id) > 0:
			seen.append(id)
	for level: int in range(1, main.pit.levels()):
		seen.append(ForemanTalk.level_moment(level))
	if main.finds.spawned > 0:
		seen.append(ForemanTalk.FIRST_FIND)
	if full_pile:
		seen.append(ForemanTalk.FULL_PILE)
	return seen


## What blocks the crew right now.
func problems() -> Array[Hints.Problem]:
	var there: Array[Hints.Problem] = []
	if crowded_level() != &"":
		there.append(Hints.Problem.CROWDED)
	if is_piling_up():
		there.append(Hints.Problem.HAULING)
	if full_belt_fix() != &"":
		there.append(Hints.Problem.BELT_FULL)
	return there


## The next level to open when there are more smashers than the faces have room for; &"" when
## there is room, or no level left to open in this era.
func crowded_level() -> StringName:
	var tree: SkillTree = main.upgrades.tree
	var next: StringName = &""
	for id: StringName in tree.ids():
		var each: SkillNode = tree.node(id)
		if each.effect != &"levels" or tree.is_bought(id) or each.era > tree.era():
			continue
		if next == &"" or tree.price(id) < tree.price(next):
			next = id
	if next == &"" or main.smashers.is_empty():
		return &""
	var rows: float = 0.0
	for level: int in main.pit.levels():
		rows += main.pit.work_at(main.mountain.grid, level, main.crew.reach_rows)
	if rows <= 0.0 or main.smashers.size() <= rules.crowd_per_row * rows:
		return &""
	return next


## More lies around than the haulers can keep up with: the pile at a face is (nearly) full.
func is_piling_up() -> bool:
	var full: float = Smasher.pile_limit_of(main.crew, main.upgrades) * rules.pile_full_share
	for level: int in main.pit.levels():
		var pile: int = main.debris.loose_on(level)
		if pile > 0 and pile >= full:
			return true
	return false


## The levels whose pile is full (`Smasher.pile_limit_of`), and where the sign over each pile stands:
## left of the face, over where things land, never past the shaft wall.
func full_piles() -> Dictionary[int, Vector2]:
	var full: Dictionary[int, Vector2] = {}
	var limit: int = Smasher.pile_limit_of(main.crew, main.upgrades)
	var grid: MountainGrid = main.mountain.grid
	for level: int in main.pit.levels():
		if main.debris.loose_on(level) < limit:
			continue
		var foot: float = grid.rules.face_x + grid.face(main.pit.level_row(level)) * grid.rules.cell
		var wall: float = main.pit.left_edge(level) + PileSigns.LEFT_OF_FACE * 0.5
		var x: float = maxf(foot - PileSigns.LEFT_OF_FACE, wall)
		full[level] = Vector2(x, main.pit.level_y(level) - PileSigns.ABOVE_FLOOR)
	return full


## The node that helps when things wait at a full belt: faster belts, wider belts, else a motor or
## another belt; &"" when
## no belt is full (or nothing more can be bought for it).
func full_belt_fix() -> StringName:
	if not is_belt_full():
		return &""
	var tree: SkillTree = main.upgrades.tree
	for id: StringName in BELT_NODES:
		if tree.is_open(id) and not tree.is_maxed(id):
			return id
	return &""


## Things wait at the start of a belt: as many as `belt_pile` at one of them.
func is_belt_full() -> bool:
	var waiting: int = main.belts.home_pile.size()
	for belt: Belt in main.belts.all:
		waiting = maxi(waiting, main.belts.pile_of(belt).size())
	return waiting >= rules.belt_pile


## The words of a problem's hint and where its fix is bought.
func fix_of(problem: Hints.Problem) -> Fix:
	var tree: SkillTree = main.upgrades.tree
	match problem:
		Hints.Problem.CROWDED:
			var level: StringName = crowded_level()
			return Fix.new(CROWDED_TEXT % tree.node(level).title, Menus.Page.TREE, level)
		Hints.Problem.HAULING:
			return Fix.new(HAULING_TEXT, Menus.Page.CREW, &"hauler")
		Hints.Problem.BELT_FULL:
			var belt: StringName = full_belt_fix()
			return Fix.new(BELT_TEXT % tree.node(belt).title, Menus.Page.TREE, belt)
	return null


## False when a hint would point at a crew card that can't be paid for now (spec 08 §7).
func can_hire(fix: Fix) -> bool:
	if fix.page != Menus.Page.CREW:
		return true
	return main.upgrades.can_buy(Menus.CREW_ITEMS[fix.key], main.stock.diamonds)


func _show_hint(problem: Hints.Problem) -> void:
	var fix: Fix = null if problem == Hints.Problem.NONE else fix_of(problem)
	# Nobody is told to hire what they can't pay for; the flow bar names the limit meanwhile.
	if fix == null or not can_hire(fix):
		hint_box.hide_hint()
		main.menus.point_at(Menus.Page.NONE)
		return
	main.menus.point_at(fix.page, fix.key)
	var button: Rect2 = main.menus.bar_buttons[fix.page].get_global_rect()
	var at: Vector2 = Vector2(button.get_center().x, button.end.y + HintBox.GAP)
	hint_box.show_hint(fix.text, at, main.menus.page != fix.page)


## The hint box was clicked: its menu opens.
func _open_fix() -> void:
	if main.menus.pointed_page != Menus.Page.NONE:
		main.menus.open(main.menus.pointed_page)


func _show_next() -> void:
	var tree: SkillTree = main.upgrades.tree
	next_id = NextStep.pick(tree)
	if next_id == &"":
		next_line.visible = false
		return
	var price: int = tree.price(next_id)
	var wait: String = main.income.wait_text(price - main.stock.diamonds)
	var counter: Control = flow_bar
	next_line.show_step(
		tree.node(next_id).title,
		price,
		wait,
		NextStep.words(tree, next_id),
		counter.get_global_rect()
	)


## How many things each link of the chain has passed in all, in `Flow.Link` order.
func flow_totals() -> PackedInt64Array:
	return PackedInt64Array(
		[
			main.loosened,
			main.debris.carried,
			main.lifts.lifted + main.belts.pumped,
			main.belts.brought,
			main.stock.arrived,
		]
	)


## Which links there are yet: the lift once one stands, the belt once one runs home.
func flow_in_use() -> Array[bool]:
	return [true, true, not main.lifts.all.is_empty(), main.belts.home_running(), true]


## Where things wait in front of a link: piles at the faces, at the lift stops, at a belt.
func flow_waiting() -> Array[bool]:
	var at_lifts: int = 0
	for level: int in main.pit.levels():
		at_lifts += main.lifts.waiting_at(level)
	return [false, is_piling_up(), at_lifts >= rules.lift_pile, is_belt_full(), false]


## What makes `link` faster: the words under the bar when it is the limit, and where it is bought.
func flow_fix(link: Flow.Link) -> Fix:
	match link:
		Flow.Link.DIG:
			return Fix.new(DIG_LIMIT, Menus.Page.CREW, &"smasher")
		Flow.Link.CARRY:
			return Fix.new(CARRY_LIMIT, Menus.Page.CREW, &"hauler")
		Flow.Link.LIFT:
			var lift: StringName = _first_to_buy(LIFT_NODES)
			return Fix.new(LIFT_LIMIT % main.upgrades.tree.node(lift).title, Menus.Page.TREE, lift)
		Flow.Link.BELT:
			var belt: StringName = _first_to_buy(BELT_NODES)
			return Fix.new(BELT_LIMIT % main.upgrades.tree.node(belt).title, Menus.Page.TREE, belt)
	return Fix.new("", Menus.Page.TREE, &"press")


## A link of the flow bar was clicked: the menu that makes it faster opens.
func open_link(link: Flow.Link) -> void:
	var fix: Fix = flow_fix(link)
	if fix.page == Menus.Page.TREE:
		main.menus.show_node(fix.key)
	else:
		main.menus.open(fix.page)


## The first of `ids` that can be bought now; the first of them when none can.
func _first_to_buy(ids: Array[StringName]) -> StringName:
	var tree: SkillTree = main.upgrades.tree
	for id: StringName in ids:
		if tree.is_open(id) and not tree.is_maxed(id):
			return id
	return ids[0]


func _show_flow(seconds: float) -> void:
	flow.sample(seconds, flow_totals())
	var in_use: Array[bool] = flow_in_use()
	flow_limit = Flow.limit(in_use, flow_waiting())
	var rates: Array[float] = []
	for link: int in Flow.NAMES.size():
		rates.append(flow.rate(link as Flow.Link))
	var counter: Control = main.percent_label.get_parent()
	flow_bar.show_flow(
		rates,
		in_use,
		flow_limit,
		flow_fix(flow_limit).text,
		counter.get_global_rect(),
		main.belts.home_per_second()
	)
