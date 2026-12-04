class_name ThingBook
extends RefCounted
## Every sort of thing in the mountain. Junk is muted so that wanted things (bright) stand out.

const DARK: Color = Color("#4a3f4e")
const CREAM: Color = Color("#e9dfc9")


static func junk() -> Array[ThingKind]:
	return [
		_sock(),
		_mitten(),
		_yarn(),
		_cushion(),
		_ball(),
		_block(),
		_book(),
		_pencil(),
		_button(),
		_comb(),
		_key(),
		_spoon(),
		_bell(),
		_cup(),
		_car(),
	]


## Big things that are too heavy for hands and small tools (`ThingKind.heavy`). They are drawn
## bigger than junk (`MountainRules.heavy_growth`).
static func heavy() -> Array[ThingKind]:
	return [_suitcase(), _armchair()]


## The grandfather clock: tall, dark wood, a big round face and a brass pendulum. Heavy; drawn
## `MountainRules.clock_growth` bigger than junk.
static func grandfather_clock() -> ThingKind:
	var wood: Color = Color("#7a4a35")
	var light_wood: Color = Color("#9a6446")
	var brass: Color = Color("#e3c26a")
	var kind: ThingKind = ThingKind.new(&"clock", ThingKind.Stuff.WOOD, Vector2(56, 136))
	kind.heavy = true
	# The hood with its round top, the long case and the wide foot.
	kind.part(Shapes.ellipse(Vector2(0, -50), 28, 18), wood)
	kind.part(Shapes.box(Vector2(0, -36), 56, 34), wood)
	kind.part(Shapes.box(Vector2(0, 14), 42, 70), wood)
	kind.part(Shapes.box(Vector2(0, 59), 56, 18), wood)
	# The face: cream with dark hands at ten to two.
	kind.part(Shapes.circle(Vector2(0, -38), 19), brass)
	kind.part(Shapes.circle(Vector2(0, -38), 15), CREAM)
	# The pendulum behind its little window.
	kind.part(Shapes.box(Vector2(0, 14), 26, 54), light_wood)
	kind.part(Shapes.box(Vector2(0, 6), 3, 34), brass)
	kind.part(Shapes.circle(Vector2(0, 26), 8), brass)
	kind.line(Shapes.points([0, -38, -9, -44]), DARK)
	kind.line(Shapes.points([0, -38, 8, -45]), DARK)
	return kind.line(Shapes.points([-28, 50, 28, 50]), light_wood)


static func _suitcase() -> ThingKind:
	var leather: Color = Color("#8a5a44")
	var kind: ThingKind = ThingKind.new(&"suitcase", ThingKind.Stuff.WOOD, Vector2(80, 60))
	kind.heavy = true
	# The handle on top, then the case with its straps and brass locks.
	kind.part(Shapes.box(Vector2(0, -32), 30, 10), DARK)
	kind.part(Shapes.box(Vector2(0, -31), 20, 4), leather)
	kind.part(Shapes.box(Vector2(0, 4), 80, 54), leather)
	kind.part(Shapes.box(Vector2(0, 4), 72, 46), Color("#a06a4f"))
	for x: float in [-22.0, 22.0]:
		kind.part(Shapes.box(Vector2(x, 4), 9, 54), Color("#5e3d30"))
		kind.part(Shapes.box(Vector2(x, -18), 11, 7), Color("#d8b866"))
	return kind.line(Shapes.points([-40, -6, 40, -6]), Color("#5e3d30"))


static func _armchair() -> ThingKind:
	var cloth: Color = Color("#7c8f5e")
	var kind: ThingKind = ThingKind.new(&"armchair", ThingKind.Stuff.SOFT, Vector2(84, 70))
	kind.heavy = true
	# The back, the two arms, the seat cushion and short wooden legs.
	kind.part(Shapes.box(Vector2(0, -14), 60, 46), cloth)
	kind.part(Shapes.box(Vector2(-35, 8), 16, 38), Color("#6a7c4f"))
	kind.part(Shapes.box(Vector2(35, 8), 16, 38), Color("#6a7c4f"))
	kind.part(Shapes.box(Vector2(0, 14), 56, 18), Color("#93a671"))
	for x: float in [-34.0, 34.0]:
		kind.part(Shapes.box(Vector2(x, 31), 8, 9), Color("#5e3d30"))
	for x: float in [-14.0, 14.0]:
		kind.line(Shapes.points([x, -34, x, 4]), Color("#93a671"))
	return kind


static func _sock() -> ThingKind:
	var shape: PackedVector2Array = Shapes.points(
		[-16, -32, 10, -32, 10, 4, 28, 14, 30, 26, 20, 32, 0, 30, -16, 14]
	)
	var kind: ThingKind = ThingKind.new(&"sock", ThingKind.Stuff.SOFT, Vector2(44, 62))
	kind.part(shape, Color("#8fa9bd"))
	kind.part(Shapes.box(Vector2(-3, -28), 26, 9), CREAM)
	return kind.line(Shapes.points([-16, -12, 10, -12]), CREAM)


static func _mitten() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"mitten", ThingKind.Stuff.SOFT, Vector2(52, 58))
	kind.part(Shapes.ellipse(Vector2(-3, -5), 21, 26), Color("#a9c29a"))
	kind.part(Shapes.ellipse(Vector2(20, 3), 9, 14), Color("#a9c29a"))
	return kind.part(Shapes.box(Vector2(-3, 23), 36, 13), CREAM)


static func _yarn() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"yarn", ThingKind.Stuff.SOFT, Vector2(56, 56))
	kind.is_round = true
	kind.part(Shapes.circle(Vector2.ZERO, 28), Color("#b79bc0"))
	for offset: float in [-12.0, 0.0, 12.0]:
		kind.line(Shapes.points([-23, offset, 0, offset - 9, 23, offset]), Color("#8d729a"))
	return kind


