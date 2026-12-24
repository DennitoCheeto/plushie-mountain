class_name TuneSong
extends RefCounted
## One lo-fi tune as it is written (spec 09 §8): the speed, a chord a bar and a melody. `Tune` plays
## it. Notes are MIDI numbers; times are in beats (four a bar).

var title: String
## Beats a minute.
var bpm: float
var bars: int
## One chord a bar, round and round: the bass note first, then the notes of the chord.
var chords: Array[PackedInt32Array]
## The melody of four bars: [beat (0..16), note, length in beats] each.
var melody: Array[Vector3]
## The melody of the next four bars; the two take turns.
var answer: Array[Vector3]


func _init(new_title: String, new_bpm: float, new_bars: int) -> void:
	title = new_title
	bpm = new_bpm
	bars = new_bars
