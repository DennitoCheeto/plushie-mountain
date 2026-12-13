class_name NodeText
extends RefCounted
## What a skill tree node does, in words for its text box (spec 07 §8): what it does now (the levels
## that stand) and what its next level does. A level's value is the node's whole value at that level,
## not the step from the level before (`SkillNode.values`).

const NOTHING_YET: String = "nothing yet"
const ALL_BOUGHT: String = "all bought"


## What the node does with the levels that stand now.
static func now(tree: SkillTree, id: StringName) -> String:
	var built: int = tree.built(id)
	return NOTHING_YET if built == 0 else value(tree.node(id), built)


## What the node does once its next level stands.
static func next(tree: SkillTree, id: StringName) -> String:
	var each: SkillNode = tree.node(id)
	var level: int = tree.level(id)
	return ALL_BOUGHT if level >= each.levels() else value(each, level + 1)


## What `each` does at `level` (1 is its first level).
static func value(each: SkillNode, level: int) -> String:
	var v: float = each.values[clampi(level, 1, each.values.size()) - 1]
	match each.effect:
		&"press":
			return "the press pays %s" % times(v)
		&"tool":
			return "a swing takes %s of the time" % percent(v)
		&"walk":
			return "haulers walk %s as fast" % times(v)
		&"helmet":
			return "bonked %s as often" % percent(v)
		&"daze":
			return "dazed %s as long" % percent(v)
		&"hire_price":
			return "hires cost %s" % percent(v)
		&"pull":
			return "you pull things in %s of the time" % percent(v)
		&"shockwave":
			return "the punch circle is %s as wide" % times(v)
		&"stamina":
			return "you punch at full strength %s as long" % times(v)
		&"rest":
			return "your fist is rested in %s of the time" % percent(v)
		&"build":
			return "building takes %s of the time" % percent(v)
		&"find_time":
			return "the next find in %s of the time" % percent(v)
		&"stomp":
			return "a stomp shakes %s as wide" % times(v)
		&"climb":
			return "climbing %s as fast" % times(v)
		&"lift_speed":
			return "lifts move %s as fast" % times(v)
		&"belt_speed":
			return "belts run %s as fast" % times(v)
		&"room":
			return "room for %d more raccoons" % roundi(v)
		&"hit_things":
			return "a hit knocks loose %s as much" % times(v)
		&"mega":
			return "%s of hits are mega hits" % percent(v)
		&"carry":
			return "a load is %s as big" % times(v)
		&"fist":
			return "the punch circle %d wider" % roundi(v)
		&"big_hit":
			return "%s per bear hit" % things(v)
		&"ladders":
			return "up to %d more ladders in the shaft" % roundi(v)
		&"lifts":
			return counted(v, "lift")
		&"lift_load":
			return "%s per lift trip" % things(v)
		&"belts":
			return counted(v, "belt") + " home"
		&"belt_reach":
			return "level belts reach %s further" % Short.number(roundi(v))
		&"pipe":
			return "the pipe sucks up %d things a second" % roundi(v)
		&"era":
			return "era %d: %s" % [each.era + 1, SkillTree.ERA_NAMES[each.era + 1]]
		&"levels":
			return "%s is dug" % each.title
		&"crank_belt":
			return "a hand-cranked belt home"
		&"level_belts":
			return "belts along every level"
		&"belt_lanes":
			return "two lanes on every belt"
	return each.hint


## A factor as "x1.5".
static func times(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return "x%d" % roundi(v)
	return "x" + String.num(v, 2)


## A share as "75%".
static func percent(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)


## A bonus of things as "+2 things".
static func things(v: float) -> String:
	var count: int = roundi(v)
	return "+%d %s" % [count, "thing" if count == 1 else "things"]


## "1 lift", "2 lifts".
static func counted(v: float, what: String) -> String:
	var count: int = roundi(v)
	return "%d %s%s" % [count, what, "" if count == 1 else "s"]
