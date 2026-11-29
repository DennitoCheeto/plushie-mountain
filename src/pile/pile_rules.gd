class_name PileRules
extends Resource
## Balance numbers of the pile and the digging tools (data/pile_rules.tres).

@export_group("Pile")
@export var thing_count: int = 400
## Collision size compared to the drawn size. Below 1, things overlap and can hide each other.
@export var collider_scale: float = 0.66
@export var soft_mass: float = 0.6
@export var wood_mass: float = 1.2
@export var metal_mass: float = 4.0
## Nothing may move faster than this (pixels per second), so nothing tunnels through walls.
@export var max_speed: float = 1600.0
## How much bigger than their basic size things are.
@export var thing_scale: float = 1.25
@export var linear_damp: float = 2.0
@export var angular_damp: float = 2.5
