extends GutTest
## Spec 05 §10, §12 (#77): the old shape drawing is gone. With every kind of worker and vehicle at
## work, nothing in the game glows: no additive light, no soft gradient, no blob or felt shader.
## Hit sparks, dust rings, confetti, the fist's ring, a held thing and a find flying home are all
## square art pixels in palette colours, never turned or stretched off the pixel grid.

## The only shaders left: the mountain's darker-deeper shading, its far picture, and the dark
## silhouette of a locked card (all of them keep palette colours or one flat colour).
const SHADERS: Array[String] = [
	"res://src/mountain/shade.gdshader", "res://src/mountain/far.gdshader"
]
const GONE: Array[String] = [
	"res://src/crew/blob.gdshader",
	"res://src/things/felt.gdshader",
	"res://src/look/glow.gd",
	"res://src/look/pen.gd",
]
const RICH: int = 10_000_000  # Vehicles cost more since #184.

var _main: Main


func before_each() -> void:
	seed(77)
	var scene: PackedScene = load("res://src/main/main.tscn")
	_main = scene.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_with_everyone_at_work_nothing_in_the_game_glows() -> void:
	_main.upgrades.tree.load_save({"workshop": 1, "factory": 1})
	_main._show_base()
	_main.stock.diamonds = RICH
	for item: Upgrades.Item in [
		Upgrades.Item.BIG,
		Upgrades.Item.GOLEM,
		Upgrades.Item.TRUCK,
		Upgrades.Item.DIGGER,
		Upgrades.Item.CATAPULT,
	]:
		assert_true(_main.buy(item), "bought %d" % item)
	assert_true(_main.finds.turn_up(), "a find sparkles")
	Engine.time_scale = 4.0
	var hit: Callable = func() -> bool: return not _main.effects.rings.is_empty()
	assert_true(await wait_until(hit, 5.0), "nobody hit anything")
	var checked: int = 0
	for node: Node in _main.find_children("*", "CanvasItem", true, false):
		var item: CanvasItem = node as CanvasItem
		_assert_no_glow(item)
		checked += 1
	assert_gt(checked, 100)
	for path: String in GONE:
		assert_false(ResourceLoader.exists(path), "%s is gone" % path)


func test_hit_sparks_and_dust_rings_are_palette_pixels() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector2 = Vector2(1000, 500)
	for colour: Color in [Smasher.TEAL, Builder.PINK, Golem.GREEN, Main.HEAVY_FLASH]:
		_main.effects.impact(at, colour, 70.0)
	assert_gt(_main.effects.sparks.size(), 0)
	for spark: Effects.Spark in _main.effects.sparks:
		assert_true(_in_palette(spark.color), "spark %s" % spark.color.to_html(false))
		assert_has([1, 2], spark.pixels)
	assert_eq(_main.effects.rings.size(), 4)
	for ring: Effects.Ring in _main.effects.rings:
		assert_true(_in_palette(ring.color), "ring %s" % ring.color.to_html(false))
	assert_eq(_main.effects.material, null, "drawn plainly, not added up into light")
	for colour: Color in Sparkle.COLORS:
		assert_true(_in_palette(colour), "confetti %s" % colour.to_html(false))
	assert_true(_in_palette(Hands.RING), "the fist's ring")
	assert_true(_in_palette(Finds.GOLD), "a find's burst")


func test_a_held_thing_shakes_by_whole_pixels_and_is_never_turned() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	var grid: MountainGrid = _main.mountain.grid
	# A slow pull, so that there is time to shake (a copy: the game's numbers stay).
	grid.rules = grid.rules.duplicate()
	grid.rules.pull_seconds = 2.0
	var cell: Vector2i = Vector2i(grid.face(3), 3)
	_main.hands.press(grid.centre(cell))
	var held: MeshInstance2D = _main.hands._held
	assert_not_null(held, "it grabbed the thing")
	var rotation: float = held.rotation
	var scale: Vector2 = held.scale
	var sides: Dictionary[float, bool] = {}
	for i: int in 20:
		await wait_process_frames(1)
		if _main.hands._held != held:
			break
		assert_eq(held.rotation, rotation, "never turned")
		assert_eq(held.scale, scale, "never stretched")
		var moved: Vector2 = (held.position - _main.hands._rest) / PixelArt.ART
		assert_eq(moved, moved.round(), "on whole art pixels")
		sides[moved.x] = true
	assert_gt(sides.size(), 1, "it shakes")


func test_a_find_flies_home_in_quarter_turns_at_whole_sizes() -> void:
	_main.smasher.process_mode = Node.PROCESS_MODE_DISABLED
	assert_true(_main.finds.turn_up())
	assert_true(_main.finds.send_home(_main.finds.waiting()))
	var turns: Dictionary[int, bool] = {}
	while _main.finds.flights() > 0:
		var node: MeshInstance2D = _main.finds._flights[0].node
		var quarters: float = node.rotation / (PI / 2.0)
		assert_almost_eq(quarters, roundf(quarters), 0.0001, "a quarter turn")
		turns[posmod(roundi(quarters), 4)] = true
		assert_has([1.0, 2.0], node.scale.x, "a whole size")
		await wait_process_frames(1)
	assert_eq(turns.size(), 4, "it tumbles all the way round")


func _assert_no_glow(item: CanvasItem) -> void:
	var where: String = str(item.get_path())
	var material: Material = item.material
	if material is CanvasItemMaterial:
		var blend: CanvasItemMaterial.BlendMode = (material as CanvasItemMaterial).blend_mode
		assert_ne(blend, CanvasItemMaterial.BLEND_MODE_ADD, "%s adds light" % where)
	elif material is ShaderMaterial:
		var shader: Shader = (material as ShaderMaterial).shader
		var known: bool = SHADERS.has(shader.resource_path) or shader == Picture._silhouette
		assert_true(known, "%s has the shader %s" % [where, shader.resource_path])
	if item is Sprite2D:
		var texture: Texture2D = (item as Sprite2D).texture
		assert_false(texture is GradientTexture2D, "%s is a soft light" % where)


func _in_palette(colour: Color) -> bool:
	return PixelArt.PALETTE.has(colour.to_html(false)) and colour.a == 1.0
