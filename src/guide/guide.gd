class_name Guide
extends Node
## Never stuck (spec 06 §7). Twice a second it sends smashers and bears that found nothing to hit
## to a level where there is something (`Foreman.move_idle`), looks whether the crew is blocked and
## shows the hint for it (`Hints`, `HintBox`: what fixes it, an arrow at the menu, the card or
## node blinking inside), and keeps the "Next" line under the counter up to date (`NextStep`).

## The guide looks this often, in seconds.
const LOOK_SECONDS: float = 0.5
const RULES: GuideRules = preload("res://data/guide_rules.tres")
const HEAVY_TEXT: String = "Too heavy! A Bear breaks these. Crew menu > Bear."
const HEAVY_LOCKED_TEXT: String = "Too heavy! A Bear breaks these: build The garage, then hire one."
const CROWDED_TEXT: String = "Too many raccoons, too little room. Open %s in the tree."
const HAULING_TEXT: String = "Your haulers can't keep up. Hire haulers or build a belt."
const BELT_TEXT: String = "The belt is full. Make it faster in the tree (%s)."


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
## The node the "Next" line names now (&"": none).
var next_id: StringName = &""

var _left: float = 0.0


func _init(new_main: Main) -> void:
	main = new_main


func _ready() -> void:
	hints = Hints.new(rules)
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
	_show_next()


## What blocks the crew right now.
func problems() -> Array[Hints.Problem]:
	var there: Array[Hints.Problem] = []
	if is_heavy_blocking():
		there.append(Hints.Problem.HEAVY)
	if crowded_level() != &"":
		there.append(Hints.Problem.CROWDED)
	if is_piling_up():
		there.append(Hints.Problem.HAULING)
	if full_belt_fix() != &"":
		there.append(Hints.Problem.BELT_FULL)
	return there


## A smasher has stood idle, with nowhere better to go, where heavy things block its rows.
func is_heavy_blocking() -> bool:
	for each: Smasher in main.smashers:
		if each.idle_for < rules.idle_seconds or each.is_strong():
			continue
		if main.pit.work_at(main.mountain.grid, each.level, main.crew.reach_rows, true) > 0.0:
			return true
	return false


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
	var strong: bool = main.smashers[0].is_strong()
	for level: int in main.pit.levels():
		rows += main.pit.work_at(main.mountain.grid, level, main.crew.reach_rows, strong)
	if rows <= 0.0 or main.smashers.size() <= rules.crowd_per_row * rows:
		return &""
	return next


## More lies around than the haulers can keep up with.
func is_piling_up() -> bool:
	var lying: int = 0
	for level: int in main.pit.levels():
		lying += main.debris.lying_on(level)
	var most: float = maxf(rules.pile_least, rules.pile_per_hauler * main.haulers.size())
	return lying > most


## The node that helps when things wait at a full belt: faster belts, else a second belt; &"" when
## no belt is full (or nothing more can be bought for it).
func full_belt_fix() -> StringName:
	var waiting: int = main.belts.home_pile.size()
	for belt: Belt in main.belts.all:
		waiting = maxi(waiting, main.belts.pile_of(belt).size())
	if waiting < rules.belt_pile:
		return &""
	var tree: SkillTree = main.upgrades.tree
	for id: StringName in [&"fast_belt", &"belt"]:
		if tree.is_open(id) and not tree.is_maxed(id):
			return id
	return &""


## The words of a problem's hint and where its fix is bought.
func fix_of(problem: Hints.Problem) -> Fix:
	var tree: SkillTree = main.upgrades.tree
	match problem:
		Hints.Problem.HEAVY:
			if main.upgrades.is_open(Upgrades.Item.BIG):
				return Fix.new(HEAVY_TEXT, Menus.Page.CREW, &"big_gremlin")
			var step: StringName = NextStep.toward(tree, &"workshop")
			return Fix.new(HEAVY_LOCKED_TEXT, Menus.Page.TREE, &"workshop" if step == &"" else step)
		Hints.Problem.CROWDED:
			var level: StringName = crowded_level()
			return Fix.new(CROWDED_TEXT % tree.node(level).title, Menus.Page.TREE, level)
		Hints.Problem.HAULING:
			return Fix.new(HAULING_TEXT, Menus.Page.CREW, &"hauler")
		Hints.Problem.BELT_FULL:
			var belt: StringName = full_belt_fix()
			return Fix.new(BELT_TEXT % tree.node(belt).title, Menus.Page.TREE, belt)
	return null


func _show_hint(problem: Hints.Problem) -> void:
	var fix: Fix = null if problem == Hints.Problem.NONE else fix_of(problem)
	if fix == null:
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
	var counter: Control = main.percent_label.get_parent()
	next_line.show_step(
		tree.node(next_id).title,
		price,
		wait,
		NextStep.words(tree, next_id),
		counter.get_global_rect()
	)
