class_name CathedralTranseptReading
extends Prop
## A brass button under a card's desk. It plays the reading that is printed on the card.

@export var title := "Psalm 23"
@export var lines: Array = [] ## Of data/voices/cathedral_transept.json, in order.

var _voice: Voice
var _left: Array = []
var _button: Interactable


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.0, 0.1), -5.0)
	_voice.said.connect(func(_id: String) -> void: _go_on())
	cylinder(0.024, 0.01, Vector3(0, 0.88, 0.172), CathedralTransept.BRASS).rotation.x = PI / 2.0
	cylinder(0.014, 0.012, Vector3(0, 0.88, 0.18), "cathedral_transept_blue").rotation.x = PI / 2.0
	box(Vector3(0.09, 0.06, 0.05), Vector3(0, 0.88, 0.143), CathedralTransept.OAK)
	_button = handle("", Vector3(0.14, 0.08, 0.08), Vector3(0, 0.88, 0.17), func(_player: Player) -> void: play())
	_show()


func is_playing() -> bool:
	return _voice.is_speaking() or not _left.is_empty()


func play() -> void:
	click()
	if is_playing():
		_left = []
		_voice.quiet()
	else:
		_left = lines.duplicate()
		_go_on()
	_show()


func click() -> void:
	sound("cathedral_transept_pin", Vector3(0, 0.88, 0.17), -20.0, 0.7)


func _go_on() -> void:
	if not _left.is_empty():
		_voice.speak("cathedral_transept/" + String(_left.pop_front()))
	_show()


func _show() -> void:
	_button.prompt = "Stop the reading" if is_playing() else "Hear " + title
