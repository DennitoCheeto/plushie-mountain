extends GutTest
## The game starts and shows its title.


func test_main_scene_shows_title() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	var main: Main = scene.instantiate()
	add_child_autofree(main)
	await wait_physics_frames(2)
	assert_eq(main.title_label.text, Main.TITLE)
	assert_true(main.title_label.is_visible_in_tree())
