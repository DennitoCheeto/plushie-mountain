class_name GuideRules
extends Resource
## The numbers of "never stuck" (spec 06 §7): when an idle worker moves on, and when the crew counts
## as blocked so that a hint shows (data/guide_rules.tres).

## A smasher that found nothing to hit for this long goes to a level where there is something.
@export var idle_seconds: float = 1.5
## A problem must last this long before its hint shows (so that a short jam does not nag).
@export var hint_seconds: float = 8.0
## Things pile up at the dig when a face's pile (`Smasher.pile_limit_of`) is at least this share
## of full (spec 07 §5: a full face stops digging).
@export var pile_full_share: float = 0.9
## The faces are cleared up when no pile is more than this share of full (spec 08c §6).
@export var pile_gone_share: float = 0.15
## The work faces are crowded when there are more smashers than this many per row they can work.
@export var crowd_per_row: float = 3.0
## The belt is full when this many things wait at a belt's start.
@export var belt_pile: int = 40
## The lift is the limit when this many things wait at its stops, all levels together.
@export var lift_pile: int = 80
## The flow bar's numbers count the last this many seconds.
@export var flow_seconds: float = 10.0
## A line of the Foreman (spec 07 §9) shows this long when nobody clicks it, then the next one comes.
@export var foreman_line_seconds: float = 9.0
