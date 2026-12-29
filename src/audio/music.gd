class_name Music
extends Node
## The music: tunes for each place, softly faded into the next (same build as Frogball's music.gd).
## An era plays its own tune first and then takes turns with the tunes of the eras before it.
## Every place goes on where it was left.

const FOLDER: String = "res://src/audio/music/"
const TUNES: Dictionary[StringName, Array] = {
	&"title": ["trash_can_parade"],
	&"era_1": ["tin_can_hop", "trash_can_parade"],
	&"era_2": ["workshop_rattle", "tin_can_hop", "trash_can_parade"],
	&"era_3": ["factory_stomp", "workshop_rattle", "tin_can_hop"],
	&"pit": ["down_the_shaft"],
	&"tree": ["midnight_snack"],
}
## Seconds a change of place takes.
const FADE: float = 1.2
const SILENT_DB: float = -60.0
## A tune is heard this often before the next one of its place has its turn.
const ROUNDS: float = 2.0

## How loud the music is (Options), 0 to 1. The files are loud (-17 LUFS): 0.3 is a good start.
var volume: float = 0.3:
	set(value):
		volume = value
		if _fade != null and _fade.is_running():
			_fade.kill()
			_before.stop()
		_now.volume_db = _loud()
var place: StringName = &""
var tune: String = ""

var _now: AudioStreamPlayer = AudioStreamPlayer.new()
var _before: AudioStreamPlayer = AudioStreamPlayer.new()
var _fade: Tween
var _turn: Dictionary[StringName, int] = {}
var _left_at: Dictionary[String, float] = {}
var _heard: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_now)
	add_child(_before)


func _process(delta: float) -> void:
	if tune == "" or TUNES[place].size() < 2:
		return
	_heard += delta / maxf(Engine.time_scale, 0.001)
	if _heard >= _now.stream.get_length() * ROUNDS:
		_turn[place] = (int(_turn.get(place, 0)) + 1) % TUNES[place].size()
		var next: String = _tune_of(place)
		_left_at.erase(next)
		_change(next)


## Plays what belongs to this place; an empty name fades the music out. Safe to call every frame.
func go(to: StringName) -> void:
	if to == place:
		return
	place = to
	_change("" if to == &"" else _tune_of(to))


## The tune whose turn it is at this place.
func _tune_of(at: StringName) -> String:
	var tunes: Array = TUNES[at]
	var turn: int = _turn.get(at, 0)
	return str(tunes[turn])


func _loud() -> float:
	return linear_to_db(maxf(volume, 0.0001))


func _change(next: String) -> void:
	if next == tune:
		return
	if tune != "":
		_left_at[tune] = _now.get_playback_position()
	tune = next
	_heard = 0.0
	var old: AudioStreamPlayer = _now
	_now = _before
	_before = old
	if _fade != null:
		_fade.kill()
	_now.stop()
	_fade = create_tween().set_parallel().set_ignore_time_scale()
	_fade.tween_property(_before, "volume_db", SILENT_DB, FADE)
	if tune != "":
		var song: AudioStreamOggVorbis = load(FOLDER + tune + ".ogg")
		song.loop = true
		_now.stream = song
		_now.volume_db = SILENT_DB * 0.5
		_now.play(_left_at.get(tune, 0.0))
		_fade.tween_property(_now, "volume_db", _loud(), FADE * 0.5)
	_fade.chain().tween_callback(_before.stop)
