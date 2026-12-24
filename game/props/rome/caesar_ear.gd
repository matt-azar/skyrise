extends Prop
## Caesar's bust, half turned away. He is deaf in his left ear.

var _voice: Voice


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.2))
	# He faces +Z, so his left is +X.
	handle("Speak into his left ear", Vector3(0.24, 0.5, 0.44), Vector3(0.17, 1.42, 0), func(_player: Player) -> void:
		Captions.say(self, "There is no answer.", 3.0))
	handle("Speak into his right ear", Vector3(0.24, 0.5, 0.44), Vector3(-0.17, 1.42, 0), func(_player: Player) -> void:
		if not _voice.is_speaking():
			_voice.speak("rome_caesar/deaf"))
