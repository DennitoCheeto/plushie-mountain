class_name BuildSite
extends Node2D
## One building of the base, built from junk (spec 05 §6): a pixel-art sprite from its sheet
## (`PixelArt.BUILDINGS`). While the builders put it up it stands in scaffolding and grows from the
## bottom in steps: bare scaffolding, a quarter, half, three quarters, then it stands. Standing, its
## animation plays (smoke, fire, sparks, a turning wheel, "Z z"). Its position is the middle of its
## foot; it is never scaled.

## A new step went up, at this point (seen from the site): the middle of the new part.
signal piece_added(at: Vector2)
## The last step went up.
signal done

## The boxes around each kind's standing picture, made once.
static var _boxes: Dictionary[StringName, Rect2] = {}

## What it is: a kind of `PixelArt.BUILDINGS` (den, den_small, bunks, garage, ...).
var kind: StringName
## The picture it shows: its kind, or the "_low" version of it once another level stands on top
## (spec 06 §10): a deck instead of its roof.
var look: StringName:
	set(value):
		look = value
		_picture.texture = PixelArt.texture(PixelArt.BUILDINGS[look][0])
		_show()
## How far it has come, 0..1; 1: it stands.
var share: float = 0.0:
	set(value):
		var before: int = shown()
		var was_done: bool = is_done()
		share = clampf(value, 0.0, 1.0)
		_show()
		if not _ready_done:
			return
		if shown() > before:
			var whole: Rect2 = box()
			var middle: float = (shown() - 0.5) / PixelArt.BUILD_STEPS
			piece_added.emit(Vector2(whole.get_center().x, -whole.size.y * minf(middle, 1.0)))
		if is_done() and not was_done:
			done.emit()

var _picture: Sprite2D
var _ready_done: bool = false
## Where the animation is; it starts at a point that depends on where it stands, so that buildings
## of a kind don't move in step (and the game's random numbers are left alone).
var _time: float = 0.0


func _init(new_kind: StringName, new_share: float) -> void:
	kind = new_kind
	_picture = PixelArt.building(kind)
	look = kind
	add_child(_picture)
	share = new_share


func _ready() -> void:
	_ready_done = true
	_time = fposmod(position.x * 0.0137, 10.0)


func _process(delta: float) -> void:
	_time += delta
	_show()


func is_done() -> bool:
	return share >= 1.0


## How many of its steps stand: 0 (bare scaffolding) to `BUILD_STEPS` (done).
func shown() -> int:
	if share >= 1.0:
		return PixelArt.BUILD_STEPS
	return mini(floori(share * PixelArt.BUILD_STEPS), PixelArt.BUILD_STEPS - 1)


## The picture it shows now: a frame of its animation, or its build step.
func picture() -> int:
	return _picture.frame


## The box around the whole standing building as it looks now, seen from its foot.
func box() -> Rect2:
	return box_of(look)


## Its "_low" version, if it has one (else its kind): what it looks like with a level on top.
static func low_of(of_kind: StringName) -> StringName:
	var low: StringName = StringName(String(of_kind) + "_low")
	return low if PixelArt.BUILDINGS.has(low) else of_kind


func _show() -> void:
	var columns: int = PixelArt.building_columns(look)
	if is_done():
		var info: Array = PixelArt.BUILDINGS[look]
		_picture.frame = int(_time * info[3]) % info[2]
	else:
		_picture.frame = columns + shown()


## The box around a kind's standing picture (its first frame), in world units from its foot.
static func box_of(of_kind: StringName) -> Rect2:
	if not _boxes.has(of_kind):
		var info: Array = PixelArt.BUILDINGS[of_kind]
		var cell: Vector2i = info[1]
		var used: Rect2i = (
			PixelArt.image(info[0]).get_region(Rect2i(Vector2i.ZERO, cell)).get_used_rect()
		)
		var foot: Vector2i = PixelArt.building_foot(of_kind)
		var from_foot: Rect2 = Rect2(Vector2(used.position - foot), Vector2(used.size))
		_boxes[of_kind] = Rect2(from_foot.position * PixelArt.ART, from_foot.size * PixelArt.ART)
	return _boxes[of_kind]
