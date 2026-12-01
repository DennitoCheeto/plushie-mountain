extends GutTest
## Every kind of thing has its worth in the data file, and different things are worth different
## amounts (a book more than a button).

const CAMP: CampRules = preload("res://data/camp_rules.tres")


func test_every_kind_of_thing_has_a_worth_in_the_data() -> void:
	for kind: ThingKind in ThingBook.junk():
		assert_true(CAMP.worth.has(kind.id), "%s has no worth" % kind.id)
		assert_gt(CAMP.worth_of(kind.id), 0, "%s is worth nothing" % kind.id)


func test_a_book_is_worth_more_than_a_button() -> void:
	assert_gt(CAMP.worth_of(&"book"), CAMP.worth_of(&"button"))


func test_a_load_is_worth_the_sum_of_its_things() -> void:
	var cargo: Array[StringName] = [&"book", &"button", &"book", &"no such thing"]
	var expected: int = 2 * CAMP.worth_of(&"book") + CAMP.worth_of(&"button") + CAMP.default_worth
	assert_eq(CAMP.worth_of_load(cargo), expected)
