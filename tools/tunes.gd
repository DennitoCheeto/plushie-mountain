extends SceneTree
## Writes the tunes as sound files, to listen to them (spec 09 §8):
##   Godot --headless --path . -s tools/tunes.gd -- out=<folder>


func _initialize() -> void:
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	if out == "":
		push_error("tunes.gd needs out=<folder>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var number: int = 1
	for song: TuneSong in Tunes.all():
		var started: int = Time.get_ticks_msec()
		var wav: AudioStreamWAV = Tune.play(song)
		var file: String = out.path_join("tune-%d-%s.wav" % [number, song.title])
		wav.save_to_wav(file)
		print("TUNE %s %.1f s, made in %d ms" % [file, wav.get_length(), Time.get_ticks_msec() - started])
		number += 1
	quit()
