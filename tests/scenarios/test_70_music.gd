extends GutTest
## The music (spec 09 §8, #248): a tune for every place, looping, with its own slider.

var _main: Main


func before_each() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func test_every_tune_is_there_and_loops() -> void:
	var music: Music = _main.app.music
	for place: StringName in Music.TUNES:
		music.go(place)
		var song: AudioStreamOggVorbis = load(Music.FOLDER + music.tune + ".ogg")
		assert_true(song.loop, music.tune)
		for tune: String in Music.TUNES[place]:
			assert_true(ResourceLoader.exists(Music.FOLDER + tune + ".ogg"), tune)


func test_the_camp_plays_its_tune() -> void:
	assert_eq(_main.app.music.tune, "tin_can_hop")


func test_an_open_page_and_the_title_have_their_own() -> void:
	_main.menus.open(Menus.Page.TREE)
	await wait_process_frames(2)
	assert_eq(_main.app.music.tune, "midnight_snack")
	_main.app.show_title()
	await wait_process_frames(2)
	assert_eq(_main.app.music.tune, "trash_can_parade")


func test_down_in_the_pit_and_a_new_era_change_the_tune() -> void:
	_main.look_at_point(Vector2(Main.SCREEN.x, Main.RULES.ground_y + 600.0))
	await wait_process_frames(2)
	assert_eq(_main.app.music.tune, "down_the_shaft")
	_main.look_at_point(Main.SCREEN / 2.0)
	_main.upgrades.tree.set_level(&"workshop", 1)
	await wait_process_frames(2)
	assert_eq(_main.app.music.tune, "workshop_rattle")


func test_the_music_has_its_own_slider_and_starts_low() -> void:
	assert_eq(_main.app.music.volume, 0.3)
	assert_eq(_main.app.menu.music_label.text, "30%")
	_main.app.menu.music_slider.value = 0.0
	assert_eq(_main.app.options.music_volume, 0.0)
	assert_eq(_main.app.music.volume, 0.0)
