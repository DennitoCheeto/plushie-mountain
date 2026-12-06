class_name Lift
extends RefCounted
## One lift in the shaft (spec 06 §5): a platform on a rope in its own well left of the ladders,
## with a stop at every level the builders have put one up for. It fetches what waits at a stop,
## carries it up and tips it out at the top, and bears ride it between the levels. Pure logic: what
## it carries is whatever the caller handed to `Pit.drop` (the game hands it drawings of things).
## `Pit` runs it; `Shaft` draws it.

## Which well it hangs in (0: the one next to the ladders).
var spot: int = 0
var build: Pit.Build = Pit.Build.PUTTING_UP
## How much of it stands while the builders put it up (0..1).
var share: float = 0.0
## How many levels it stops at, the ground included (levels 0 .. stops - 1).
var stops: int = 0
## How far the builders have put up its next stop (0..1).
var stop_share: float = 0.0
## Where the platform's floor is, in levels below the ground (0: at the top; 1.5: halfway between
## level 1 and level 2).
var at: float = 0.0
## The level it goes to or stands at.
var target: int = 0
## Seconds it still stands at its stop, loading and unloading.
var wait: float = 0.0
## What lies on the platform, first loaded first.
var load: Array = []
## Who rides it (instance ids), and the level each rides to.
var riders: Dictionary[int, int] = {}


## True while it stands, put up, at a stop.
func is_standing() -> bool:
	return build == Pit.Build.UP and at == float(target)


## True when it stops at `level` (put up, and a stop built there).
func reaches(level: int) -> bool:
	return build == Pit.Build.UP and level >= 0 and level < stops
