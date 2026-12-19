class_name Hints
extends RefCounted
## When the crew is blocked, which hint shows (spec 06 §7). A problem must last `hint_seconds`
## before its hint shows; the hint goes away the moment it is fixed, and comes back only once the
## problem has lasted that long again, so it never nags. One hint at a time, the first in
## `Problem`'s order.

## What can block the crew, the most important first. Too much lying around or a full belt no longer
## does: the crew balances itself and the machines grow by themselves (spec 08b §4).
enum Problem { NONE, CROWDED }

var rules: GuideRules
## The problem whose hint shows now.
var shown: Problem = Problem.NONE

## How long each problem has lasted without a break, in seconds.
var _lasted: Dictionary[Problem, float] = {}


func _init(new_rules: GuideRules) -> void:
	rules = new_rules


## `delta` seconds passed, and these problems are there now. Gives the one whose hint shows.
func tick(delta: float, there: Array[Problem]) -> Problem:
	shown = Problem.NONE
	for problem: Problem in Problem.values():
		if problem == Problem.NONE:
			continue
		_lasted[problem] = _lasted.get(problem, 0.0) + delta if problem in there else 0.0
		if shown == Problem.NONE and _lasted[problem] >= rules.hint_seconds:
			shown = problem
	return shown


## How long this problem has lasted without a break.
func lasted(problem: Problem) -> float:
	return _lasted.get(problem, 0.0)
