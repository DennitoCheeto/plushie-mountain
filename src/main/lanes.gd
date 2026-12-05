class_name Lanes
extends RefCounted
## The lanes that keep a big crew readable (spec 05 §3): bears and golems at the back, raccoons in
## the middle, vehicles in front. Each lane ends at an empty node among the world's children; what
## walks in a lane goes just before its end, so each lane is drawn over the ones behind it.

enum Lane { BACK, MIDDLE, FRONT }

## The back lane is this much higher on the ground: further away.
const BACK_RISE: float = 8.0

var _ends: Array[Node2D] = []


## Puts the ends of the lanes into `world`, after everything already in it.
func _init(world: Node2D) -> void:
	for lane: int in Lane.size():
		var end: Node2D = Node2D.new()
		end.name = "End of lane %d" % lane
		world.add_child(end)
		_ends.append(end)


## The lane a worker walks in: bears and golems at the back, raccoons in the middle.
static func of(gremlin: Gremlin) -> Lane:
	return Lane.BACK if gremlin is BigGremlin or gremlin is Golem else Lane.MIDDLE


## How much higher than the middle lane a lane walks on the ground.
static func rise(lane: Lane) -> float:
	return BACK_RISE if lane == Lane.BACK else 0.0


## Moves `node`, a child of the world, into `lane`, in front of what is already in it.
func put(node: Node2D, lane: Lane) -> void:
	node.get_parent().move_child(node, spot(lane))


## The world's child index where the next thing of `lane` goes.
func spot(lane: Lane) -> int:
	return _ends[lane].get_index()


## Where the next vehicle goes.
func front_spot() -> int:
	return spot(Lane.FRONT)
