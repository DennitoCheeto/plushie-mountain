class_name Stock
extends RefCounted
## What has arrived at the base: the honest count behind the percentage, and the diamonds the press
## made of it.

var arrived: int = 0
var diamonds: int = 0


## `things` arrived and were pressed into `worth` diamonds.
func deliver(things: int, worth: int) -> void:
	if things <= 0:
		return
	arrived += things
	diamonds += maxi(worth, 0)


## Pays with diamonds. Spending never touches what arrived. False when there are not enough.
func spend(amount: int) -> bool:
	if amount < 0 or amount > diamonds:
		return false
	diamonds -= amount
	return true


## Diamonds that come back (a raccoon sent away, spec 07 §10). Never touches what arrived.
func give_back(amount: int) -> void:
	diamonds += maxi(amount, 0)


func to_save() -> Dictionary:
	return {"arrived": arrived, "diamonds": diamonds}


func load_save(data: Dictionary) -> void:
	arrived = maxi(data.get("arrived", 0), 0)
	diamonds = maxi(data.get("diamonds", 0), 0)