static func _cushion() -> ThingKind:
	var shape: PackedVector2Array = Shapes.points(
		[-34, -22, 0, -17, 34, -22, 29, 0, 34, 22, 0, 17, -34, 22, -29, 0]
	)
	var kind: ThingKind = ThingKind.new(&"cushion", ThingKind.Stuff.SOFT, Vector2(64, 40))
	kind.part(shape, Color("#c9a3a0"))
	return kind.line(Shapes.points([-20, 0, 20, 0]), CREAM)


static func _ball() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"ball", ThingKind.Stuff.SOFT, Vector2(58, 58))
	kind.is_round = true
	kind.part(Shapes.circle(Vector2.ZERO, 29), Color("#7fb0ae"))
	return kind.part(Shapes.ellipse(Vector2.ZERO, 29, 8), CREAM)


static func _block() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"block", ThingKind.Stuff.WOOD, Vector2(52, 52))
	kind.part(Shapes.box(Vector2.ZERO, 52, 52), Color("#c79a68"))
	return kind.part(Shapes.box(Vector2.ZERO, 30, 30), Color("#e0bd8c"))


static func _book() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"book", ThingKind.Stuff.WOOD, Vector2(74, 40))
	kind.part(Shapes.box(Vector2.ZERO, 74, 40), Color("#7d6a8c"))
	kind.part(Shapes.box(Vector2(4, 10), 66, 12), CREAM)
	return kind.line(Shapes.points([-26, -18, -26, 2]), CREAM)


static func _pencil() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"pencil", ThingKind.Stuff.WOOD, Vector2(86, 18))
	kind.part(Shapes.box(Vector2(-6, 0), 68, 18), Color("#c9b06a"))
	kind.part(Shapes.points([28, -9, 46, 0, 28, 9]), Color("#e0bd8c"))
	return kind.part(Shapes.box(Vector2(-42, 0), 10, 18), Color("#c78f8f"))


static func _button() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"button", ThingKind.Stuff.WOOD, Vector2(48, 48))
	kind.is_round = true
	kind.part(Shapes.circle(Vector2.ZERO, 24), Color("#a8805c"))
	kind.part(Shapes.circle(Vector2.ZERO, 16), Color("#bd946d"))
	for x: float in [-6.0, 6.0]:
		for y: float in [-6.0, 6.0]:
			kind.part(Shapes.circle(Vector2(x, y), 3), DARK)
	return kind


static func _comb() -> ThingKind:
	var kind: ThingKind = ThingKind.new(&"comb", ThingKind.Stuff.WOOD, Vector2(66, 34))
	kind.part(Shapes.box(Vector2(0, -9), 66, 14), Color("#b5835a"))
	for i: int in 7:
		kind.part(Shapes.box(Vector2(-27 + i * 9, 8), 5, 20), Color("#b5835a"))
	return kind


static func _key() -> ThingKind:
	var steel: Color = Color("#9aa3ad")
	var kind: ThingKind = ThingKind.new(&"key", ThingKind.Stuff.METAL, Vector2(74, 30))
	kind.part(Shapes.circle(Vector2(-22, 0), 16), steel)
	kind.part(Shapes.box(Vector2(12, 0), 50, 10), steel)
	kind.part(Shapes.box(Vector2(30, 10), 8, 12), steel)
	return kind.part(Shapes.circle(Vector2(-22, 0), 6), DARK)


static func _spoon() -> ThingKind:
	var steel: Color = Color("#b4bcc4")
	var kind: ThingKind = ThingKind.new(&"spoon", ThingKind.Stuff.METAL, Vector2(84, 26))
	kind.part(Shapes.ellipse(Vector2(-26, 0), 18, 14), steel)
	kind.part(Shapes.box(Vector2(14, 0), 62, 9), steel)
	return kind.part(Shapes.ellipse(Vector2(-28, -2), 9, 6), Color("#d5dbe0"))


static func _bell() -> ThingKind:
	var brass: Color = Color("#b6a072")
	var kind: ThingKind = ThingKind.new(&"bell", ThingKind.Stuff.METAL, Vector2(52, 54))
	kind.part(Shapes.points([-26, 18, -18, 8, -15, -16, 0, -26, 15, -16, 18, 8, 26, 18]), brass)
	return kind.part(Shapes.circle(Vector2(0, 22), 7), DARK)


static func _cup() -> ThingKind:
	var tin: Color = Color("#8e9db8")
	var kind: ThingKind = ThingKind.new(&"cup", ThingKind.Stuff.METAL, Vector2(58, 50))
	kind.part(Shapes.circle(Vector2(20, 0), 15), tin)
	kind.part(Shapes.points([-26, -24, 18, -24, 12, 24, -20, 24]), tin)
	return kind.part(Shapes.box(Vector2(-4, -12), 40, 7), CREAM)


static func _car() -> ThingKind:
	var paint: Color = Color("#a56f6a")
	var kind: ThingKind = ThingKind.new(&"car", ThingKind.Stuff.METAL, Vector2(72, 42))
	kind.part(Shapes.box(Vector2(0, 4), 72, 20), paint)
	kind.part(Shapes.points([-18, -6, -10, -21, 16, -21, 24, -6]), paint)
	kind.part(Shapes.box(Vector2(4, -13), 18, 11), Color("#cfe0e6"))
	kind.part(Shapes.circle(Vector2(-22, 14), 10), DARK)
	return kind.part(Shapes.circle(Vector2(22, 14), 10), DARK)
