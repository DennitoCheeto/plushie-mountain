extends GutTest
## Tool arithmetic.

const TOOLS: ToolRules = preload("res://data/tool_rules.tres")
const PILE: PileRules = preload("res://data/pile_rules.tres")


func test_pull_goes_to_the_target_and_is_capped() -> void:
	assert_eq(DigMath.pull(Vector2.ZERO, Vector2(10, 0), 5.0, 1000.0), Vector2(50, 0))
	assert_eq(DigMath.pull(Vector2.ZERO, Vector2(900, 0), 5.0, 1000.0).length(), 1000.0)


func test_gust_pushes_away_and_ends_at_its_edge() -> void:
	assert_gt(DigMath.gust(Vector2.ZERO, Vector2(50, 0), 200.0, 100.0).x, 0.0)
	assert_eq(DigMath.gust(Vector2.ZERO, Vector2(250, 0), 200.0, 100.0), Vector2.ZERO)


func test_gust_lifts_soft_things_but_not_metal() -> void:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
	var near: Vector2 = Vector2(0, -40)
	var push: float = DigMath.gust(Vector2.ZERO, near, TOOLS.blow_radius, TOOLS.blow_force).length()
	assert_gt(push, PILE.soft_mass * gravity)
	assert_gt(push, PILE.wood_mass * gravity)
	assert_lt(push, PILE.metal_mass * gravity)


func test_brush_needs_movement() -> void:
	var still: Vector2 = DigMath.sweep(Vector2.ZERO, Vector2(10, 0), 1.0, 60.0)
	var moving: Vector2 = DigMath.sweep(Vector2.ZERO, Vector2(600, 0), 1.0, 60.0)
	assert_eq(still, Vector2.ZERO)
	assert_gt(moving.x, 0.0)
