class_name CrewRules
extends Resource
## Balance numbers of the gremlins (data/crew_rules.tres).

@export_group("Moving")
## Pixels per second.
@export var walk_speed: float = 200.0
## How far in front of the foot of the mountain a gremlin stands, in pixels.
@export var stand_off: float = 120.0

@export_group("Hauling")
## Where home is: the haulers carry everything to this spot. The mountain starts at about 480, so
## -5300 is about three screens away.
@export var home_x: float = 90.0
## Things a raccoon carries in its paws at once; a hauler's wheelbarrow or cart adds to it
## (`ShopRules.cart_extra_carry`).
@export var carry: int = 3
## Loading a hauler's whole wheelbarrow takes this long, thing by thing, however big it is: a few
## seconds, so that haulers make many trips and junk goes home in a steady stream (spec 08c §4). A
## smasher's paws fill at the same pace.
@export var load_seconds: float = 4.0
## How close a lying thing must be to be picked up, in pixels.
@export var pickup_reach: float = 60.0
## A face knocks things loose until this many lie there or fly to it (spec 07 §5); every thing a
## hauler carries more than with its first wheelbarrow (baskets, carts) adds `pile_per_carry`. All
## piles together never hold more than `piles_most`, however many levels are open: well under
## `MountainRules.most_loose`, so the crew's work is never pressed before somebody carried it (#145).
@export var pile_limit: int = 60
@export var pile_per_carry: int = 8
@export var piles_most: int = 3000
## Your fist throws a handful straight into the press from at most this far away (spec 08b §5); else onto
## the nearest belt or lift stop of its level.
@export var throw_home_reach: float = 1200.0
## Your fist grabs from a pile that holds this share of its limit (spec 08b §5).
@export var grab_from: float = 0.5
## The crew balances itself (spec 08b §4): a smasher or bear who helps carry brings this share of a
## hauler's load, and walks this many times as fast as one.
@export var helper_load: float = 0.25
@export var smasher_carry_pace: float = 0.8
## Smashers and bears help carry only when the pile at their face is full (spec 08c §4), one every
## this many seconds on a level, not all at once (#145).
@export var helper_seconds: float = 4.0
## With nothing to carry, a hauler knocks things loose with its bare paws, this many times as many a
## second as a smasher.
@export var paw_share: float = 0.35

@export_group("Smashing")
@export var windup_seconds: float = 0.42
@export var leap_seconds: float = 0.3
@export var back_seconds: float = 0.42
## Things one hit knocks loose.
@export var things_per_hit: float = 1.0
## It aims at one of this many rows above the ground.
@export var reach_rows: int = 6
## Cracks one hit leaves in a heavy thing, by tool level (the little mallet first, the drill
## last): any raccoon breaks one in the end, the drill in a few hits (spec 07 §6).
@export var tool_cracks: PackedInt32Array = [2, 4, 6, 8]

@export_group("Bonks")
## Chance that a thing coming down on a head bonks it.
@export var bonk_chance: float = 0.225
## A thing must come down at least this fast to hurt, in pixels per second.
@export var bonk_fall_speed: float = 120.0
## How long a bonked gremlin sees stars after it has landed.
@export var daze_seconds: float = 1.6
## After getting up, it cannot be bonked for this long.
@export var bonk_grace_seconds: float = 6.0

@export_group("Big gremlin")
## How many times as big as a gremlin it is drawn.
@export var big_scale: float = 2.6
## Spec 08c §8: bears of one level stand this far apart, in a row of at most `big_row`; more of them
## stand between those of the row, one half step further back.
@export var big_gap: float = 150.0
@export var big_row: int = 5
## Its swing takes this many times as long as a smasher's.
@export var big_swing_factor: float = 2.5
## Things one hit knocks loose, taken from this many rows at once: a whole chunk.
@export var big_things_per_hit: int = 10
@export var big_chunk_rows: int = 4
## Cracks one of its hits leaves in a heavy thing.
@export var big_cracks: int = 8
## It walks this many times as fast as a gremlin.
@export var big_walk_factor: float = 0.6

@export_group("Junk golem")
@export var golem_scale: float = 2.2
@export var golem_walk_factor: float = 0.5
## A long way with nothing to carry it goes in leaps, this many times as fast as it walks.
@export var golem_bound_factor: float = 4.0
## One stomp every this many seconds. It brings down a piece of the wall in front of it: `stomp_rows`
## rows (as tall as the golem) and `stomp_columns` columns deep, and leaves `stomp_cracks` cracks in
## every heavy thing in it (spec 08 §4).
@export var stomp_seconds: float = 2.4
## One bundle out of the pile takes this many stamps, and all of them together these many seconds.
@export var pack_stamps: int = 4
@export var pack_seconds: float = 10.0
@export var stomp_rows: int = 10
@export var stomp_columns: float = 10.0
@export var stomp_cracks: int = 8
## At a full pile a stomp presses what lies within this many pixels into a bundle: a hauler's load.
@export var pack_reach: float = 200.0

@export_group("Trucks")
## The driver throws one thing into the bed every this many seconds, from within `truck_reach`
## pixels of the middle of the bed.
@export var truck_load_seconds: float = 0.5
@export var truck_reach: float = 140.0
## With something in the bed and nothing loaded for this long, it drives home anyway.
@export var truck_patience_seconds: float = 4.0
## Trucks driving the same way keep at least this far apart: a convoy.
@export var convoy_gap: float = 470.0
## Tipping the bed at the press takes this long.
@export var tip_seconds: float = 1.2

@export_group("Digger")
## One scoop (down, up, over the truck and back) takes this long; it takes things within
## `digger_reach` pixels of where the bucket comes down.
@export var scoop_seconds: float = 1.6
@export var digger_reach: float = 120.0
## It drives this fast to the truck being loaded, in pixels per second.
@export var digger_speed: float = 300.0

@export_group("Catapult")
## Winding the arm back, the flight up the mountain, and tumbling back down, in seconds.
@export var catapult_windup_seconds: float = 1.0
@export var fling_seconds: float = 1.4
@export var tumble_seconds: float = 1.0
## Seeing stars after the tumble, before walking back to the catapult.
@export var catapult_daze_seconds: float = 0.8
