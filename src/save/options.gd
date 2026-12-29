class_name Options
extends RefCounted
## What the player set in Options (spec 09 §7), kept in its own file beside the save, so that starting
## over keeps it. Without a path (tests) nothing is read or written.

## Where the game keeps them.
const PATH: String = "user://options.cfg"
const SECTION: String = "options"
## How loud a game starts that was never set (PO, spec 08c playtest).
const START_VOLUME: float = 0.5

var path: String = ""
## How loud the sounds are, 0 to 1.
var sound_volume: float = START_VOLUME
var mute_in_background: bool = false
var fullscreen: bool = false
## How much the screen shakes, 0 to 1.
var shake: float = 1.0
var foreman: bool = true
## The lines of keys at the bottom left.
var keys_line: bool = true


func _init(new_path: String = "") -> void:
	path = new_path


## Reads the file. False when there is none yet.
func read() -> bool:
	if path.is_empty():
		return false
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return false
	sound_volume = clampf(float(file.get_value(SECTION, "sound_volume", START_VOLUME)), 0.0, 1.0)
	mute_in_background = bool(file.get_value(SECTION, "mute_in_background", false))
	fullscreen = bool(file.get_value(SECTION, "fullscreen", false))
	shake = clampf(float(file.get_value(SECTION, "shake", 1.0)), 0.0, 1.0)
	foreman = bool(file.get_value(SECTION, "foreman", true))
	keys_line = bool(file.get_value(SECTION, "keys_line", true))
	return true


func write() -> void:
	if path.is_empty():
		return
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, "sound_volume", sound_volume)
	file.set_value(SECTION, "mute_in_background", mute_in_background)
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "shake", shake)
	file.set_value(SECTION, "foreman", foreman)
	file.set_value(SECTION, "keys_line", keys_line)
	var put: Error = file.save(path)
	if put != OK:
		push_warning("Could not save the options to %s: %s" % [path, error_string(put)])


## A save from before there was an options file carries the shake and the Foreman's switch.
func take_from_save(saved: Dictionary) -> void:
	var settings: Dictionary = saved.get("settings", {})
	shake = clampf(float(settings.get("strength", shake)), 0.0, 1.0)
	var talk: Dictionary = saved.get("foreman", {})
	foreman = bool(talk.get("on", foreman))
