class_name FarMountain
extends Node2D
## The whole mountain and its pit, for when the view is zoomed out: millions of things are far too
## many to draw one by one. The grid goes to the graphics card as one picture of ids, one row of
## pixels per column (a column's stack from the bottom up, the way the grid keeps it, so that a
## changed column is copied over in one go), and `far.gdshader` works out each cell's colour from
## its id, the way `ThingLook.far_colour` does, and draws it as a little lump. Changed columns are
## marked and only copied while the picture is shown.

const SHADER: Shader = preload("res://src/mountain/far.gdshader")
## A cell that holds no thing: all four bytes full.
const AIR: int = 255
## The last byte of a thing's pixel: 0 for junk and heavy things, which the shader works out from
## the id; `CLOCK_FLAG` for the clock; `FIND_FLAG` plus its picture's column for a find.
const CLOCK_FLAG: int = 1
const FIND_FLAG: int = 2
## The picture goes to the graphics card at most this often while things keep changing.
const UPLOAD_SECONDS: float = 0.1
## Room for this many junk pictures in the shader (`junk_slots`).
const JUNK_SLOTS: int = 64

var grid: MountainGrid
## One row per column (from -apron), one pixel per cell from the column's floor up.
var image: Image

var _texture: ImageTexture
var _dirty: Dictionary[int, bool] = {}
var _blank: Texture2D
var _upload_wait: float = 0.0
var _stale: bool = false


func _init(new_grid: MountainGrid) -> void:
	grid = new_grid
	var rules: MountainRules = grid.rules
	var rows: PackedByteArray = []
	for column: int in range(-rules.apron, rules.columns):
		rows.append_array(_bytes_of(column))
	image = Image.create_from_data(
		_width(), rules.apron + rules.columns, false, Image.FORMAT_RGBA8, rows
	)
	_texture = ImageTexture.create_from_image(image)
	var white: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_blank = ImageTexture.create_from_image(white)
	var shading: ShaderMaterial = ShaderMaterial.new()
	shading.shader = SHADER
	shading.set_shader_parameter(&"cells", _texture)
	shading.set_shader_parameter(
		&"patches", ImageTexture.create_from_image(ThingLook.patch_image(grid))
	)
	shading.set_shader_parameter(
		&"colours", ImageTexture.create_from_image(ThingLook.far_table(grid))
	)
	shading.set_shader_parameter(&"behind", ShadowWall.BEHIND)
	shading.set_shader_parameter(&"columns", rules.columns)
	shading.set_shader_parameter(&"apron", rules.apron)
	shading.set_shader_parameter(&"rows", rules.rows)
	shading.set_shader_parameter(&"pit_rows", rules.pit_rows)
	shading.set_shader_parameter(&"seed_number", rules.mountain_seed)
	shading.set_shader_parameter(&"heavy_first_column", rules.heavy_first_column)
	shading.set_shader_parameter(&"heavy_per_mille", rules.heavy_per_mille)
	shading.set_shader_parameter(&"pit_heavy_per_mille", rules.pit_heavy_per_mille)
	shading.set_shader_parameter(&"things", PixelArt.THING_PICTURES.size())
	shading.set_shader_parameter(&"junk_count", ThingBook.junk().size())
	shading.set_shader_parameter(&"heavy_count", ThingBook.heavy().size())
	var junk_slots: PackedInt32Array = ThingLook.junk_slots()
	junk_slots.resize(JUNK_SLOTS)
	shading.set_shader_parameter(&"junk_slots", junk_slots)
	shading.set_shader_parameter(&"far_steps", ThingLook.FAR_STEPS)
	shading.set_shader_parameter(&"pit_steps", ThingLook.PIT_STEPS)
	shading.set_shader_parameter(&"shade_steps", PixelArt.SHADE_STEPS)
	material = shading


## Where the picture lies in the world: the ground in front, the mountain and the pit.
func area() -> Rect2:
	var rules: MountainRules = grid.rules
	var corner: Vector2 = Vector2(
		rules.face_x - rules.apron * rules.cell, rules.ground_y - rules.rows * rules.cell
	)
	var size: Vector2 = (
		Vector2(rules.apron + rules.columns, rules.rows + rules.pit_rows) * rules.cell
	)
	return Rect2(corner, size)


## The column changed; it is copied over the next time the picture is shown.
func mark(column: int) -> void:
	_dirty[column] = true


## The id the picture holds for this cell (-1 for air or outside); only up to date while the
## picture is shown.
func id_at(at: Vector2i) -> int:
	var index: int = at.y - grid.floor_row(at.x)
	if index < 0 or index >= _width() or at.x < -grid.rules.apron or at.x >= grid.rules.columns:
		return -1
	var pixel: Color = image.get_pixel(index, at.x + grid.rules.apron)
	if pixel.a8 == AIR:
		return -1
	return pixel.r8 + (pixel.g8 << 8) + (pixel.b8 << 16)


## The last byte of the picture for this cell (`CLOCK_FLAG`, `FIND_FLAG` and up, `AIR`, or 0).
func flag_at(at: Vector2i) -> int:
	var index: int = at.y - grid.floor_row(at.x)
	return image.get_pixel(index, at.x + grid.rules.apron).a8


func _process(delta: float) -> void:
	if not visible:
		return
	if not _dirty.is_empty():
		for column: int in _dirty:
			var row: Image = Image.create_from_data(
				_width(), 1, false, Image.FORMAT_RGBA8, _bytes_of(column)
			)
			image.blit_rect(row, Rect2i(0, 0, _width(), 1), Vector2i(0, column + grid.rules.apron))
		_dirty.clear()
		_stale = true
	_upload_wait -= delta
	if _stale and _upload_wait <= 0.0:
		_texture.update(image)
		_stale = false
		_upload_wait = UPLOAD_SECONDS


func _draw() -> void:
	draw_texture_rect(_blank, area(), false)


## How many cells a column can hold: the mountain's height and the pit's depth.
func _width() -> int:
	return grid.rules.rows + grid.rules.pit_rows


## The column's row of the picture: its ids from the bottom up (little-endian, so the last byte is
## 0), the clock and finds marked, then air.
func _bytes_of(column: int) -> PackedByteArray:
	var stack: PackedInt32Array = grid.stack_of(column)
	var bytes: PackedByteArray = stack.to_byte_array()
	if grid.clock_id >= 0:
		var at: int = stack.find(grid.clock_id)
		if at >= 0:
			bytes[at * 4 + 3] = CLOCK_FLAG
	for id: int in grid.finds:
		var at: int = stack.find(id)
		if at >= 0:
			bytes[at * 4 + 3] = FIND_FLAG + ThingLook.far_slot(grid, id)
	var air: PackedByteArray = []
	air.resize((_width() - stack.size()) * 4)
	air.fill(AIR)
	bytes.append_array(air)
	return bytes
