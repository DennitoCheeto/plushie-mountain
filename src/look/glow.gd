class_name Glow
extends RefCounted
## Soft additive light: what makes the gremlins, the moon and the sparks shine.

const SIZE: int = 256

static var _soft: GradientTexture2D
static var _additive: CanvasItemMaterial
static var _ring: GradientTexture2D


## A round spot that fades out to nothing.
static func soft() -> GradientTexture2D:
	if _soft == null:
		var gradient: Gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)]
		)
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.width = SIZE
		_soft.height = SIZE
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
	return _soft


## A thin bright ring that fades to nothing inside and outside, for shock rings.
static func ring() -> GradientTexture2D:
	if _ring == null:
		var gradient: Gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.72, 0.88, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
		)
		_ring = GradientTexture2D.new()
		_ring.gradient = gradient
		_ring.width = SIZE
		_ring.height = SIZE
		_ring.fill = GradientTexture2D.FILL_RADIAL
		_ring.fill_from = Vector2(0.5, 0.5)
		_ring.fill_to = Vector2(1.0, 0.5)
	return _ring


static func additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive


## A light of this colour and size.
static func light(color: Color, size: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = soft()
	sprite.material = additive()
	sprite.modulate = color
	sprite.scale = size / SIZE
	return sprite
