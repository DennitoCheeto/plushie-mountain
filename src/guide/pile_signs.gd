class_name PileSigns
extends Node2D
## A small wooden sign over the pile of every face that is full (spec 07 §5): "PILE FULL". The smashers
## there carry or break big things until the haulers made room. The `Guide` updates it twice a second;
## the letters grow at farther zoom stops like the belt signs (`Conveyors.sign_scale`).

const TEXT: String = "PILE FULL"
## Where the sign stands: this far left of the face's foot (over the pile, where things land), its
## bottom this far above the level's floor.
const LEFT_OF_FACE: float = 260.0
const ABOVE_FLOOR: float = 110.0

## The board of each full level's sign (world), by level.
var boards: Dictionary[int, Rect2] = {}
var conveyors: Conveyors

var _drawn_scale: int = 0
## Where each sign's bottom middle stands, by level.
var _spots: Dictionary[int, Vector2] = {}


func _init(new_conveyors: Conveyors) -> void:
	conveyors = new_conveyors


## Shows a sign at each level whose pile is full (`full`: level -> where the sign's bottom middle
## stands), and takes the others away.
func show_full(full: Dictionary[int, Vector2]) -> void:
	if full == _spots:
		return
	_spots = full.duplicate()
	_lay_boards()


## True while the sign of this level shows.
func is_full(level: int) -> bool:
	return boards.has(level)


func _process(_delta: float) -> void:
	if not boards.is_empty() and conveyors.sign_scale() != _drawn_scale:
		_lay_boards()


func _lay_boards() -> void:
	boards.clear()
	for level: int in _spots:
		boards[level] = _board_at(_spots[level])
	queue_redraw()


func _board_at(bottom_middle: Vector2) -> Rect2:
	var scale_now: int = conveyors.sign_scale()
	var pixel: float = scale_now * PixelArt.ART
	var font_size: int = PixelFont.size(scale_now * int(PixelArt.ART))
	var text: Vector2 = PixelFont.font().get_string_size(
		TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
	)
	var size: Vector2 = _snap(text + 2.0 * Conveyors.SIGN_ROOM * pixel)
	return Rect2(_snap(bottom_middle - Vector2(size.x / 2.0, size.y)), size)


func _draw() -> void:
	_drawn_scale = conveyors.sign_scale()
	var font: Font = PixelFont.font()
	var pixel: float = _drawn_scale * PixelArt.ART
	var size: int = PixelFont.size(_drawn_scale * int(PixelArt.ART))
	for level: int in boards:
		var board: Rect2 = boards[level]
		draw_rect(board, Conveyors.SIGN_EDGE)
		draw_rect(board.grow(-PixelArt.ART), Conveyors.SIGN_BOARD)
		var at: Vector2 = board.position + Conveyors.SIGN_ROOM * pixel
		at.y += font.get_ascent(size)
		var shadow: Vector2 = _snap(at + Vector2.ONE * pixel)
		draw_string(font, shadow, TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Conveyors.SIGN_SHADOW)
		draw_string(font, _snap(at), TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Conveyors.SIGN)


static func _snap(point: Vector2) -> Vector2:
	return point.snapped(Vector2.ONE * PixelArt.ART)
