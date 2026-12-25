class_name Guide
extends Node
## Never stuck (spec 06 §7). Twice a second it sends smashers and bears that found nothing to hit
## to a level where there is something (`Foreman.move_idle`) and tells the Foreman what has happened so
## far (`Mascot`).
##
## One voice (spec 08b §4): `NextStep.pick` decides what to buy next, once a look (`next_id`). The "Next"
## line, the line under the flow bar (`FlowBar`) and the hint when the crew is blocked (`Hints`,
## `HintBox`, with an arrow at the menu, then at the card inside) all name that and nothing else.

## The guide looks this often, in seconds.
const LOOK_SECONDS: float = 0.5
const RULES: GuideRules = preload("res://data/guide_rules.tres")
## The hint when the crew is blocked: what is wrong, the next depth and where it is bought.
const CROWDED_TEXT: String = "Too many raccoons, too little room. Dig %s in %s."
## The line under the flow bar (spec 07 §8): what the limit is, and who already helps there by itself.
const LIMIT_TEXTS: Dictionary[Flow.Link, String] = {
	Flow.Link.DIG: "Digging is the limit: haulers help dig.",
	Flow.Link.CARRY: "Carrying is the limit: smashers help carry.",
	Flow.Link.LIFT: "The lift is the limit: the builders make it bigger.",
	Flow.Link.BELT: "The belt is the limit: the builders make it bigger.",
}
const NEXT_TEXT: String = " Next: %s"
## The machines that make each link faster, the one to level up first first.
const LIFT_MACHINES: Array[StringName] = [&"lift", &"pipe"]
const BELT: StringName = &"belt"
const PRESS: StringName = &"press"

var rules: GuideRules = RULES
var main: Main
var hints: Hints
var hint_box: HintBox = HintBox.new()
var next_line: NextLine = NextLine.new()
var flow_bar: FlowBar = FlowBar.new()
var flow: Flow
## The link the flow bar shows red.
var flow_limit: Flow.Link = Flow.Link.DIG
## The node or machine every hint names now (&"": none).
var next_id: StringName = &""

var _left: float = 0.0


func _init(new_main: Main) -> void:
	main = new_main


func _ready() -> void:
	hints = Hints.new(rules)
	flow = Flow.new(rules.flow_seconds)
	main.hud.add_child(flow_bar)
	flow_bar.chosen.connect(open_link)
	main.hud.add_child(next_line)
	main.hud.lines_at_top.append_array([flow_bar, next_line])
	main.hud.add_child(hint_box)
	next_line.clicked.connect(_open_next)
	hint_box.clicked.connect(_open_fix)
	# The Foreman in the skill tree knows what he said outside of it.
	main.menus.tree_foreman.talk = main.mascot.talk
	main.menus.tree_foreman.line_seconds = rules.foreman_line_seconds
	main.menus.tree_map.popped.connect(func(_id: StringName) -> void: main.sounds.pop())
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
	var problem: Hints.Problem = hints.tick(seconds, problems())
	next_id = NextStep.pick(main.upgrades, problem == Hints.Problem.CROWDED)
	_show_hint(problem)
	_show_flow(seconds)
	_show_next()
	if main.mascot != null:
		main.mascot.look(happened(not full_piles().is_empty()))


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
	for step: StringName in ForemanTalk.MACHINES:
		if main.upgrades.machines.stands(step):
			seen.append(ForemanTalk.MACHINES[step])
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
	if is_crowded():
		there.append(Hints.Problem.CROWDED)
	return there


## There are more smashers than the faces have room for, and the shaft can be dug deeper in this era.
func is_crowded() -> bool:
	if not main.upgrades.machines.is_open(Pit.SHAFT) or main.smashers.is_empty():
		return false
	var rows: float = 0.0
	for level: int in main.pit.levels():
		rows += main.pit.work_at(main.mountain.grid, level, main.crew.reach_rows)
	return rows > 0.0 and main.smashers.size() > rules.crowd_per_row * rows


