class_name Main
extends Control
## Start screen of the empty factory build. M1 replaces it with the digging toy.

const TITLE: String = "Lost & Found Mountain"

@onready var _title: Label = %Title


func _ready() -> void:
	_title.text = TITLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
