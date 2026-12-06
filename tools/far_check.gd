extends SceneTree
## Checks that `far.gdshader` colours the far mountain exactly like `ThingLook.far_colour`, on the
## real graphics card (the tests run headless, without one). Run it with a window after changing
## the shader, the far colours or `MountainGrid.noise_of`:
##
##   Godot_v4.7.2-stable_win64_console.exe --path . -s tools/far_check.gd
##
## It draws the whole mountain and pit at one screen pixel per cell, where the shader shows flat
## colour (a lump's light at its middle: `LIT`), and compares random cells.

const SAMPLES: int = 40000
## At one pixel per cell the shader draws a cell's middle this bright.
const LIT: float = 0.93
## Allowed difference per channel (the picture has 8 bits per channel).
const CLOSE: float = 2.5 / 255.0


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var rules: MountainRules = load("res://data/mountain_rules.tres") as MountainRules
	var grid: MountainGrid = MountainGrid.new(rules)
	# Some digging, a pit hole and a find, so that changed columns and flags are checked too.
	for i: int in 300:
		grid.remove(Vector2i(grid.face(0), 0))
		grid.settle_step()
	while grid.height(0) > -40:
		grid.remove(Vector2i(0, grid.height(0) - 1), true)
	grid.finds[grid.id_at(Vector2i(20, grid.height(20) - 1))] = FindBook.all()[0].id
	var far: FarMountain = FarMountain.new(grid)
	var size: Vector2i = Vector2i(rules.apron + rules.columns, rules.rows + rules.pit_rows)
	var port: SubViewport = SubViewport.new()
	port.size = size
	port.transparent_bg = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	far.scale = Vector2.ONE / rules.cell
	far.position = -far.area().position / rules.cell
	port.add_child(far)
	for frame: int in 4:
		await process_frame
	var shot: Image = port.get_texture().get_image()
	var wrong: int = 0
	var things: int = 0
	for i: int in SAMPLES:
		var pixel: Vector2i = Vector2i(randi_range(0, size.x - 1), randi_range(0, size.y - 1))
		var at: Vector2i = Vector2i(pixel.x - rules.apron, rules.rows - 1 - pixel.y)
		var seen: Color = shot.get_pixelv(pixel)
		if not grid.is_solid(at):
			if seen.a > 0.01:
				wrong += 1
				if wrong < 10:
					print("air drawn at ", at, ": ", seen)
			continue
		things += 1
		var id: int = grid.id_at(at)
		var expected: Color = ThingLook.far_colour(grid, id, at.y) * LIT
		var off: float = maxf(
			absf(seen.r - expected.r), maxf(absf(seen.g - expected.g), absf(seen.b - expected.b))
		)
		if off > CLOSE:
			wrong += 1
			if wrong < 10:
				print("cell ", at, " shows ", seen, ", expected ", expected)
	print("FAR CHECK: %d samples, %d things, %d wrong" % [SAMPLES, things, wrong])
	quit(1 if wrong > 0 else 0)