## More lies around than the haulers can keep up with: the pile at a face is (nearly) full.
func is_piling_up() -> bool:
	var full: float = Smasher.pile_limit_of(main.crew, main.upgrades) * rules.pile_full_share
	for level: int in main.pit.levels():
		var pile: int = main.debris.loose_on(level)
		if pile > 0 and pile >= full:
			return true
	return false


## The haulers clear the faces: at every one almost nothing lies.
func is_cleared_up() -> bool:
	var full: float = Smasher.pile_limit_of(main.crew, main.upgrades) * rules.pile_gone_share
	for level: int in main.pit.levels():
		if main.debris.loose_on(level) > full:
			return false
	return true


## The levels whose pile is full (`Smasher.pile_limit_of`): nobody digs there until some is carried off.
func full_piles() -> Array[int]:
	var full: Array[int] = []
	var limit: int = Smasher.pile_limit_of(main.crew, main.upgrades)
	for level: int in main.pit.levels():
		if main.debris.loose_on(level) >= limit:
			full.append(level)
	return full


## Things wait at the start of a belt: as many as `belt_pile` at one of them.
func is_belt_full() -> bool:
	var waiting: int = main.belts.home_pile.size()
	for belt: Belt in main.belts.all:
		waiting = maxi(waiting, main.belts.pile_of(belt).size())
	return waiting >= rules.belt_pile


## The hint for what blocks the crew: its box names what is next, as every hint does.
func _show_hint(problem: Hints.Problem) -> void:
	if problem == Hints.Problem.NONE or not main.upgrades.machines.is_open(Pit.SHAFT):
		hint_box.hide_hint()
		main.menus.point_at(Menus.Page.NONE)
		return
	var page: Menus.Page = Menus.Page.MACHINES
	main.menus.point_at(page, next_id)
	var button: Rect2 = main.menus.bar_buttons[page].get_global_rect()
	var at: Vector2 = Vector2(button.get_center().x, button.end.y + HintBox.GAP)
	hint_box.show_hint(crowded_words(), at, main.menus.page != page)


## "Too many raccoons, too little room. Dig Depth 2 in Machines > Shaft."
func crowded_words() -> String:
	var gear: Upgrades = main.upgrades
	var depth: String = gear.machines.next_step(Pit.SHAFT).title
	return CROWDED_TEXT % [depth, NextStep.title(gear, Pit.SHAFT)]


## The hint box was clicked: its menu opens.
func _open_fix() -> void:
	if main.menus.pointed_page != Menus.Page.NONE:
		main.menus.open(main.menus.pointed_page)


func _show_next() -> void:
	var gear: Upgrades = main.upgrades
	if next_id == &"":
		next_line.visible = false
		return
	var price: int = NextStep.price(gear, next_id)
	var wait: String = main.income.wait_text(price - main.stock.diamonds)
	var counter: Control = flow_bar
	next_line.show_step(
		NextStep.title(gear, next_id),
		price,
		wait,
		NextStep.words(gear, next_id),
		counter.get_global_rect()
	)


## The "Next" line was clicked: the menu opens at what it names.
func _open_next() -> void:
	if NextStep.is_machine(main.upgrades, next_id):
		main.menus.show_machine(next_id)
	else:
		main.menus.show_node(next_id)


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


## The line under the bar: what the limit is, and what is next (the same as everywhere).
func limit_words(link: Flow.Link) -> String:
	var words: String = LIMIT_TEXTS.get(link, "")
	if words.is_empty() or next_id == &"":
		return words
	return words + NEXT_TEXT % NextStep.title(main.upgrades, next_id)


## A link of the flow bar was clicked: the menu with what it is about opens.
func open_link(link: Flow.Link) -> void:
	match link:
		Flow.Link.DIG, Flow.Link.CARRY:
			main.menus.open(Menus.Page.CREW)
		Flow.Link.LIFT:
			var open: Array[StringName] = LIFT_MACHINES.filter(main.upgrades.machines.is_open)
			main.menus.show_machine(LIFT_MACHINES[0] if open.is_empty() else open[0])
		Flow.Link.BELT:
			main.menus.show_machine(BELT)
		_:
			main.menus.show_node(PRESS)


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
		limit_words(flow_limit),
		counter.get_global_rect(),
		main.belts.home_per_second()
	)
