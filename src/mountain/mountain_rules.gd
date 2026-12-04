class_name MountainRules
extends Resource
## Balance and layout numbers of the mountain (data/mountain_rules.tres).

@export_group("Size")
## Things in the whole mountain of the final game: the percentage counts against this.
@export var total_things: int = 50_000_000
## The part of the mountain that exists in this version, in cells.
@export var columns: int = 400
@export var rows: int = 120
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
## How fast falling things speed up, in pixels per second per second.
@export var gravity: float = 2600.0

@export_group("Heavy things")
## How many things in a thousand are heavy (a suitcase, an armchair). None by default; the game's
## number is in the data file.
@export var heavy_per_mille: int = 0
## Columns in front of this one hold no heavy things, so the first digging is never blocked.
@export var heavy_first_column: int = 0
## A heavy thing is drawn this much bigger than junk.
@export var heavy_growth: float = 1.7
## The grandfather clock stands on top of this column of the untouched mountain (none below 0), and
## is drawn this much bigger than junk. Heavy: bringing it down is the first big moment.
@export var clock_column: int = -1
@export var clock_growth: float = 2.6

@export_group("Hands")
## Seconds of holding before a thing pops loose.
@export var pull_seconds: float = 0.15

@export_group("Drawing")
## Typical size of a drawn thing in pixels; above `cell` so that things overlap.
@export var thing_size: float = 52.0
