class_name CrewRules
extends Resource
## Balance numbers of the gremlins (data/crew_rules.tres).

@export_group("Moving")
## Pixels per second.
@export var walk_speed: float = 200.0
## How far in front of the foot of the mountain a gremlin stands, in pixels.
@export var stand_off: float = 120.0

@export_group("Smashing")
@export var windup_seconds: float = 0.42
@export var leap_seconds: float = 0.3
@export var back_seconds: float = 0.42
## Things one hit knocks loose.
@export var things_per_hit: int = 2
## It aims at one of this many rows above the ground.
@export var reach_rows: int = 6
