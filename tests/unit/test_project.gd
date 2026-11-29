extends GutTest
## Project settings the factory relies on.


func test_untyped_code_is_an_error() -> void:
	assert_eq(ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration"), 2)
