class_name RisingWords
extends Control
## Small words that rise from a place and are gone again: what a purchase brought (spec 08b §3). Two in
## a row at the same place become one. While `held` they wait: the ones in the yard show once the menu
## is closed. `PayoffFloats` says where each place is.

const SECONDS: float = 2.2
## Screen pixels a second.
const RISE: float = 44.0
## A purchase at the same place this soon after the last one joins it.
const JOIN_SECONDS: float = 0.8
## Room kept to the sides of the screen, and how many screen pixels the dark edge of a letter is.
const MARGIN: float = 16.0
const EDGE: float = 3.0
const GREEN: Color = Color("#63c74d")


class Words:
	## Where it rises from: whatever `spot_of` knows.
	var place: StringName
	var gain: Payoff.Gain
	var age: float = 0.0


var all: Array[Words] = []
var held: bool = false:
	set(value):
		held = value
		visible = not value
## Where a place is on the screen; a place without one (`Vector2.INF`) shows nothing.
var spot_of: Callable


func _init(new_spot_of: Callable) -> void:
	spot_of = new_spot_of
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MenuStyle.dress(self)


func rise(place: StringName, gain: Payoff.Gain) -> void:
	for words: Words in all:
		if words.place == place and words.age < JOIN_SECONDS:
			words.gain.join(gain)
			return
	var added: Words = Words.new()
	added.place = place
	# Its own copy: the same purchase rises in two places.
	added.gain = Payoff.Gain.new(gain.kind, gain.amount, gain.words)
	all.append(added)


## What shows now, for tests.
func texts() -> Array[String]:
	var shown: Array[String] = []
	for words: Words in all:
		shown.append(words.gain.text())
	return shown


func _process(delta: float) -> void:
	if held or all.is_empty():
		return
	for words: Words in all:
		words.age += delta
	all = all.filter(func(words: Words) -> bool: return words.age < SECONDS)
	queue_redraw()


func _draw() -> void:
	var font: Font = PixelFont.font()
	var font_size: int = MenuStyle.BIG_SIZE
	for words: Words in all:
		var spot: Vector2 = spot_of.call(words.place)
		if not spot.is_finite():
			continue
		var text: String = words.gain.text()
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var most: float = maxf(MARGIN, Main.SCREEN.x - wide - MARGIN)
		var on_screen: bool = spot.x > 0.0 and spot.x < Main.SCREEN.x
		var left: float = spot.x - wide / 2.0
		if on_screen:
			left = clampf(left, MARGIN, most)
		var at: Vector2 = Vector2(left, spot.y - words.age * RISE).round()
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_write(font, at + side * EDGE, text, MenuStyle.DARK)
		_write(font, at, text, colour_of(words.gain.kind))


func _write(font: Font, at: Vector2, text: String, colour: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, MenuStyle.BIG_SIZE, colour)


static func colour_of(kind: Payoff.Kind) -> Color:
	match kind:
		Payoff.Kind.DIAMONDS:
			return MenuStyle.DIAMOND
		Payoff.Kind.WORDS:
			return MenuStyle.GOLD
	return GREEN
