class_name Stock
extends RefCounted
## What has arrived home: the honest count behind the percentage, and the buttons it earned.

var arrived: int = 0
var buttons: int = 0


func deliver(things: int, buttons_per_thing: int) -> void:
	if things <= 0:
		return
	arrived += things
	buttons += things * buttons_per_thing
