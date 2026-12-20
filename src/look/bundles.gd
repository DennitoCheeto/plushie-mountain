class_name Bundles
extends Node2D
## The bundles on the ground (spec 08 §4): where a pile is full, a golem stamps a hauler's load of it
## into one, and a hauler takes it along at once instead of loading thing by thing. The things in it
## keep lying on their level (`Debris` counts and saves them as before); only their heap is gone. This
## says which things are in which bundle, stacks the bundles and draws them.

## Set on the drawing of a thing in a bundle: the `Bundle`.
const BUNDLE: StringName = &"bundle"
## A bundle is this wide and high, and at most this many stand on each other.
const SIZE: Vector2 = Vector2(96.0, 60.0)
const STACK: int = 3
## A new bundle goes on a stack at most this many stacks away.
const SEARCH: int = 12


class Bundle:
	var things: Array[MeshInstance2D] = []
	var level: int = 0
	var stack: int = 0
	var at: Vector2
	var picture: Sprite2D


## Per level, the oldest first.
var _on_level: Dictionary[int, Array] = {}
## What stands on each other, lowest first, by stack and level.
var _stacks: Dictionary[int, Array] = {}


## The bundles on this level, oldest first.
func on(level: int) -> Array:
	return _on_level.get(level, [])


## Every bundle there is.
func all() -> Array[Bundle]:
	var found: Array[Bundle] = []
	for level: int in _on_level:
		found.append_array(_on_level[level])
	return found


## The bundle this thing is in, or null.
static func of(node: MeshInstance2D) -> Bundle:
	return node.get_meta(BUNDLE) if node.has_meta(BUNDLE) else null


## Makes a bundle of `things` on `level`, as near to `x` as a stack has room between `left` and
## `right`; its floor is at `floor_y`.
func make(
	things: Array[MeshInstance2D], level: int, x: float, floor_y: float, left: float, right: float
) -> Bundle:
	var bundle: Bundle = Bundle.new()
	bundle.things = things
	bundle.level = level
	bundle.stack = _free_stack(level, x, left, right)
	bundle.at = Vector2(clampf(bundle.stack * SIZE.x, left, right), floor_y)
	bundle.picture = picture(things[0].get_meta(Mountain.THING, 0))
	add_child(bundle.picture)
	for node: MeshInstance2D in things:
		node.set_meta(BUNDLE, bundle)
		node.position = bundle.at
	(_on_level.get_or_add(level, []) as Array).append(bundle)
	(_stacks.get_or_add(_key(bundle), []) as Array).append(bundle)
	_settle(bundle)
	return bundle


## Takes one thing out of its bundle; the bundle goes with the last one.
func take_out(node: MeshInstance2D) -> void:
	var bundle: Bundle = of(node)
	bundle.things.erase(node)
	node.remove_meta(BUNDLE)
	if not bundle.things.is_empty():
		return
	on(bundle.level).erase(bundle)
	(_stacks[_key(bundle)] as Array).erase(bundle)
	_settle(bundle)
	bundle.picture.queue_free()


## The bundles on `level` further right than `right` move to a stack left of it (the face moved).
func push_along(level: int, left: float, right: float) -> void:
	for bundle: Bundle in on(level):
		if bundle.at.x <= right:
			continue
		(_stacks[_key(bundle)] as Array).erase(bundle)
		_settle(bundle)
		bundle.stack = _free_stack(level, right, left, right)
		bundle.at.x = clampf(bundle.stack * SIZE.x, left, right)
		(_stacks.get_or_add(_key(bundle), []) as Array).append(bundle)
		for node: MeshInstance2D in bundle.things:
			node.position = bundle.at
		_settle(bundle)


## A bundle's picture, standing on its position; `pick` chooses which of them.
static func picture(pick: int) -> Sprite2D:
	var made: Sprite2D = PixelArt.part(
		PixelArt.BUNDLE, PixelArt.BUNDLE_CELL, PixelArt.BUNDLE_FOOT, PixelArt.BUNDLE_PICTURES, 1
	)
	made.frame = posmod(pick, PixelArt.BUNDLE_PICTURES)
	return made


## The nearest stack to `x` with room for one more, or the nearest one when all are full.
func _free_stack(level: int, x: float, left: float, right: float) -> int:
	var nearest: int = roundi(x / SIZE.x)
	for away: int in SEARCH:
		for stack: int in [nearest - away, nearest + away]:
			var inside: bool = stack * SIZE.x >= left and stack * SIZE.x <= right
			if inside and (_stacks.get(stack * 128 + level, []) as Array).size() < STACK:
				return stack
	return nearest


func _key(bundle: Bundle) -> int:
	return bundle.stack * 128 + bundle.level


## Puts everything in the stack of `bundle` where it belongs: one on the other.
func _settle(bundle: Bundle) -> void:
	var stack: Array = _stacks[_key(bundle)]
	for i: int in stack.size():
		var each: Bundle = stack[i]
		each.picture.position = each.at - Vector2(0.0, i * SIZE.y)
