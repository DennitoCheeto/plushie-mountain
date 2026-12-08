class_name GuideRules
extends Resource
## The numbers of "never stuck" (spec 06 §7): when an idle worker moves on, and when the crew counts
## as blocked so that a hint shows (data/guide_rules.tres).

## A smasher that found nothing to hit for this long goes to a level where there is something.
@export var idle_seconds: float = 1.5
## A problem must last this long before its hint shows (so that a short jam does not nag).
@export var hint_seconds: float = 8.0
## Things pile up at the dig when more lie around than this many per hauler, and at least
## `pile_least`.
@export var pile_per_hauler: float = 12.0
@export var pile_least: int = 60
## The work faces are crowded when there are more smashers than this many per row they can work.
@export var crowd_per_row: float = 3.0
## The belt is full when this many things wait at a belt's start.
@export var belt_pile: int = 40
## The lift is the limit when this many things wait at its stops, all levels together.
@export var lift_pile: int = 80
## The flow bar's numbers count the last this many seconds.
@export var flow_seconds: float = 10.0
