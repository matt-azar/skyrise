extends Prop
## Caesar's bust, half turned away. He is deaf in his left ear, and will not say so twice.

const LEFT: Array[String] = ["Nothing.", "Nothing. You try it louder. Nothing.", "He was told about Cassius on this side."]

var _tries := 0
var _voice: Voice


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.2))
	# He faces +Z, so his left is +X.
	handle("Speak into his left ear", Vector3(0.24, 0.5, 0.44), Vector3(0.17, 1.42, 0), func(_player: Player) -> void:
		Captions.say(self, LEFT[_tries % LEFT.size()], 3.0)
		_tries += 1)
	handle("Speak into his right ear", Vector3(0.24, 0.5, 0.44), Vector3(-0.17, 1.42, 0), func(_player: Player) -> void:
		if not _voice.is_speaking():
			_voice.speak("rome_caesar/deaf"))
