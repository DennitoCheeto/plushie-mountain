class_name Fleet
extends RefCounted
## Every vehicle: the trucks, the diggers, the catapults and their daredevil gremlins. Makes them
## (out of the factory door, or where they were when the game was saved), puts them in the world,
## tells them about each other, saves them and passes on what they do.

## A truck or a digger tipped these things (the ids of their kinds) into the press.
signal delivered(kinds: Array[StringName])
## A `who` (&"truck", &"digger") brought this many things to the end of its way (`WorkLog`).
signal dropped_off(count: int, who: StringName)
## A truck left the pile with its load.
signal set_off(at: Vector2)
## A digger's bucket came out of the pile here.
signal scooped(at: Vector2)
## A thing came loose in a catapult's crater; it should land at `land_x`, at the foot.
signal knocked(kind: ThingKind, flyer: MeshInstance2D, land_x: float)
## A catapult let go, and its daredevil blasted a crater this wide.
signal flung(at: Vector2)
signal blasted(at: Vector2, radius: float)

var trucks: Array[Truck] = []
var diggers: Array[Digger] = []
var catapults: Array[Catapult] = []
var daredevils: Array[Daredevil] = []

var _world: Node2D
var _debris: Debris
var _mountain: Mountain
var _crew: CrewRules
var _gear: Upgrades
var _floor_y: float
## Returns the child index of the world where the next vehicle goes (the front lane).
var _place_at: Callable


func _init(
	world: Node2D,
	debris: Debris,
	mountain: Mountain,
	crew: CrewRules,
	gear: Upgrades,
	floor_y: float,
	place_at: Callable
) -> void:
	_world = world
	_debris = debris
	_mountain = mountain
	_crew = crew
	_gear = gear
	_floor_y = floor_y
	_place_at = place_at


## One more truck, digger or catapult (with its daredevil), at `x`.
func add(item: Upgrades.Item, x: float) -> Node2D:
	match item:
		Upgrades.Item.TRUCK:
			return _add_truck(x)
		Upgrades.Item.DIGGER:
			return _add_digger(x)
	return _add_catapult(x)


## The vehicles a level is for.
func of(level: Upgrades.Item) -> Array[Node2D]:
	var all: Array[Node2D] = []
	match level:
		Upgrades.Item.TRUCK_LEVEL:
			all.assign(trucks)
		Upgrades.Item.DIGGER_LEVEL:
			all.assign(diggers)
		Upgrades.Item.CATAPULT_LEVEL:
			all.assign(catapults)
	return all


## Where each vehicle is and what trucks and diggers carry (the ids of the things).
func to_save() -> Dictionary:
	var saved: Dictionary = {}
	for key: String in ["trucks", "diggers", "catapults"]:
		var spots: PackedFloat32Array = []
		for each: Node2D in _list(key):
			spots.append(each.position.x)
		saved[key] = spots
	for key: String in ["truck_loads", "digger_loads"]:
		var loads: Array = []
		for each: Node2D in _list(key.trim_suffix("_loads") + "s"):
			loads.append(each.call(&"load_ids"))
		saved[key] = loads
	return saved


## As many vehicles as were bought, where they were (or out of the factory door at `door`).
func load_save(saved: Dictionary, door: float) -> void:
	var kinds: Dictionary[String, Upgrades.Item] = {
		"trucks": Upgrades.Item.TRUCK,
		"diggers": Upgrades.Item.DIGGER,
		"catapults": Upgrades.Item.CATAPULT,
	}
	for key: String in kinds:
		var spots: PackedFloat32Array = saved.get(key, PackedFloat32Array())
		for i: int in _gear.level(kinds[key]):
			add(kinds[key], spots[i] if i < spots.size() else door)


## Puts back into each truck's bed and digger's bucket what was in it: `drawing_of(id)` draws a
## thing again, `track(node)` follows it if it is a find, `is_thing(id)` tells real ids.
func load_loads(
	saved: Dictionary, drawing_of: Callable, track: Callable, is_thing: Callable
) -> void:
	for key: String in ["truck_loads", "digger_loads"]:
		var loads: Array = saved.get(key, [])
		var fleet: Array = _list(key.trim_suffix("_loads") + "s")
		for i: int in mini(loads.size(), fleet.size()):
			var ids: PackedInt32Array = loads[i]
			for id: int in ids:
				if is_thing.call(id):
					var node: MeshInstance2D = drawing_of.call(id)
					fleet[i].call(&"carry_again", node)
					track.call(node)


func _list(key: String) -> Array:
	match key:
		"trucks":
			return trucks
		"diggers":
			return diggers
	return catapults


## A truck: it drives the road with the convoy and tips its loads into the press.
func _add_truck(x: float) -> Truck:
	var truck: Truck = Truck.new(_debris, _mountain, _crew, _gear)
	truck.home_x = _crew.home_x
	truck.convoy = trucks
	truck.diggers = diggers
	truck.delivered.connect(delivered.emit)
	truck.dropped_off.connect(dropped_off.emit.bind(&"truck"))
	truck.set_off.connect(set_off.emit)
	trucks.append(truck)
	_place(truck, x)
	return truck


## A digger: it scoops into the trucks at the pile, or takes its bucket to a belt or home.
func _add_digger(x: float) -> Digger:
	var digger: Digger = Digger.new(_debris, _mountain, _crew, _gear)
	digger.trucks = trucks
	digger.diggers = diggers
	digger.scooped.connect(scooped.emit)
	digger.delivered.connect(delivered.emit)
	digger.dropped_off.connect(dropped_off.emit.bind(&"digger"))
	digger.home_x = _crew.home_x
	diggers.append(digger)
	_place(digger, x)
	return digger


## A catapult, with its daredevil gremlin in the cup.
func _add_catapult(x: float) -> Catapult:
	var catapult: Catapult = Catapult.new(_mountain, _crew, _gear)
	catapult.catapults = catapults
	catapult.debris = _debris
	catapult.knocked.connect(
		func(kind: ThingKind, flyer: MeshInstance2D) -> void:
			knocked.emit(kind, flyer, catapult.pour_spot())
	)
	catapult.blasted.connect(blasted.emit)
	catapult.flung.connect(flung.emit)
	catapults.append(catapult)
	_place(catapult, x)
	var daredevil: Daredevil = Daredevil.new(_crew, _gear)
	daredevil.floor_y = _floor_y
	daredevil.position = Vector2(x, _floor_y)
	daredevil.home_x = x
	daredevil.cup = daredevil.position
	_world.add_child(daredevil)
	# In front of its catapult.
	_world.move_child(daredevil, catapult.get_index() + 1)
	daredevils.append(daredevil)
	catapult.rider = daredevil
	return catapult


## In the world, on the road, in front of the mountain: the front lane, over the crew.
func _place(vehicle: Node2D, x: float) -> void:
	vehicle.position = Vector2(x, _floor_y)
	vehicle.set(&"floor_y", _floor_y)
	_world.add_child(vehicle)
	_world.move_child(vehicle, _place_at.call())
