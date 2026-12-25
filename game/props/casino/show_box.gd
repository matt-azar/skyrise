class_name CasinoShowBox
extends Prop
## A small brass grille with a button: the call box in the dressing room, or the bell on the
## maitre d's stand. Each press says the next of its lines.

@export var lines := "call" ## Lines in data/voices/casino_show.json, such as call_0 and call_1.
@export var count := 3
@export var prompt := "Press for the stage manager"

var said := 0

var _voice: Voice


func _ready() -> void:
	remember()
	_voice = Voice.add_to(self, Vector3(0, 0.05, 0.05), -2.0)
	handle(prompt, Vector3(0.2, 0.24, 0.12), Vector3(0, 0.02, 0.03), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -10.0)
		if not _voice.is_speaking():
			_voice.speak("casino_show/%s_%d" % [lines, said % count])
			said += 1)


func capture() -> Dictionary:
	return {"said": said}


func restore(state: Dictionary) -> void:
	said = int(state.get("said", 0))
