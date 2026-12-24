extends Prop
## Portia speaks from behind a folding screen. It is her room, and nobody looks behind it.

const LINES: Array[String] = ["screen_1", "screen_2", "screen_3"]
## What Brutus answers her in the play, for whoever stays to the end.
const ANSWER := "“You are my true and honourable wife, as dear to me as are the ruddy drops that visit my sad heart.”"

var heard := 0

var _voice: Voice
var _use: Interactable


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 1.3, -0.5), -3.0)
	_use = handle("Knock on the frame", Vector3(1.5, 1.1, 0.3), Vector3(0, 1.2, 0.05), _speak)
	remember()


func capture() -> Dictionary:
	return {"heard": heard}


func restore(state: Dictionary) -> void:
	heard = int(state.get("heard", 0))


func _speak(_player: Player) -> void:
	if _voice.is_speaking():
		return
	if heard % (LINES.size() + 1) == LINES.size():
		Captions.say(self, ANSWER)
	else:
		_voice.speak("rome_brutus/" + LINES[heard % (LINES.size() + 1)])
	heard += 1
	_use.prompt = "Answer her" if heard % (LINES.size() + 1) == LINES.size() else "Hear her out"
