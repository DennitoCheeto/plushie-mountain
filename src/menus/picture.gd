class_name Picture
extends Control
## The picture on a menu card: the crew member or vehicle in its own pixel art, standing still, as
## big as fits (whole screen pixels per art pixel), or the round picture of a machine
## (`PixelArt.MILESTONE_NAMES`). Locked ones are dark silhouettes.

## The biggest a picture is blown up, in screen pixels per art pixel.
const MOST_SCALE: int = 5
const SIZE: Vector2 = Vector2(288, 200)
## How big it is on a card of the Machines menu.
const SMALL: Vector2 = Vector2(184, 150)
## How dark what is locked is: a flat shape, or a round picture one can just make out.
const HIDDEN: float = 1.0
const HALF_HIDDEN: float = 0.85
const SILHOUETTE: Color = Color("#181425")
const SILHOUETTE_SHADER: String = """
shader_type canvas_item;
uniform vec4 colour : source_color;
uniform float hidden;
void fragment() {
	vec4 own = texture(TEXTURE, UV);
	COLOR = vec4(mix(own.rgb, colour.rgb, hidden), own.a);
}
"""

static var _silhouette: Shader

var kind: StringName
## The parts, laid out in art pixels; scaled and put on the card's floor.
var stage: Node2D = Node2D.new()
## Screen pixels per art pixel.
var pixel_scale: int = 1
## A round machine picture (shown half dark when locked), not a crew member or vehicle. The crew
## and the round pictures share names ("golem"), so the kind alone does not say it.
var is_round: bool = false
var lit: bool = true:
	set(value):
		lit = value
		_show_lit()


func _init(new_kind: StringName, room: Vector2 = SIZE) -> void:
	kind = new_kind
	custom_minimum_size = room
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(stage)
	for part: Sprite2D in _parts():
		part.scale = Vector2.ONE
		part.use_parent_material = true
		stage.add_child(part)
	var box: Rect2 = drawn_box()
	pixel_scale = clampi(floori(minf(room.x / box.size.x, room.y / box.size.y)), 1, MOST_SCALE)
	stage.scale = Vector2.ONE * pixel_scale
	# Standing on the bottom, in the middle.
	stage.position = (
		(Vector2(room.x / 2.0, room.y) - Vector2(box.get_center().x, box.end.y) * pixel_scale)
		. round()
	)
	_show_lit()


## Where the parts have pixels, in art pixels around the stage's origin.
func drawn_box() -> Rect2:
	var box: Rect2 = Rect2()
	var first: bool = true
	for part: Sprite2D in stage.get_children():
		var cell: Vector2i = (
			Vector2i(part.texture.get_size()) / Vector2i(part.hframes, part.vframes)
		)
		var sheet: Image = PixelArt.image(part.texture.resource_path)
		var used: Rect2i = sheet.get_region(Rect2i(part.frame_coords * cell, cell)).get_used_rect()
		var drawn: Rect2 = Rect2(part.position + part.offset + Vector2(used.position), used.size)
		box = drawn if first else box.merge(drawn)
		first = false
	return box


func _show_lit() -> void:
	if lit:
		stage.material = null
		return
	if _silhouette == null:
		_silhouette = Shader.new()
		_silhouette.code = SILHOUETTE_SHADER
	var dark: ShaderMaterial = ShaderMaterial.new()
	dark.shader = _silhouette
	dark.set_shader_parameter(&"colour", SILHOUETTE)
	dark.set_shader_parameter(&"hidden", HALF_HIDDEN if is_round else HIDDEN)
	stage.material = dark


## The sprites of this kind, as they stand, in art pixels from its feet (or wheels).
func _parts() -> Array[Sprite2D]:
	var parts: Array[Sprite2D] = []
	match kind:
		&"smasher":
			parts = [_raccoon(PixelArt.Kind.SMASHER)]
		&"hauler":
			parts = [_raccoon(PixelArt.Kind.HAULER)]
		&"big_gremlin":
			parts = [_big(PixelArt.bear_sheet)]
		&"golem":
			parts = [_big(PixelArt.golem_sheet)]
		&"cart":
			parts = [_cart()]
		&"truck":
			parts = _truck()
		&"catapult":
			parts = _catapult()
		&"digger":
			parts = _digger()
		_:
			is_round = true
			parts = [_machine()]
	return parts


