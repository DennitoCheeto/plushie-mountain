class_name MountainRules
extends Resource
## Balance and layout numbers of the mountain (data/mountain_rules.tres).

@export_group("Size")
## The mountain, in cells: how wide, and how tall it may stand. Every thing in it is real, and the
## counter counts against all of them (spec 06 §3, choice 1A).
@export var columns: int = 400
@export var rows: int = 120
## How deep the pit of junk under the mountain goes, in cells (spec 06 §4). None by default.
@export var pit_rows: int = 0
## Empty columns of ground in front, where things can tumble to.
@export var apron: int = 3
## Width and height of one cell in pixels.
@export var cell: float = 40.0

@export_group("Shape")
## World x of the foot of the mountain, and world y of the ground.
@export var face_x: float = 480.0
@export var ground_y: float = 1000.0
@export var mountain_seed: int = 7

@export_group("Falling")
## A column may stand this many things higher than its neighbour; more slides.
@export var max_step: int = 3
## How many of the steps in the untouched face are already that steep, in percent.
@export var critical_percent: int = 60
## Seconds between two waves of sliding.
@export var slide_seconds: float = 0.07
## A wall: a column standing more than `crumble_step` things higher than its neighbour crumbles
## (spec 08b §5). It slides up to `crumble_waves` more times in every wave, until a slope is left.
@export var crumble_step: int = 7
@export var crumble_waves: int = 3
## How fast falling things speed up, in pixels per second per second.
@export var gravity: float = 2600.0

@export_group("Heavy things")
## How many things in a thousand are heavy (a suitcase, an armchair). None by default; the game's
## number is in the data file.
@export var heavy_per_mille: int = 0
## At the bottom of the pit this many more in a thousand are heavy; halfway down, half as many.
@export var pit_heavy_per_mille: int = 0
## Columns in front of this one hold no heavy things, so the first digging is never blocked.
@export var heavy_first_column: int = 0
## A heavy thing is drawn this much bigger than junk.
@export var heavy_growth: float = 1.7
## The grandfather clock stands on top of this column of the untouched mountain (none below 0), and
## is drawn this much bigger than junk. Heavy: bringing it down is the first big moment.
@export var clock_column: int = -1
@export var clock_growth: float = 2.6
## Cracks a heavy thing takes before it breaks into normal junk (spec 07 §6); the clock takes
## `clock_hits`. A little mallet adds two cracks per hit, better tools, bears and stomps more
## (`CrewRules.tool_cracks`, `big_cracks`, `stomp_cracks`), a punch of bare hands `hand_cracks`, and one
## more for every fist level (`Hands.cracks`). A save keeps these two numbers, so that its
## cracks still mean the same when they change (`MountainGrid.load_save`).
@export var heavy_hits: int = 24
@export var clock_hits: int = 48
@export var hand_cracks: int = 2
## A heavy thing that slides down this many rows or more at once cracks `fall_cracks` times.
@export var fall_crack_rows: int = 6
@export var fall_cracks: int = 12

@export_group("Hands")
## Seconds of holding before a thing pops loose.
@export var pull_seconds: float = 0.15

@export_group("Drawing")
## Typical size of a drawn thing in pixels; above `cell` so that things overlap.
@export var thing_size: float = 52.0

@export_group("Shaft")
## The shaft (spec 06 §4) is dug into this many of the apron's columns, next to the pit: the
## hard ground there never slides. None by default.
@export var shaft_columns: int = 0

@export_group("Loose things")
## At most this many things lie or fly around at once (spec 07 §4); above it the ones lying longest
## that no hauler goes for are pressed at once, as if hauled home. Every loose thing costs the
## computer work. 0: no limit.
@export var most_loose: int = 0
