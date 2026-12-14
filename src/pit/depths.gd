class_name Depths
extends RefCounted
## Where the floors of the pit's levels lie (spec 06 §4, spec 08 §5): the first ones `level_rows` apart, from
## `giant_from` on `giant_rows`, so that the last one lies at the pit's bottom. Level 0 is the ground.

var rules: PitRules
var mountain: MountainRules


func _init(new_rules: PitRules, new_mountain: MountainRules) -> void:
	rules = new_rules
	mountain = new_mountain


## The row a level's floor lies on.
func row(level: int) -> int:
	var giants: int = maxi(0, level - rules.giant_from + 1) if rules.giant_from > 0 else 0
	return -(level - giants) * rules.level_rows - giants * rules.giant_rows


## The world y of a level's floor.
func floor_y(level: int) -> float:
	return mountain.ground_y + below(level)


## How far a level's floor lies below the ground, in world units.
func below(level: int) -> float:
	return -row(level) * mountain.cell


## How far a level's floor lies below the one before, in world units.
func spacing(level: int) -> float:
	return below(level) - below(level - 1)


## True when there is only bare ground under this level's floor.
func is_bottom(level: int) -> bool:
	return -row(level) >= mountain.pit_rows


## How much of its share a level may lack before anyone is sent there (`PitRules.spread_slack`), with
## `levels` open: nothing as long as there are only short ways.
func slack(levels: int) -> float:
	return rules.spread_slack if rules.giant_from > 0 and levels > rules.giant_from else 0.0


## The world y at this many levels below the ground: 6.5 is halfway between the floors of 6 and 7.
func y_of(at: float) -> float:
	var above: int = floori(at)
	return floor_y(above) + (at - above) * spacing(above + 1)


## How many levels below the ground this world y is (the other way round of `y_of`).
func levels_down(y: float) -> float:
	var rows: float = (y - mountain.ground_y) / mountain.cell
	var small: int = rules.giant_from - 1
	if rules.giant_from <= 0 or rows <= small * rules.level_rows:
		return rows / rules.level_rows
	return small + (rows - small * rules.level_rows) / rules.giant_rows