## The round picture of a machine of the pit. The sheet is already drawn at the menus' size.
func _machine() -> Sprite2D:
	var drawn: Sprite2D = Sprite2D.new()
	drawn.texture = PixelArt.texture(PixelArt.MILESTONES)
	drawn.centered = false
	drawn.hframes = PixelArt.MILESTONE_NAMES.size()
	drawn.vframes = 2
	drawn.frame = PixelArt.MILESTONE_NAMES.find(kind)
	assert(drawn.frame >= 0 and PixelArt.MILESTONE_NAMES.has(kind), "no picture " + kind)
	return drawn


func _raccoon(pixel_kind: PixelArt.Kind) -> Sprite2D:
	var picture: Sprite2D = Gremlin.picture_of(PixelArt.raccoon_sheet)
	picture.frame = PixelArt.raccoon_frame(pixel_kind, PixelArt.Anim.IDLE, 0)
	return picture


func _big(sheet: PixelArt.Sheet) -> Sprite2D:
	var picture: Sprite2D = Gremlin.picture_of(sheet)
	picture.frame = sheet.frame(0, PixelArt.Anim.IDLE, 0)
	return picture


## The first cart that is for sale (the row above it is the wheelbarrow everyone has).
func _cart() -> Sprite2D:
	var cart: Sprite2D = PixelArt.part(
		PixelArt.CART, PixelArt.CART_CELL, PixelArt.CART_FOOT, 2, PixelArt.CART_ROWS
	)
	cart.frame = cart.hframes
	return cart


func _truck() -> Array[Sprite2D]:
	var bed: Sprite2D = PixelArt.part(
		PixelArt.TRUCK_BED,
		PixelArt.BED_CELL,
		PixelArt.BED_HINGE,
		PixelArt.HEAP_STEPS + 1 + 2 * PixelArt.TIP_PICTURES,
		PixelArt.TRUCK_BEDS.size()
	)
	bed.position = Vector2(Truck.BED_FRONT - PixelArt.TRUCK_BEDS[0], Truck.CHASSIS_TOP)
	var body: Sprite2D = PixelArt.part(
		PixelArt.TRUCK,
		PixelArt.TRUCK_CELL,
		PixelArt.TRUCK_FOOT,
		PixelArt.TRUCK_COLUMNS,
		PixelArt.TRUCK_BEDS.size() * 2
	)
	return [bed, body]


func _catapult() -> Array[Sprite2D]:
	var arm: Sprite2D = PixelArt.part(
		PixelArt.CATAPULT_ARM,
		PixelArt.THROW_CELL,
		PixelArt.THROW_PIVOT,
		PixelArt.CATAPULT_ANGLE_COUNT,
		PixelArt.CATAPULT_ARMS.size()
	)
	arm.frame = PixelArt.angle_picture(
		Catapult.REST_ANGLE, PixelArt.CATAPULT_ANGLES, PixelArt.CATAPULT_ANGLE_COUNT
	)
	arm.position = Catapult.PIVOT
	var body: Sprite2D = PixelArt.part(
		PixelArt.CATAPULT, PixelArt.CATAPULT_CELL, PixelArt.CATAPULT_FOOT, 2, 2
	)
	return [arm, body]


func _digger() -> Array[Sprite2D]:
	var arm: Sprite2D = PixelArt.part(
		PixelArt.DIGGER_ARM,
		PixelArt.ARM_CELL,
		PixelArt.ARM_PIVOT,
		PixelArt.ARM_COLUMNS,
		ceili(float(PixelArt.DIGGER_ANGLE_COUNT) / PixelArt.ARM_COLUMNS)
	)
	arm.frame = PixelArt.angle_picture(
		Digger.REST_ANGLE, PixelArt.DIGGER_ANGLES, PixelArt.DIGGER_ANGLE_COUNT
	)
	arm.position = Digger.PIVOT
	var shown: float = PixelArt.picture_angle(
		arm.frame, PixelArt.DIGGER_ANGLES, PixelArt.DIGGER_ANGLE_COUNT
	)
	var body: Sprite2D = PixelArt.part(
		PixelArt.DIGGER, PixelArt.DIGGER_CELL, PixelArt.DIGGER_FOOT, PixelArt.DIGGER_COLUMNS, 1
	)
	var bucket: Sprite2D = PixelArt.part(
		PixelArt.BUCKET,
		PixelArt.BUCKET_CELL,
		PixelArt.BUCKET_PIN,
		Digger.Scoop.size(),
		PixelArt.BUCKET_SIZES
	)
	bucket.position = Digger.PIVOT + (Vector2.from_angle(shown) * Digger.BOOM).round()
	return [arm, body, bucket]
