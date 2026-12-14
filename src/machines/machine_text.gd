class_name MachineText
extends RefCounted
## What a machine does, in words for its card (spec 08 §5): everything its levels do now, and what
## the next one does.

const NOTHING_YET: String = "nothing yet"


## What the machine does with the levels that stand now: one short phrase per effect.
static func now(machines: Machines, id: StringName) -> String:
	var phrases: PackedStringArray = []
	var last: Dictionary[StringName, MachineStep] = machines.standing_effects(id)
	for effect: StringName in last:
		# The motor took over from the hand crank.
		if effect == &"crank_belt" and last.has(&"belts"):
			continue
		phrases.append(value(last[effect]))
	return NOTHING_YET if phrases.is_empty() else ", ".join(phrases)


## The next level: its name and what the machine does with it; "" when every level is bought.
static func next(machines: Machines, id: StringName) -> String:
	var step: MachineStep = machines.next_step(id)
	if step == null:
		return ""
	var does: String = value(step)
	return does if does.ends_with(step.title) else "%s: %s" % [step.title, does]


## What a machine does with `step`.
static func value(step: MachineStep) -> String:
	var v: float = step.value
	match step.effect:
		&"depths":
			return "open down to Depth %d" % roundi(v)
		&"ladders":
			return "up to %d ladders" % (1 + roundi(v))
		&"climb":
			return "climbing %s" % NodeText.times(v)
		&"lifts":
			return NodeText.counted(v, "lift")
		&"lift_speed":
			return "lift speed %s" % NodeText.times(v)
		&"lift_load":
			return "%s a trip" % NodeText.things(v)
		&"crank_belt":
			return "one slow belt, cranked by hand"
		&"belts":
			return NodeText.counted(v, "motor belt")
		&"belt_speed":
			return "belt speed %s" % NodeText.times(v)
		&"belt_lanes":
			return "%d lanes on every belt" % (1 + roundi(v))
		&"depth_belts":
			return "a belt along every depth"
		&"belt_reach":
			return "they reach %s further" % Short.number(roundi(v))
		&"pipe":
			return "sucks up %d things a second" % roundi(v)
	return step.title
