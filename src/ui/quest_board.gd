class_name QuestBoard
extends Control
## Left side of the screen: Pip, what Pip says, and the pictures of the missing things.

const ASKING: String = "I lost these somewhere in there.\nClick one when you see it!"
const LOOKING: String = "Here comes the pile..."
const DONE: String = "That's everything!\nYou're the best."

var pip: Pip
var speech: Label
var cards: Array[WantedCard] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip = Pip.new()
	pip.position = Vector2(215, 480)
	add_child(pip)
	speech = Label.new()
	speech.position = Vector2(20, 510)
	speech.size = Vector2(400, 90)
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size", 25)
	add_child(speech)


## Clears the board while a new pile drops.
func wait_for_pile() -> void:
	for card: WantedCard in cards:
		remove_child(card)
		card.queue_free()
	cards.clear()
	speech.text = LOOKING


func ask(wanted: Array[ThingKind]) -> void:
	wait_for_pile()
	for i: int in wanted.size():
		var card: WantedCard = WantedCard.new(wanted[i])
		card.position = Vector2(26 + i * 132, 630)
		add_child(card)
		cards.append(card)
	speech.text = ASKING


## Ticks the card, lets Pip cheer, and returns where the card is on screen.
func celebrate(id: StringName) -> Vector2:
	speech.text = TreasureBook.LINES[id]
	pip.cheer()
	for card: WantedCard in cards:
		if card.kind.id == id:
			card.mark_found()
			return card.position + card.size / 2.0
	return pip.position


func finish() -> void:
	speech.text = DONE
	pip.cheer()
