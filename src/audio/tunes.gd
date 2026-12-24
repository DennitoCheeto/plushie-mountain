class_name Tunes
extends RefCounted
## The three test tunes of the listening test (spec 09 §8). Once the product owner says yes, the
## title's and the eras' tunes are written here.


static func all() -> Array[TuneSong]:
	return [dusk(), night(), morning()]


## Warm and unhurried: the mountain at dusk.
static func dusk() -> TuneSong:
	var song: TuneSong = TuneSong.new("dusk", 72.0, 16)
	# Fmaj7, Em7, Dm7, Cmaj7.
	song.chords = [
		PackedInt32Array([41, 57, 60, 64, 65]),
		PackedInt32Array([40, 55, 59, 62, 64]),
		PackedInt32Array([38, 57, 60, 62, 65]),
		PackedInt32Array([36, 55, 59, 60, 64]),
	]
	song.melody = [
		Vector3(0.0, 76, 1.5),
		Vector3(1.5, 72, 0.5),
		Vector3(2.0, 69, 1.5),
		Vector3(4.5, 71, 0.5),
		Vector3(5.0, 74, 1.0),
		Vector3(6.0, 71, 2.0),
		Vector3(8.0, 72, 1.5),
		Vector3(9.5, 69, 0.5),
		Vector3(10.0, 65, 1.5),
		Vector3(12.0, 67, 1.0),
		Vector3(13.0, 71, 0.5),
		Vector3(13.5, 72, 2.0),
	]
	song.answer = [
		Vector3(0.5, 69, 0.5),
		Vector3(1.0, 72, 0.5),
		Vector3(1.5, 76, 1.0),
		Vector3(3.0, 77, 0.5),
		Vector3(3.5, 76, 1.5),
		Vector3(6.0, 74, 0.5),
		Vector3(6.5, 71, 1.5),
		Vector3(8.5, 69, 0.5),
		Vector3(9.0, 72, 1.0),
		Vector3(10.0, 74, 1.5),
		Vector3(12.0, 76, 1.0),
		Vector3(13.0, 74, 1.0),
		Vector3(14.0, 72, 2.0),
	]
	return song


## Slower and darker: the night shift.
static func night() -> TuneSong:
	var song: TuneSong = TuneSong.new("night", 64.0, 12)
	# Am9, Dm9, G13, Cmaj7.
	song.chords = [
		PackedInt32Array([33, 55, 60, 64, 71]),
		PackedInt32Array([38, 53, 57, 60, 64]),
		PackedInt32Array([31, 53, 59, 64, 69]),
		PackedInt32Array([36, 55, 59, 64, 67]),
	]
	song.melody = [
		Vector3(1.0, 76, 1.0),
		Vector3(2.0, 74, 0.5),
		Vector3(2.5, 72, 1.5),
		Vector3(5.0, 69, 1.0),
		Vector3(6.0, 72, 2.0),
		Vector3(9.0, 71, 1.0),
		Vector3(10.0, 69, 0.5),
		Vector3(10.5, 67, 1.5),
		Vector3(12.5, 64, 0.5),
		Vector3(13.0, 67, 2.5),
	]
	song.answer = [
		Vector3(0.0, 69, 0.5),
		Vector3(0.5, 72, 0.5),
		Vector3(1.0, 76, 2.5),
		Vector3(4.0, 77, 1.0),
		Vector3(5.0, 76, 1.0),
		Vector3(6.0, 74, 1.5),
		Vector3(8.5, 74, 0.5),
		Vector3(9.0, 71, 2.0),
		Vector3(12.0, 72, 3.5),
	]
	return song


## Brighter, with a bit of a skip: setting off in the morning.
static func morning() -> TuneSong:
	var song: TuneSong = TuneSong.new("morning", 82.0, 16)
	# Cmaj7, Am7, Fmaj7, G7.
	song.chords = [
		PackedInt32Array([36, 55, 59, 60, 64]),
		PackedInt32Array([33, 55, 57, 60, 64]),
		PackedInt32Array([41, 57, 60, 64, 65]),
		PackedInt32Array([31, 55, 59, 62, 65]),
	]
	song.melody = [
		Vector3(0.0, 67, 0.5),
		Vector3(0.5, 72, 0.5),
		Vector3(1.0, 76, 1.0),
		Vector3(2.5, 74, 0.5),
		Vector3(3.0, 72, 1.0),
		Vector3(4.0, 69, 1.5),
		Vector3(5.5, 72, 0.5),
		Vector3(6.0, 76, 1.5),
		Vector3(8.0, 77, 0.5),
		Vector3(8.5, 76, 0.5),
		Vector3(9.0, 72, 1.0),
		Vector3(10.5, 69, 1.0),
		Vector3(12.0, 71, 0.5),
		Vector3(12.5, 74, 0.5),
		Vector3(13.0, 79, 1.0),
		Vector3(14.0, 74, 1.5),
	]
	song.answer = [
		Vector3(0.0, 79, 1.0),
		Vector3(1.0, 76, 0.5),
		Vector3(1.5, 72, 1.5),
		Vector3(4.5, 72, 0.5),
		Vector3(5.0, 74, 0.5),
		Vector3(5.5, 76, 1.0),
		Vector3(7.0, 72, 1.0),
		Vector3(8.0, 69, 1.0),
		Vector3(9.0, 72, 0.5),
		Vector3(9.5, 77, 2.0),
		Vector3(12.0, 74, 1.0),
		Vector3(13.0, 71, 1.0),
		Vector3(14.0, 72, 2.0),
	]
	return song
