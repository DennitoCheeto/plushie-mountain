class_name SaveFile
extends RefCounted
## Reads and writes the save on disk. A save is written to a spare file first and only then put in
## place, so that a crash while writing never ruins the last good save.

## Where the game saves; tests use their own files.
const PATH: String = "user://save.dat"
## Raised when the save changes in a way old saves cannot be read any more.
const VERSION: int = 1
const SPARE: String = ".new"
## Every save starts with this, so that some other file is never mistaken for one.
const MARK: String = "LOST-AND-FOUND-SAVE"


## Writes `data` to `path`. False when that did not work (the old save then stays).
static func write(path: String, data: Dictionary) -> bool:
	var saved: Dictionary = data.duplicate()
	saved["version"] = VERSION
	var file: FileAccess = FileAccess.open(path + SPARE, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save to %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_pascal_string(MARK)
	file.store_var(saved)
	file.close()
	var put: Error = DirAccess.rename_absolute(path + SPARE, path)
	if put != OK:
		push_warning("Could not save to %s: %s" % [path, error_string(put)])
		return false
	return true


## The data saved at `path`, or an empty dictionary when there is none or it cannot be read.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	if file.get_length() <= MARK.length() or file.get_pascal_string() != MARK:
		push_warning("%s is not a save; starting fresh." % path)
		return {}
	var data: Variant = file.get_var()
	if not data is Dictionary:
		push_warning("The save at %s cannot be read; starting fresh." % path)
		return {}
	var saved: Dictionary = data
	if saved.get("version", 0) != VERSION:
		push_warning("The save at %s is from another version; starting fresh." % path)
		return {}
	return saved


## Removes the save, so that the next start is a fresh one.
static func erase(path: String) -> void:
	for each: String in [path, path + SPARE]:
		if FileAccess.file_exists(each):
			DirAccess.remove_absolute(each)
