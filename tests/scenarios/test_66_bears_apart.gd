extends GutTest
## Spec 08c §8 (#216): bears no longer stand on top of each other.

## Home right next to the mountain, so the bears are quickly at it.
const SHORT_ROAD_HOME: float = -300.0
const RICH: int = 2_000_000_000

var _main: Main


func before_each() -> void:
	seed(216)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	_main.crew = Main.CREW.duplicate()
	_main.crew.home_x = SHORT_ROAD_HOME
	add_child_autofree(_main)
	_main.stock.diamonds = RICH
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_seven_bears_each_have_their_own_spot() -> void:
	GearKit.give(_main.upgrades, {"tents": 3, "workshop": 1})
	for i: int in 7:
		assert_true(_main.buy(Upgrades.Item.BIG))
	Engine.time_scale = 4.0
	await wait_seconds(20.0)
	var spots: Array[float] = []
	for bear: BigGremlin in _main.bigs:
		spots.append(bear.stand_x())
	spots.sort()
	for i: int in spots.size() - 1:
		assert_gt(spots[i + 1] - spots[i], 60.0, "apart: %s" % [spots])
