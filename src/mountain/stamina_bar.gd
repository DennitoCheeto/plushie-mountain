class_name StaminaBar
extends Node2D
## The small bar under the pointer that shows your fist's stamina (spec 08 §4): as full as what is
## left, with a light frame that stands out from the junk; fill and frame are red while punches
## are weak. It only shows while the fist is busy or not fully rested.
## Square pixels of one size on the screen at every zoom, so that it can be read far out too.

## The bar without its frames, in its own pixels.
const WIDE: int = 20
const HIGH: int = 3
## How far under the pointer its top is, in its own pixels: clear of the mouse arrow and
## of the bare hands' ring.
const BELOW: int = 14
## Its pixels are art pixels, but never smaller than this many screen pixels.
const LEAST: float = 2.0
const EDGE: Color = Color("#181425")
const FRAME: Color = Color("#ffffff")
const EMPTY: Color = Color("#262b44")
const FRESH: Color = Color("#63c74d")
const TIRED: Color = Color("#e43b44")

var stamina: Stamina
## Punches are weak now: too little is left, or too much lies around.
var tired: bool = false


func _init(new_stamina: Stamina) -> void:
	stamina = new_stamina
	visible = false


## Shows the bar under `pointer` (or not at all), with the view at `zoom`.
func show_at(pointer: Vector2, zoom: float, is_tired: bool, shown: bool) -> void:
	visible = shown
	if not shown:
		return
	tired = is_tired
	position = pointer
	scale = Vector2.ONE * maxf(PixelArt.ART, LEAST / zoom)
	queue_redraw()


## How many of its `WIDE` pixels are filled: only a full bar is whole, only an empty one is bare.
func filled() -> int:
	if stamina.share <= 0.0:
		return 0
	return clampi(floori(stamina.share * WIDE), 1, WIDE)


## The colour of the filled part.
func colour() -> Color:
	return TIRED if tired else FRESH


func _draw() -> void:
	var corner: Vector2 = Vector2(-WIDE / 2.0, BELOW)
	var inside: Rect2 = Rect2(corner, Vector2(WIDE, HIGH))
	draw_rect(inside.grow(2.0), EDGE)
	draw_rect(inside.grow(1.0), TIRED if tired else FRAME)
	draw_rect(inside, EMPTY)
	draw_rect(Rect2(corner, Vector2(filled(), HIGH)), colour())
