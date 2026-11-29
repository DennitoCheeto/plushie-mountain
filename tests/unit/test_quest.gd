extends GutTest
## What is missing, and when a hint is due.


func _quest() -> Quest:
	return Quest.new(TreasureBook.all().slice(0, 3), 60.0)


func test_finding_everything_completes_the_quest() -> void:
	var quest: Quest = _quest()
	for kind: ThingKind in quest.wanted:
		assert_false(quest.is_complete())
		assert_true(quest.is_missing(kind.id))
		quest.find(kind.id)
		assert_false(quest.is_missing(kind.id))
	assert_true(quest.is_complete())


func test_junk_is_never_wanted() -> void:
	assert_false(_quest().is_missing(&"sock"))


func test_hint_is_due_after_sixty_seconds_and_resets_on_a_find() -> void:
	var quest: Quest = _quest()
	quest.tick(59.0)
	assert_false(quest.needs_hint())
	quest.tick(1.5)
	assert_true(quest.needs_hint())
	quest.find(quest.wanted[0].id)
	assert_false(quest.needs_hint())


func test_every_treasure_has_a_line_and_its_own_look() -> void:
	var junk: Array = ThingBook.junk().map(func(kind: ThingKind) -> StringName: return kind.id)
	for kind: ThingKind in TreasureBook.all():
		assert_true(TreasureBook.LINES.has(kind.id))
		assert_false(junk.has(kind.id))
		assert_gt(ThingMesh.of(kind, 1.0).get_surface_count(), 0)
