class_name FarMountain
extends Sprite2D
## The whole mountain as one small picture, one pixel per cell, for when the view is zoomed out:
## 10,000 separate things are far too many to draw one by one. A shader turns each pixel into a
## little lump. Changed columns are marked and only redrawn while the picture is shown.

const SHADER: Shader = preload("res://src/mountain/far.gdshader")

var grid: MountainGrid
var image: Image

var _texture: ImageTexture
var _dirty: Dictionary[int, bool] = {}


func _init(new_grid: MountainGrid) -> void:
	grid = new_grid
	var rules: MountainRules = grid.rules
	var width: int = rules.apron + rules.columns
	image = Image.create_empty(width, rules.rows, false, Image.FORMAT_RGBA8)
	# Painted the first time it is shown: building it takes a moment that most games never need.
	for column: int in range(-rules.apron, rules.columns):
		_dirty[column] = true
	_texture = ImageTexture.create_from_image(image)
	texture = _texture
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	scale = Vector2.ONE * rules.cell
	position = Vector2(
		rules.face_x - rules.apron * rules.cell, rules.ground_y - rules.rows * rules.cell
	)
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER
	(material as ShaderMaterial).set_shader_parameter("behind", ShadowWall.BEHIND)


## The column changed; it is redrawn the next time the picture is shown.
func mark(column: int) -> void:
	_dirty[column] = true


## The colour drawn for this cell (clear for air); only up to date while the picture is shown.
func colour_at(at: Vector2i) -> Color:
	return image.get_pixel(at.x + grid.rules.apron, grid.rules.rows - 1 - at.y)


func _process(_delta: float) -> void:
	if not visible or _dirty.is_empty():
		return
	for column: int in _dirty:
		_paint(column)
	_dirty.clear()
	_texture.update(image)


func _paint(column: int) -> void:
	var x: int = column + grid.rules.apron
	var rows: int = grid.rules.rows
	var height: int = grid.height(column)
	for row: int in rows:
		var colour: Color = Color(0, 0, 0, 0)
		if row < height:
			colour = ThingLook.far_colour(grid, grid.id_at(Vector2i(column, row)))
		image.set_pixel(x, rows - 1 - row, colour)
