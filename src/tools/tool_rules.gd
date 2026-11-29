class_name ToolRules
extends Resource
## Balance numbers of the four digging tools (data/tool_rules.tres).

@export_group("Grab")
## How eagerly a held thing follows the mouse (per second).
@export var grab_stiffness: float = 16.0

@export_group("Scoop")
@export var scoop_radius: float = 90.0
@export var scoop_count: int = 12
@export var scoop_stiffness: float = 9.0
## How tightly the scooped things bunch together (0 = one point, 1 = as they were).
@export var scoop_squeeze: float = 0.6

@export_group("Brush")
@export var brush_radius: float = 75.0
## Share of the mouse speed a brushed thing takes over.
@export var brush_strength: float = 0.9
## The brush only works while the mouse moves faster than this.
@export var brush_min_speed: float = 60.0

@export_group("Blow")
@export var blow_radius: float = 220.0
## Push at the middle of the gust. Gravity pulls with mass * 600, so light things fly and heavy stay.
@export var blow_force: float = 1500.0
