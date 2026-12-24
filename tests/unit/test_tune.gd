extends GutTest
## Spec 09 §8 (#201): the tune maker and the three test tunes.

## Bars rendered here: enough for the chords, the drums and the melody.
const BARS: int = 6


func test_there_are_three_tunes_with_notes_in_time() -> void:
	var tunes: Array[TuneSong] = Tunes.all()
	assert_eq(tunes.size(), 3)
	for song: TuneSong in tunes:
		var seconds: float = song.bars * Tune.BEATS_PER_BAR * 60.0 / song.bpm
		assert_between(seconds, 30.0, 60.0, "%s is a short tune" % song.title)
		assert_eq(song.chords.size(), 4, song.title)
		for phrase: Array[Vector3] in [song.melody, song.answer]:
			var free_from: float = 0.0
			for note: Vector3 in phrase:
				assert_true(note.x >= free_from, "%s: one note at a time" % song.title)
				free_from = note.x + note.z
			assert_true(free_from <= 16.0, "%s: a phrase is four bars" % song.title)


func test_off_beats_come_late_and_beats_on_time() -> void:
	var song: TuneSong = TuneSong.new("even", 60.0, 1)
	assert_almost_eq(Tune.seconds_at(song, 2.0), 2.0, 0.001)
	assert_almost_eq(Tune.seconds_at(song, 2.5), 2.0 + Tune.SWING, 0.001)
	assert_almost_eq(Tune.seconds_at(song, 3.0), 3.0, 0.001)


func test_a_tune_is_heard_throughout_never_clips_and_starts_and_ends_silent() -> void:
	var song: TuneSong = Tunes.dusk()
	var mix: PackedFloat32Array = Tune.samples(song, BARS)
	var bar: int = int(Tune.BEATS_PER_BAR * 60.0 / song.bpm * Synth.RATE)
	assert_eq(mix.size(), int((BARS * 4 * 60.0 / song.bpm + Tune.TAIL) * Synth.RATE))
	var loudest: float = 0.0
	for i: int in mix.size():
		loudest = maxf(loudest, absf(mix[i]))
	assert_almost_eq(loudest, Tune.PEAK, 0.001)
	for which: int in BARS:
		var energy: float = 0.0
		for i: int in range(which * bar, (which + 1) * bar):
			energy += mix[i] * mix[i]
		assert_gt(sqrt(energy / bar), 0.03, "bar %d is heard" % which)
	assert_almost_eq(mix[0], 0.0, 0.001)
	assert_almost_eq(mix[mix.size() - 1], 0.0, 0.001)


func test_the_same_tune_sounds_the_same_every_time() -> void:
	var one: AudioStreamWAV = Tune.play(Tunes.night(), 1)
	var two: AudioStreamWAV = Tune.play(Tunes.night(), 1)
	assert_eq(one.data, two.data)
	assert_eq(one.mix_rate, Synth.RATE)
