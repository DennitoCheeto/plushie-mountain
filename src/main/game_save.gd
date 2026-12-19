class_name GameSave
extends RefCounted
## What `Main` writes into a save and what it lays down again from one: the mountain, what lies
## around and what is carried, the diamonds, what was bought, where each gremlin is, the view.
## See docs/notes/saving.md.


## Everything that a fresh start would not bring back: the mountain, what lies around, the
## diamonds and the percentage, what was bought, where each gremlin is and what it carries, and
## the view.
static func data_of(main: Main) -> Dictionary:
	var smasher_spots: PackedVector2Array = []
	for each: Smasher in main.smashers:
		smasher_spots.append(Vector2(each.position.x, each.spread))
	var big_spots: PackedVector2Array = []
	for each: BigGremlin in main.bigs:
		big_spots.append(Vector2(each.position.x, each.spread))
	var golem_spots: PackedVector2Array = []
	for each: Golem in main.golems:
		golem_spots.append(Vector2(each.position.x, each.spread))
	var hauler_spots: PackedFloat32Array = []
	for each: Hauler in main.haulers:
		hauler_spots.append(each.position.x)
	var saved: Dictionary = {
		"mountain": main.mountain.grid.to_save(),
		"loose": main.debris.to_save(),
		"stock": main.stock.to_save(),
		"upgrades": main.upgrades.to_save(),
		"smashers": smasher_spots,
		"bigs": big_spots,
		"golems": golem_spots,
		"haulers": hauler_spots,
		"loads": loads_of(main.haulers),
		"smasher_loads": loads_of(main.smashers),
		"big_loads": loads_of(main.bigs),
		"golem_loads": loads_of(main.golems),
		"smasher_levels": Foreman.levels_of(main.smashers),
		"hauler_levels": Foreman.levels_of(main.haulers),
		"big_levels": Foreman.levels_of(main.bigs),
		"golem_levels": Foreman.levels_of(main.golems),
		"ladders": main.pit.to_save(),
		"lifts": main.lifts.to_save(id_of),
		"belts": main.belts.to_save(id_of),
		"growth": main.pit.growth.to_save(),
		"view": {"centre": main.camera.position, "zoom": main.camera.zoom.x},
		"finds": main.finds.to_save(),
		"stamina": main.hands.stamina.to_save(),
		"settings": main.shake.to_save(),
		"foreman": main.mascot.talk.to_save(),
		"work": main.work.to_save(),
	}
	# The vehicles: "trucks", "truck_loads", "diggers", "digger_loads", "catapults".
	saved.merge(main.fleet.to_save())
	return saved


## Lays down again what lay around and puts back on the haulers, vehicles, lifts and belts what
## they carried.
static func load_loose(main: Main, saved: Dictionary) -> void:
	main.hands.stamina.load_save(saved.get("stamina", {}))
	var thing_of: Callable = GameSave.loose_thing.bind(main)
	var loose: Dictionary = saved.get("loose", {})
	var ids: PackedInt32Array = loose.get("ids", PackedInt32Array())
	var spots: PackedVector2Array = loose.get("spots", PackedVector2Array())
	var turns: PackedFloat32Array = loose.get("turns", PackedFloat32Array())
	var count: int = mini(ids.size(), mini(spots.size(), turns.size()))
	# More than the game keeps loose (a save from before spec 07 had 115,000): the ones lying
	# longest go to the press right away, as `Main.press_overflow` does, without making drawings.
	var most: int = main.mountain.grid.rules.most_loose
	var pressed: int = 0 if most <= 0 else maxi(0, count - Debris.press_goal(most))
	var kinds: Array[StringName] = []
	var packs: PackedInt32Array = loose.get("packs", PackedInt32Array())
	var bundles: Dictionary[int, Array] = {}
	var grid: MountainGrid = main.mountain.grid
	for i: int in count:
		if i < pressed and is_thing(ids[i], main) and not grid.finds.has(ids[i]):
			kinds.append(ThingLook.kind_of(grid, ids[i]).id)
			continue
		var node: Variant = loose_thing(ids[i], main)
		if node != null:
			(node as Node2D).position = spots[i]
			(node as Node2D).rotation = turns[i]
			main.debris.lay(node)
			if i < packs.size() and packs[i] >= 0:
				(bundles.get_or_add(packs[i], []) as Array).append(node)
	# What golems had packed is in its bundles again (#147); older saves have none.
	for things: Array in bundles.values():
		var bundle: Array[MeshInstance2D] = []
		bundle.assign(things)
		main.debris.bundle_up(bundle, Debris.level_of(bundle[0]), bundle[0].position.x)
	if not kinds.is_empty():
		main._on_delivered(kinds)
	load_loads(main, saved.get("loads", []), main.haulers)
	# Smashers and bears carry at a full face (spec 07 §5); saves before that have none.
	load_loads(main, saved.get("smasher_loads", []), main.smashers)
	load_loads(main, saved.get("big_loads", []), main.bigs)
	load_loads(main, saved.get("golem_loads", []), main.golems)
	var is_one: Callable = GameSave.is_thing.bind(main)
	main.fleet.load_loads(saved, main.mountain.drawing_of, main.finds.track, is_one)
	main.lifts.load_save(saved.get("lifts", {}), thing_of)
	main.belts.load_save(saved.get("belts", {}), thing_of)
	# What the machines grew by themselves (spec 08b §4); older saves have nothing grown.
	main.pit.growth.load_save(saved.get("growth"))
	main.finds.forget_lost()


## The drawing of a saved loose thing, known to the finds; null when the id is no thing.
static func loose_thing(id: int, main: Main) -> Variant:
	if not is_thing(id, main):
		return null
	var node: MeshInstance2D = main.mountain.drawing_of(id)
	main.finds.track(node)
	return node


## The id of a thing's drawing (`Mountain.THING`), for saving it.
static func id_of(node: Node) -> int:
	return node.get_meta(Mountain.THING, -1)


static func is_thing(id: int, main: Main) -> bool:
	return id >= 0 and id < main.mountain.grid.cells()


## What each of these carriers carries, as thing ids (one list each, in order).
static func loads_of(carriers: Array) -> Array:
	var loads: Array = []
	for each: Carrier in carriers:
		loads.append(each.load_ids())
	return loads


## Puts the saved loads (`loads_of`) back on the carriers, in order.
static func load_loads(main: Main, loads: Array, carriers: Array) -> void:
	for i: int in mini(loads.size(), carriers.size()):
		var load_ids: PackedInt32Array = loads[i]
		for id: int in load_ids:
			var node: Variant = loose_thing(id, main)
			if node != null:
				(carriers[i] as Carrier).carry_again(node)
