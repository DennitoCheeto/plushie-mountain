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


## Pays with buttons. Spending never touches what arrived. False when there are not enough.
func spend(amount: int) -> bool:
	if amount < 0 or amount > buttons:
		return false
	buttons -= amount
	return true
