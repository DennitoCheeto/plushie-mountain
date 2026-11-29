extends GutTest
## Many bumps must never turn into noise, and every material sounds its own.


func test_the_same_sound_needs_a_short_pause() -> void:
	var gate: SoundGate = SoundGate.new()
	assert_true(gate.allow(Sounds.WOOD, 1.0))
	assert_false(gate.allow(Sounds.WOOD, 1.01))
	assert_true(gate.allow(Sounds.METAL, 1.01))
	assert_true(gate.allow(Sounds.WOOD, 1.2))


func test_a_storm_of_bumps_is_capped() -> void:
	var gate: SoundGate = SoundGate.new()
	var names: Array[StringName] = [Sounds.SOFT, Sounds.WOOD, Sounds.METAL]
	var heard: int = 0
	for i: int in 3000:
		if gate.allow(names[i % 3], i * 0.001):
			heard += 1
	# Three seconds of non-stop bumping: at most four sounds per quarter second.
	assert_lte(heard, 48)
	assert_gt(heard, 20)


func test_materials_sound_different() -> void:
	var soft: PackedByteArray = Sounds.stream(Sounds.SOFT).data
	var wood: PackedByteArray = Sounds.stream(Sounds.WOOD).data
	var metal: PackedByteArray = Sounds.stream(Sounds.METAL).data
	assert_ne(soft, wood)
	assert_ne(wood, metal)
	assert_ne(soft, metal)
	assert_eq(Sounds.of_stuff(ThingKind.Stuff.METAL), Sounds.METAL)
