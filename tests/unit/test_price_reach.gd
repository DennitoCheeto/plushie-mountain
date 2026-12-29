extends GutTest
## Spec 08d §4 (#242): in the balance model's play, the first level of an upgrade costs at most about
## 10 minutes of income when it opens, and every area has something to buy within that while it has
## anything left. The other ways of playing come with #243.

const WITHIN_SECONDS: float = 600.0
## In the first minutes the income is only starting.
const FROM_SECONDS: float = 120.0
## The marked big goals (spec 08d §4), which may take longer.
const BIG_GOALS: Array[StringName] = [&"workshop", &"factory"]

## Id of a node or machine step that opened -> the seconds of income it cost then.
var _opened: Dictionary[String, float] = {}
## Area id -> the longest its cheapest next node was, in seconds of income.
var _furthest: Dictionary[StringName, float] = {}
var _model: Balance


func before_all() -> void:
	_model = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(Main.SHOP, Main.TREE))
	_model.choose = _look
	_model.play(60.0 * 3600.0)


## Takes note of what can be bought, and buys the cheapest as the model does.
func _look(next: Dictionary[String, int]) -> String:
	var income: float = _model.income()
	var cheapest_of: Dictionary[StringName, float] = {}
	for name: String in next:
		var seconds: float = next[name] / maxf(income, 1e-9)
		var node: SkillNode = _model.gear.tree.node(StringName(name))
		if node != null:
			cheapest_of[node.branch] = minf(cheapest_of.get(node.branch, INF), seconds)
		if not _opened.has(name):
			var first: bool = node == null or _model.gear.tree.level(node.id) == 0
			_opened[name] = seconds if first else 0.0
	if _model.removed > 0.0 and income * FROM_SECONDS > 0.0 and _model.levels() > 1:
		for area: StringName in cheapest_of:
			_furthest[area] = maxf(_furthest.get(area, 0.0), cheapest_of[area])
	return _model._cheapest_of(next)


func test_a_first_level_is_in_reach_when_it_opens() -> void:
	assert_gt(_opened.size(), 50, "the play opened things")
	for name: String in _opened:
		if StringName(name) in BIG_GOALS or _model.gear.tree.node(StringName(name)) == null:
			continue
		assert_lte(
			_opened[name], WITHIN_SECONDS, "%s cost %.0f s of income" % [name, _opened[name]]
		)


func test_every_area_has_something_in_reach() -> void:
	assert_eq(_furthest.size(), Main.TREE.areas.size(), "every area was seen")
	for area: StringName in _furthest:
		assert_lte(
			_furthest[area], WITHIN_SECONDS, "%s: %.0f s of income" % [area, _furthest[area]]
		)
