class_name RomeCampGuard
extends Prop
## One of the two hollow men at the door of the tent. They are facing the yard until
## something comes to the tent. After that they face the tent.

@export var answer := "pleasure"

var turned := false

var _man: RomeCampMan
var _voice: Voice
var _spoken := 0


func _ready() -> void:
	_man = RomeCampMan.new()
	add_child(_man)
	_man.set_up(RomeCampKit.new())
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0))
	handle("Speak to the guard", Vector3(0.7, 1.5, 0.6), Vector3(0, 1.1, 0.1), _speak)
	remember()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"ghost" and not turned:
				rome.when_unseen(self, Vector3(0, 1.4, 0), _turn))


func _speak(_player: Player) -> void:
	_spoken += 1
	if turned:
		Captions.say(self, "He would rather look this way, if it is all the same to you.")
	elif _spoken % 2 == 1:
		_voice.speak("rome_camp_guard/" + answer)
	else:
		Captions.say(self, "Nobody in the helmet. He has been told not to discuss it.")


func _turn() -> void:
	turned = true
	_man.rotation.y = PI


func capture() -> Dictionary:
	return {"turned": turned}


func restore(state: Dictionary) -> void:
	if bool(state.get("turned", false)):
		_turn()
