extends GutTest
## Spec 08d choice 3A (#241): bonks start half as often as before (0.45).

const RULES: CrewRules = preload("res://data/crew_rules.tres")


func test_bonks_start_half_as_often() -> void:
	assert_lte(RULES.bonk_chance, 0.45 / 2.0)
	assert_gt(RULES.bonk_chance, 0.0, "they still happen")
