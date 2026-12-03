class_name FindBook
extends RefCounted
## What every find looks like: ordinary lost things, but in bright colours, unlike the muted junk.
## Drawn around their middle, about 60 to 80 pixels across, like the junk in `ThingBook`.

const INK: Color = Color("#2a2230")
const WHITE: Color = Color("#fbf6ee")
const GOLD: Color = Color("#ffcf3f")
const GOLD_DARK: Color = Color("#c98a12")

static var _all: Array[ThingKind] = []


## Every find, one per kind.
static func all() -> Array[ThingKind]:
	if _all.is_empty():
		_all = [
			_shoe(),
			_odd_sock(),
			_duck(),
			_remote(),
			_gnome(),
			_umbrella(),
			_glove(),
			_earring(),
			_toothbrush(),
			_trophy(),
			_glasses(),
			_mug(),
			_skate(),
			_die(),
		]
	return _all


## The find with this id, or null.
static func kind(id: StringName) -> ThingKind:
	for each: ThingKind in all():
		if each.id == id:
			return each
	return null


static func _shoe() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"shoe", ThingKind.Stuff.SOFT, Vector2(78, 42))
	var body: PackedVector2Array = Shapes.points(
		[-38, 12, -36, -8, -22, -12, -10, -21, 6, -21, 12, -9, 30, -3, 39, 6, 39, 12]
	)
	kind.part(body, Color("#ff4f5e"))
	kind.part(Shapes.box(Vector2(0, 16), 80, 9), WHITE)
	kind.part(Shapes.circle(Vector2(-30, -2), 5), WHITE)
	kind.line(Shapes.points([-6, -15, 6, -11]), WHITE)
	return kind.line(Shapes.points([-9, -8, 4, -4]), WHITE)


static func _odd_sock() -> ThingKind:
	var shape: PackedVector2Array = Shapes.points(
		[-16, -32, 10, -32, 10, 4, 28, 14, 30, 26, 20, 32, 0, 30, -16, 14]
	)
	var kind: ThingKind = ThingKind.new(&"odd_sock", ThingKind.Stuff.SOFT, Vector2(46, 64))
	kind.part(shape, Color("#ff9f1c"))
	for y: float in [-22.0, -8.0]:
		kind.part(Shapes.box(Vector2(-3, y), 26, 7), Color("#2ec4b6"))
	kind.part(Shapes.box(Vector2(-3, -30), 26, 6), WHITE)
	return kind.part(Shapes.circle(Vector2(21, 24), 7), Color("#2ec4b6"))


static func _duck() -> ThingKind:
	var yellow: Color = Color("#ffe135")
	var kind: ThingKind = ThingKind.new(&"duck", ThingKind.Stuff.SOFT, Vector2(64, 56))
	kind.part(Shapes.ellipse(Vector2(-3, 10), 28, 19), yellow)
	kind.part(Shapes.circle(Vector2(10, -13), 16), yellow)
	kind.part(Shapes.points([22, -17, 38, -11, 22, -6]), Color("#ff8a1f"))
	return kind.part(Shapes.circle(Vector2(13, -17), 3), INK)


static func _remote() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"remote", ThingKind.Stuff.METAL, Vector2(28, 74))
	kind.part(Shapes.box(Vector2.ZERO, 28, 74), Color("#3d3a5c"))
	kind.part(Shapes.circle(Vector2(0, -26), 6), Color("#ff3b4f"))
	for row: int in 3:
		for column: int in 2:
			var at: Vector2 = Vector2(-6 + column * 12, -8 + row * 12)
			kind.part(Shapes.box(at, 8, 7), Color("#9ad8ff"))
	return kind.part(Shapes.box(Vector2(0, 30), 16, 5), Color("#7dffb0"))


static func _gnome() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"gnome", ThingKind.Stuff.WOOD, Vector2(48, 76))
	kind.part(Shapes.box(Vector2(0, 26), 36, 24), Color("#3f7dff"))
	kind.part(Shapes.points([-18, 18, 0, 40, 18, 18, 10, 4, -10, 4]), WHITE)
	kind.part(Shapes.circle(Vector2(0, -2), 11), Color("#ffc9a8"))
	kind.part(Shapes.points([-20, -8, 0, -38, 20, -8]), Color("#ff3b3b"))
	return kind.part(Shapes.circle(Vector2(0, 2), 4), Color("#ff8f8f"))


static func _umbrella() -> ThingKind:
	var canopy: PackedVector2Array = Shapes.points(
		(
			[-38, 0, -34, -16, -22, -28, 0, -34, 22, -28, 34, -16, 38, 0, 25, -5, 13, 0, 0, -5]
			+ [-13, 0, -25, -5]
		)
	)
	var kind: ThingKind = ThingKind.new(&"umbrella", ThingKind.Stuff.SOFT, Vector2(76, 70))
	kind.part(canopy, Color("#b45cff"))
	kind.part(Shapes.box(Vector2(0, 14), 5, 30), Color("#d9c7a3"))
	kind.part(Shapes.points([2, 26, 2, 34, -8, 36, -12, 30, -8, 30, -6, 32, -2, 30, -2, 26]), INK)
	return kind.line(Shapes.points([0, -33, 0, -3]), Color("#e3c4ff"))


