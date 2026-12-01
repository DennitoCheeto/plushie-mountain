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
