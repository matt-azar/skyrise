class_name RomeCampGuard
extends Prop
## One of the two hollow men at the door of the tent.

@export var answer := "pleasure"

var _man: RomeCampMan
var _voice: Voice


func _ready() -> void:
	_man = RomeCampMan.new()
	add_child(_man)
	_man.set_up(RomeCampKit.new())
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0))
	handle("Speak to the guard", Vector3(0.7, 1.5, 0.6), Vector3(0, 1.1, 0.1), _speak)


func _speak(_player: Player) -> void:
	_voice.speak("rome_camp_guard/" + answer)