static func _glove() -> ThingKind:
	var yellow: Color = Color("#ffd23f")
	var kind: ThingKind = ThingKind.new(&"glove", ThingKind.Stuff.SOFT, Vector2(54, 70))
	kind.part(Shapes.box(Vector2(0, 8), 34, 36), yellow)
	for i: int in 4:
		kind.part(Shapes.box(Vector2(-12 + i * 8, -16), 7, 24 - absf(i - 1.5) * 4.0), yellow)
	kind.part(Shapes.ellipse(Vector2(21, 6), 7, 13), yellow)
	return kind.part(Shapes.box(Vector2(0, 30), 38, 10), Color("#ff7a59"))


static func _earring() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"earring", ThingKind.Stuff.METAL, Vector2(40, 66))
	kind.part(Shapes.points([-4, -32, 4, -32, 4, -8, -4, -8]), GOLD)
	kind.part(Shapes.circle(Vector2(0, -30), 6), GOLD)
	kind.part(Shapes.points([0, -10, 18, 10, 0, 34, -18, 10]), Color("#ff4fa3"))
	return kind.part(Shapes.points([0, -2, 8, 10, 0, 20, -8, 10]), Color("#ffc2e2"))


static func _toothbrush() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"toothbrush", ThingKind.Stuff.WOOD, Vector2(88, 24))
	kind.part(Shapes.box(Vector2(8, 4), 72, 10), Color("#29d3c2"))
	kind.part(Shapes.box(Vector2(-34, 2), 16, 12), Color("#29d3c2"))
	kind.part(Shapes.box(Vector2(-34, -7), 18, 10), WHITE)
	return kind.part(Shapes.box(Vector2(-34, -10), 18, 4), Color("#8fe8ff"))


static func _trophy() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"trophy", ThingKind.Stuff.METAL, Vector2(62, 70))
	kind.part(Shapes.circle(Vector2(-20, -16), 11), GOLD_DARK)
	kind.part(Shapes.circle(Vector2(20, -16), 11), GOLD_DARK)
	kind.part(Shapes.points([-20, -32, 20, -32, 14, -4, 4, 6, -4, 6, -14, -4]), GOLD)
	kind.part(Shapes.box(Vector2(0, 14), 8, 18), GOLD)
	kind.part(Shapes.box(Vector2(0, 28), 34, 12), GOLD_DARK)
	return kind.part(Shapes.star(9, 4), Color("#fff3b0"))


static func _glasses() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"glasses", ThingKind.Stuff.METAL, Vector2(76, 34))
	var glass: Color = Color("#bff1ff")
	var frame: Color = Color("#ff3e6c")
	kind.part(Shapes.circle(Vector2(-21, 0), 18), frame)
	kind.part(Shapes.circle(Vector2(21, 0), 18), frame)
	kind.part(Shapes.box(Vector2(0, -4), 12, 6), frame)
	kind.part(Shapes.circle(Vector2(-21, 0), 11), glass)
	return kind.part(Shapes.circle(Vector2(21, 0), 11), glass)


static func _mug() -> ThingKind:
	var blue: Color = Color("#4fa8ff")
	var kind: ThingKind = ThingKind.new(&"mug", ThingKind.Stuff.METAL, Vector2(60, 56))
	kind.part(Shapes.circle(Vector2(22, 0), 15), blue)
	kind.part(Shapes.circle(Vector2(22, 0), 7), INK)
	kind.part(Shapes.box(Vector2(-4, 0), 46, 54), blue)
	kind.part(Shapes.box(Vector2(-4, -24), 46, 6), WHITE)
	var heart: PackedVector2Array = Shapes.points(
		[-4, 14, -14, 4, -14, -4, -9, -8, -4, -4, 1, -8, 6, -4, 6, 4]
	)
	return kind.part(heart, Color("#ff4f7a"))


static func _skate() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"skate", ThingKind.Stuff.METAL, Vector2(70, 66))
	kind.part(Shapes.points([-26, -32, 4, -32, 6, -2, 32, 6, 34, 18, -26, 18]), Color("#ff6bd6"))
	kind.part(Shapes.box(Vector2(4, 22), 64, 6), Color("#c9c3e8"))
	for x: float in [-18.0, 2.0, 22.0]:
		kind.part(Shapes.circle(Vector2(x, 29), 7), Color("#7dffd0"))
	kind.line(Shapes.points([-10, -24, 0, -20]), WHITE)
	return kind.line(Shapes.points([-10, -14, 0, -10]), WHITE)


static func _die() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"die", ThingKind.Stuff.WOOD, Vector2(50, 50))
	kind.part(Shapes.box(Vector2.ZERO, 50, 50), WHITE)
	for dot: Vector2 in [Vector2(-13, -13), Vector2(13, -13), Vector2(0, 0)]:
		kind.part(Shapes.circle(dot, 5), Color("#e0303f"))
	for dot: Vector2 in [Vector2(-13, 13), Vector2(13, 13)]:
		kind.part(Shapes.circle(dot, 5), Color("#e0303f"))
	return kind
