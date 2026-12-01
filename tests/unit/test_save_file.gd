extends GutTest
## The save on disk: what is written comes back, and a missing or broken save means a fresh start.

const PATH: String = "user://test_save_file.dat"


func before_each() -> void:
	SaveFile.erase(PATH)


func after_all() -> void:
	SaveFile.erase(PATH)


func test_what_is_written_comes_back() -> void:
	var data: Dictionary = {"ids": PackedInt32Array([4, 2, 7]), "nested": {"zoom": 0.5}}
	assert_true(SaveFile.write(PATH, data))
	var read: Dictionary = SaveFile.read(PATH)
	assert_eq(read["ids"], PackedInt32Array([4, 2, 7]))
	assert_eq(read["nested"], {"zoom": 0.5})
	assert_eq(read["version"], SaveFile.VERSION)


func test_writing_again_replaces_the_save_and_leaves_no_spare() -> void:
	assert_true(SaveFile.write(PATH, {"diamonds": 1}))
	assert_true(SaveFile.write(PATH, {"diamonds": 2}))
	assert_eq(SaveFile.read(PATH)["diamonds"], 2)
	assert_false(FileAccess.file_exists(PATH + SaveFile.SPARE))


func test_no_save_means_a_fresh_start() -> void:
	assert_eq(SaveFile.read(PATH), {})


func test_a_broken_save_means_a_fresh_start() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("not a save at all")
	file.close()
	assert_eq(SaveFile.read(PATH), {})


func test_a_save_of_another_version_means_a_fresh_start() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_pascal_string(SaveFile.MARK)
	file.store_var({"version": SaveFile.VERSION + 1, "diamonds": 5})
	file.close()
	assert_eq(SaveFile.read(PATH), {})


func test_erasing_means_a_fresh_start() -> void:
	SaveFile.write(PATH, {"diamonds": 1})
	SaveFile.erase(PATH)
	assert_false(FileAccess.file_exists(PATH))
	assert_eq(SaveFile.read(PATH), {})
