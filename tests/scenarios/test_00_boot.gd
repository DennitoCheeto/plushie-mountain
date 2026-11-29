extends GutTest
## The game starts and shows its title.


func test_main_scene_shows_title() -> void:
	var scene: PackedScene = load("res://src/main/main.tscn")
	var main: Main = scene.instantiate()
	add_child_autofree(main)
	await wait_physics_frames(2)
	var title: Label = main.get_node("%Title")
	assert_eq(title.text, Main.TITLE)
	assert_true(title.is_visible_in_tree())
