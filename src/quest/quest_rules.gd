class_name QuestRules
extends Resource
## Balance numbers of the search (data/quest_rules.tres).

@export var wanted_count: int = 3
## Seconds without a find before a hint twinkles.
@export var hint_seconds: float = 60.0
## A hiding place may show at most this share of the wanted thing.
@export var max_visible_share: float = 0.3
## Wanted things are hidden at least this far apart (pixels).
@export var spacing: float = 260.0
