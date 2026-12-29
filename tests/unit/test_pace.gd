extends GutTest
## Spec 07 §7 (#119): walking, climbing and swinging have a top speed in the data; upgrades past it
## make loads bigger or hits stronger, so the numbers still go up. Tree nodes left over from an
## earlier era cost more in a later one, like hires.

## Every walking, climbing and tool node, all levels.
const FAST: Dictionary = {
	"workshop": 1,
	"factory": 1,
	"quick_feet": 3,
	"lanterns": 2,
	"paved_road": 2,
	"quick_climb": 2,
	"big_mallet": 1,
	"pickaxe": 1,
	"drill": 1,
}

var _gear: Upgrades


func before_each() -> void:
	_gear = Upgrades.new(Main.SHOP, Main.TREE)


func test_below_the_top_speed_upgrades_still_make_raccoons_faster() -> void:
	GearKit.give(_gear, {"quick_feet": 1, "big_mallet": 1, "quick_climb": 1})
	assert_almost_eq(_gear.walk_factor(), _gear.tree.factor(&"walk"), 0.0001)
	assert_almost_eq(_gear.tool_time_factor(), _gear.tree.factor(&"tool"), 0.0001)
	var pit: Pit = Pit.new(Main.PIT, Main.RULES, _gear)
	var climb: float = Main.PIT.climb_speed * _gear.machines.factor(&"climb")
	assert_almost_eq(pit.climb_speed(), climb, 0.0001)
	assert_eq(_gear._load_factor(), 1.0, "no bigger loads yet")
	assert_eq(_gear._hit_factor(), 1.0, "no stronger hits yet")


func test_raccoons_never_walk_climb_or_swing_faster_than_their_top_speed() -> void:
	GearKit.give(_gear, FAST)
	for i: int in 2:
		_gear.statues.add(_walk_find())
	assert_gt(_gear.tree.factor(&"walk"), Main.SHOP.walk_top, "the tree goes past the top")
	assert_eq(_gear.walk_factor(), Main.SHOP.walk_top)
	assert_lt(_gear.tree.factor(&"tool"), Main.SHOP.swing_top, "the tools go past the top")
	assert_eq(_gear.tool_time_factor(), Main.SHOP.swing_top)
	var pit: Pit = Pit.new(Main.PIT, Main.RULES, _gear)
	assert_lte(pit.climb_speed(), Main.PIT.climb_speed * Main.SHOP.climb_top + 0.001)


func test_past_the_top_speed_loads_get_bigger_and_hits_stronger() -> void:
	var slow: Upgrades = Upgrades.new(Main.SHOP, Main.TREE)
	var tree: Dictionary = FAST.duplicate()
	for id: String in ["quick_feet", "lanterns", "paved_road", "drill"]:
		tree.erase(id)
	tree["quick_feet"] = 1
	GearKit.give(slow, tree)
	GearKit.give(_gear, FAST)
	var walked: float = _gear.tree.factor(&"walk") * _gear.factor(&"road") / Main.SHOP.walk_top
	assert_almost_eq(_gear._load_factor(), walked, 0.0001, "what is left over makes loads bigger")
	assert_gt(_gear.carry(Main.CREW.carry), slow.carry(Main.CREW.carry), "a bigger load")
	var full: int = 10 + Main.SHOP.cart_holds(0)
	assert_eq(_gear.carry(10, 1.0), roundi(full * _gear._load_factor()))
	var swung: float = Main.SHOP.swing_top / _gear.tree.factor(&"tool")
	assert_almost_eq(_gear._hit_factor(), swung, 0.0001, "what is left over makes hits stronger")
	var bare: float = Main.CREW.things_per_hit
	assert_gt(_gear.things_per_hit(bare), slow.things_per_hit(bare), "every hit knocks more loose")
	assert_gt(_gear.big_things(100), 100, "bears hit harder too")


func test_no_price_changes_with_the_era() -> void:
	var bare: int = _gear.tree.node(&"quick_feet").prices[0]
	var ladders: int = _gear.machines.step_named(&"ladders_1").price
	for bought: Dictionary in [{}, {"workshop": 1}, {"workshop": 1, "factory": 1}]:
		GearKit.give(_gear, bought)
		assert_eq(_gear.tree.price(&"quick_feet"), bare, str(bought))
		assert_eq(_gear.machines.price(&"lift"), ladders, str(bought))


## A find whose statue makes the crew walk faster.
func _walk_find() -> StringName:
	for each: FindInfo in Main.FINDS.kinds:
		if each.effect == &"walk":
			return each.id
	return &""
