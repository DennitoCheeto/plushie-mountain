class_name PitRules
extends Resource
## Balance numbers of the quarry in the pit (spec 06 §4, §5): its levels, the ladders in the shaft
## and how the crew spreads over the levels (data/pit_rules.tres).

@export_group("Levels")
## A new level lies this many rows below the one before (level 0 is the ground).
@export var level_rows: int = 12
## From this depth on they are giants (spec 08 §5, choice 4A), each this many rows below the one before;
## 0: there are none.
@export var giant_from: int = 0
@export var giant_rows: int = 12

@export_group("Ladders")
## Raccoons climb this fast, in pixels per second, before the tree makes them quicker.
@export var climb_speed: float = 110.0
## This many raccoons fit on one ladder at once; the others wait at the shaft. A ladder longer than
## `ladder_rows` holds more, by its length.
@export var ladder_climbers: int = 2
@export var ladder_rows: int = 72
## The shaft has room for this many ladders side by side.
@export var ladder_spots: int = 3
## The builders put up a ladder in this many seconds, and take one down in half the time.
@export var ladder_build_seconds: float = 12.0
## A ladder nobody climbed for this long is taken down again (never the first one).
@export var ladder_idle_seconds: float = 45.0

@export_group("Lifts")
## Each lift hangs in its own well this wide, left of the ladders (the first right next to them).
@export var lift_width: float = 160.0
## Room for this many lifts side by side.
@export var lift_spots: int = 2
## A platform carries this many things per trip before the tree makes it bigger.
@export var lift_load: int = 8
## This many riders (bears) fit on a platform at once, and this many raccoons in the place of one.
@export var lift_riders: int = 1
@export var raccoons_a_rider: int = 8
## A raccoon without a load rides the lift to a depth at least this many rows away; else it climbs.
@export var ride_rows: int = 40
## A lift goes up and down this fast, in pixels per second, before the tree makes it faster.
@export var lift_speed: float = 180.0
## It stands this long at every stop, loading and unloading.
@export var lift_stop_seconds: float = 0.8
## The builders put up a lift in this many seconds, and a new stop on it in this many.
@export var lift_build_seconds: float = 25.0
@export var stop_build_seconds: float = 8.0

@export_group("Piles on the way home")
## So many things wait at the start of the belts home, at the start of a belt along a level and at a
## lift stop at most (#145). Past that the haulers pass it by: they take their loads home on foot, or
## up the ladders; a lift stands at the top until there is room for its load.
@export var waiting_most: int = 400

@export_group("Belts")
## Room for this many belts home side by side (each next one runs on longer legs above the one
## before).
@export var belt_spots: int = 3
## A belt runs this fast, in pixels per second, before the tree makes it faster.
@export var belt_speed: float = 90.0
## Things lie at least this far apart on a belt: it carries `belt_speed / belt_gap` things a second.
@export var belt_gap: float = 30.0
## The builders lay this many pixels of belt a second (twice as fast taking one down).
@export var belt_lay_speed: float = 150.0
## A belt along a level reaches this far from the shaft before the tree makes it longer.
@export var belt_reach: float = 1200.0
## It ends this far before the level's work face, and is only put up once it would reach this far
## past the shaft.
@export var belt_face_gap: float = 80.0
@export var belt_min_length: float = 160.0
## The builders lengthen a belt along a level once the face has moved on this far past its end.
@export var belt_extend_at: float = 200.0
## Spec 08b §4 (A4): where a belt along a level reaches its face, this share of what is knocked loose over
## its band falls straight onto it (`Belts.catch`); the rest lies in the heap for the haulers.
@export var belt_catch: float = 0.2
## A belt along a level nobody used for this long is taken down.
@export var belt_idle_seconds: float = 45.0
## Before the belt gets a motor (era 2), the hand-cranked belt (era 1) runs this share of the speed.
@export var belt_crank_factor: float = 0.35
## A belt fits the crew (spec 08c §5): it carries about `belt_fit_share` of what came to it lately
## (averaged over about `belt_fit_seconds`) plus what waits at it, spread over `belt_drain_seconds`,
## never slower than `belt_min_speed` pixels a second, nor so slow that a thing rides longer than
## `belt_ride_seconds` from one end to the other.
## (`belt_fits` false: they always run flat out, for tests of how a belt carries).
@export var belt_fits: bool = true
@export var belt_fit_share: float = 0.85
@export var belt_fit_seconds: float = 20.0
@export var belt_drain_seconds: float = 12.0
@export var belt_min_speed: float = 90.0
@export var belt_ride_seconds: float = 45.0

@export_group("The junk pipe")
## Things shoot up the junk pipe (era 3) this fast, in pixels per second.
@export var pipe_speed: float = 700.0
## On the ground the pipe goes up this far, over the lift frames, before it bends over to the home
## belts' pile.
@export var pipe_rise: float = 220.0
@export_group("Growing by themselves")
## A machine grows once more has waited at it, without a break for `grow_after` seconds, than it
## carries in `grow_waiting` seconds (or three quarters of `waiting_most`): one delivery is not enough
## (spec 08c §5).
@export var grow_after: float = 15.0
@export var grow_waiting: float = 5.0
## The builders add one lane, belt, platform or pump in this many seconds.
@export var grow_seconds: float = 6.0
## A belt grows to at most this many lanes side by side; then one more belt home is laid.
@export var most_lanes: int = 7
## Each bigger platform or stronger pump carries this many times as much as the one before.
@export var grow_factor: float = 1.5
## Once it has grown (or was levelled up), what waited rushes through: for at most `rush_seconds` the
## belts, lifts and pipe run this many times as fast, if at least `rush_from` things wait at them.
@export var rush_factor: float = 4.0
@export var rush_seconds: float = 8.0
@export var rush_from: int = 40

@export_group("Spreading the crew")
## Every this many seconds the crew is spread over the levels again, moving at most
## `spread_moves` smashers and as many haulers.
@export var spread_seconds: float = 4.0
@export var spread_moves: int = 2
## A depth gets more workers only once it lacks more than this share of those it should have: the way
## between two giant depths is long, so nobody is sent back and forth (`Depths.slack`).
@export var spread_slack: float = 0.2
## A level's haulers follow what lies there, plus this many for each smasher that works there.
@export var haul_per_smasher: float = 2.0
