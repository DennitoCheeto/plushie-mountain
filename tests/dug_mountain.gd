class_name DugMountain
extends RefCounted
## For tests and the tools: a mountain dug away up to a column, as if the crew had worked for hours.


## Digs everything in front of `column` away, down to `deep` rows under the ground; from there the face
## rises as steeply as it can stand.
static func dig(grid: MountainGrid, column: int, deep: int) -> void:
	var saved: Dictionary = grid.to_save()
	var kept: PackedInt32Array = saved["kept"]
	var things: int = 0
	for each: int in grid.rules.columns:
		var up: int = maxi(0, each - column + 1) * grid.rules.max_step
		var left: int = mini(
			grid.height(each) + grid.rules.pit_rows, grid.rules.pit_rows - deep + up
		)
		kept[each + grid.rules.apron] = left
		things += left
	var tail_sizes: PackedInt32Array = []
	tail_sizes.resize(kept.size())
	saved["kept"] = kept
	saved["tail_sizes"] = tail_sizes
	saved["tails"] = PackedInt32Array()
	saved["unsettled"] = PackedInt32Array()
	saved["removed"] = grid.total - things
	grid.load_save(saved)


## The save of `main` with its mountain dug back to `column`, the whole crew at the face there, shared
## over the levels, and `diamonds` in the bank. What lay around is gone.
static func save_of(main: Main, column: int, deep: int, diamonds: int) -> Dictionary:
	DugMountain.dig(main.mountain.grid, column, deep)
	var saved: Dictionary = main.save_data()
	saved["stock"] = {"arrived": main.mountain.grid.removed_count, "diamonds": diamonds}
	saved["loose"] = {}
	var at: float = main.mountain.grid.rules.face_x + (column - 4) * main.mountain.grid.rules.cell
	for kind: String in ["smashers", "bigs", "golems"]:
		var spots: PackedVector2Array = saved[kind]
		for i: int in spots.size():
			spots[i].x = at
		saved[kind] = spots
	var haulers: PackedFloat32Array = saved["haulers"]
	haulers.fill(at)
	saved["haulers"] = haulers
	# Shared evenly over the levels, each where it is going.
	for kind: String in ["smasher_levels", "hauler_levels", "big_levels", "golem_levels"]:
		var levels: PackedInt32Array = saved[kind]
		for i: int in levels.size():
			levels[i] = floori(i / 2.0) % main.pit.levels()
		saved[kind] = levels
	return saved


## `save_of` a game near its end: every node and machine level bought, carts, and a crew of `crew`.
static func late_game(main: Main, column: int, crew: int) -> Dictionary:
	var tree: SkillTree = main.upgrades.tree
	var levels: Dictionary = {}
	for id: StringName in tree.ids():
		levels[String(id)] = tree.node(id).levels()
	tree.load_save(levels)
	main.stock.diamonds = 1_000_000_000
	for id: StringName in main.upgrades.machines.ids():
		while main.upgrades.machines.level_up(id, main.stock):
			main.upgrades.machines.tick(1000.0)
	while main.buy(Upgrades.Item.CART):
		pass
	for i: int in crew - main.upgrades.gremlins():
		# Refilled every time: the last groups cost more than a billion each.
		main.stock.diamonds = 1_000_000_000_000
		main.buy(Upgrades.Item.SMASHER if i % 4 == 0 else Upgrades.Item.HAULER)
	var deep: int = -main.pit.shaft_bottom()
	var saved: Dictionary = save_of(main, column, deep, 0)
	lay_belts(main, 24.0)
	saved["belts"] = main.belts.to_save(func(id: int) -> int: return id)
	return saved


## Lays a belt along every level of `main` up to its face, with a thing every `apart` pixels on every
## lane (0: none). The things are only ids: for a save.
static func lay_belts(main: Main, apart: float) -> void:
	var belts: Belts = main.belts
	belts.all.clear()
	for level: int in main.pit.levels():
		var belt: Belt = Belt.new()
		belt.level = level
		belt.left = belts.level_left(level)
		belt.right = belt.left + belts.wanted(level)
		belt.build = Pit.Build.UP
		for i: int in floori(belt.length() / apart) if apart > 0.0 else 0:
			for lane: int in belts.lanes():
				belt.put(level * 4000 + i * 2 + lane, i * apart, lane)
		belts.all.append(belt)
