class_name RomeCaesarOmens
extends Prop
## The board where the augurers write what the gods said. It fills in as the player asks them.

const ASKED: Array[Array] = [["wine", "WINE"], ["smoke", "INCENSE"], ["grain", "CHICKENS"], ["birds", "BIRDS"], ["heart", "THE BEAST"]]

var _answers: Array[Label3D] = []
var _voice: Voice
var _told := false


func _ready() -> void:
	words("WHAT THE GODS SAID", 0.05, Vector3(0, 1.62, 0.032), Color("5b2119"), "serif_bold")
	for i: int in ASKED.size():
		var y := 1.51 - i * 0.092
		var asked := words(ASKED[i][1], 0.026, Vector3(-0.35, y, 0.032), Color("5b2119"), "serif_bold")
		asked.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var said := words("", 0.036, Vector3(-0.13, y, 0.032), Color("2a211b"), "hand")
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_answers.append(said)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.4))
	var rome := Rome.of(self)
	if rome != null:
		rome.restored.connect(func() -> void:
			_told = count() >= ASKED.size()
			_show())
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"caesar_omen":
				_show()
				_report())
	_show()


func _show() -> void:
	var omens: Dictionary = RomeCaesarHouse.memory(self).get("omens", {})
	for i: int in ASKED.size():
		_answers[i].text = String(omens.get(ASKED[i][0], ". . ."))


func count() -> int:
	return (RomeCaesarHouse.memory(self).get("omens", {}) as Dictionary).size()


func _report() -> void:
	if _told or count() < ASKED.size():
		return
	_told = true
	fact("rome_omens")
	await get_tree().create_timer(4.0, false).timeout
	if is_inside_tree():
		_voice.speak("rome_caesar/augurers")
