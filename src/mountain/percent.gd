class_name Percent
extends RefCounted
## Writes how much of the mountain is gone. Small values get more decimals, and it always rounds
## down, so it never claims more than was removed.


static func decimals(removed: int, total: int) -> int:
	if removed * 10_000 < total:
		return 6
	if removed * 100 < total:
		return 4
	return 2


static func text(removed: int, total: int) -> String:
	var places: int = decimals(removed, total)
	var per_one: int = int(pow(10, places))
	@warning_ignore("integer_division")
	var units: int = removed * 100 * per_one / total
	@warning_ignore("integer_division")
	var whole: int = units / per_one
	return "%d.%s%%" % [whole, str(units % per_one).pad_zeros(places)]
