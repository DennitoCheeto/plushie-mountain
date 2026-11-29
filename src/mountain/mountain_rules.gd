class_name MountainRules
extends Resource
## Balance and layout numbers of the mountain (data/mountain_rules.tres).

@export_group("Size")
## Things in the whole mountain of the final game: the percentage counts against this.
@export var total_things: int = 50_000_000
## The part of the mountain that exists in this version, in cells.
@export var columns: int = 400
@export var rows: int = 120
## Width and height of one cell in pixels (at normal zoom).
@export var cell: float = 40.0

@export_group("Shape")
## World x of the foot of the mountain, and world y of the ground.
@export var face_x: float = 480.0
@export var ground_y: float = 1000.0
## The face moves this many cells to the right per row upwards, plus up to `face_jitter` cells.
@export var face_lean: float = 0.3
@export var face_jitter: int = 1
@export var mountain_seed: int = 7

@export_group("Hands")
## Seconds of holding before a thing pops loose.
@export var pull_seconds: float = 0.15

@export_group("Drawing")
## Typical size of a drawn thing in pixels; above `cell` so that things overlap.
@export var thing_size: float = 52.0
## Cells per side of one drawn block. Removing a thing redraws one block.
@export var chunk_cells: int = 8
## Below this zoom, things are drawn without shading and outlines.
@export var simple_zoom: float = 0.7
## How far the camera pulls back when peeking.
@export var peek_zoom: float = 0.35
## At most this many blocks are built per frame, so zooming never stalls.
@export var chunks_per_frame: int = 6
