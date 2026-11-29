class_name TreasureBook
extends RefCounted
## The things plushies miss. Bright and unlike any junk, so a small visible corner is enough.

const GOLD: Color = Color("#ffcf3f")
const RED: Color = Color("#ef3e4a")
const INK: Color = Color("#2a2230")

const LINES: Dictionary[StringName, String] = {
	&"star": "My lucky star! You found it!",
	&"heart": "My heart pillow! I missed it so much.",
	&"duck": "Squeaky! Come here, you.",
	&"crown": "My crown! Now I'm fancy again.",
	&"glasses": "My glasses! I can see you!",
	&"moon": "My night light! No more dark.",
}


static func all() -> Array[ThingKind]:
	return [_star(), _heart(), _duck(), _crown(), _glasses(), _moon()]


static func _star() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"star", ThingKind.Stuff.WOOD, Vector2(62, 60))
	kind.part(Shapes.star(34, 16), GOLD)
	return kind.part(Shapes.circle(Vector2.ZERO, 7), Color("#fff3b0"))


static func _heart() -> ThingKind:
	var shape: PackedVector2Array = Shapes.points(
		(
			[0, 30, -24, 8, -32, -8, -28, -22, -16, -28, -5, -23, 0, -14]
			+ [5, -23, 16, -28, 28, -22, 32, -8, 24, 8]
		)
	)
	var kind: ThingKind = ThingKind.new(&"heart", ThingKind.Stuff.SOFT, Vector2(62, 58))
	kind.part(shape, RED)
	return kind.line(Shapes.points([-20, -14, -12, -20, -6, -17]), Color.WHITE)


static func _duck() -> ThingKind:
	var yellow: Color = Color("#ffe135")
	var kind: ThingKind = ThingKind.new(&"duck", ThingKind.Stuff.SOFT, Vector2(64, 56))
	kind.part(Shapes.ellipse(Vector2(-3, 10), 28, 19), yellow)
	kind.part(Shapes.circle(Vector2(10, -13), 16), yellow)
	kind.part(Shapes.points([22, -17, 38, -11, 22, -6]), Color("#ff8a1f"))
	return kind.part(Shapes.circle(Vector2(13, -17), 3), INK)


static func _crown() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"crown", ThingKind.Stuff.METAL, Vector2(66, 48))
	kind.part(Shapes.points([-32, 24, -32, -22, -16, -4, 0, -26, 16, -4, 32, -22, 32, 24]), GOLD)
	kind.part(Shapes.circle(Vector2(0, 9), 7), RED)
	kind.part(Shapes.circle(Vector2(-19, 11), 5), Color("#34c3ff"))
	return kind.part(Shapes.circle(Vector2(19, 11), 5), Color("#34c3ff"))


static func _glasses() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"glasses", ThingKind.Stuff.METAL, Vector2(76, 34))
	var glass: Color = Color("#bff1ff")
	kind.part(Shapes.circle(Vector2(-21, 0), 18), RED)
	kind.part(Shapes.circle(Vector2(21, 0), 18), RED)
	kind.part(Shapes.box(Vector2(0, -4), 12, 6), RED)
	kind.part(Shapes.circle(Vector2(-21, 0), 11), glass)
	return kind.part(Shapes.circle(Vector2(21, 0), 11), glass)


static func _moon() -> ThingKind:
	var shape: PackedVector2Array = Shapes.points(
		(
			[8, -32, -10, -28, -24, -16, -30, 0, -24, 18, -10, 29, 8, 32, 24, 24]
			+ [6, 20, -6, 10, -10, -2, -5, -18]
		)
	)
	var kind: ThingKind = ThingKind.new(&"moon", ThingKind.Stuff.WOOD, Vector2(54, 62))
	kind.part(shape, Color("#7dffd0"))
	return kind.part(Shapes.circle(Vector2(-18, -2), 3), INK)
