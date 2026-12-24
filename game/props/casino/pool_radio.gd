extends Prop
## A transistor radio somebody left on. It gets four stations, all of them this one.

const LINES: Array[String] = ["radio_weather", "radio_ball", "radio_comet", "radio_night"]

var at := -1

var _voice: Voice
var _dial: MeshInstance3D


func _ready() -> void:
	_dial = cylinder(0.022, 0.012, Vector3(0.075, 0.075, 0.037), "#ecdcb6 r0.4")
	_dial.rotation.x = PI / 2.0
	_voice = Voice.add_to(self, Vector3(0, 0.08, 0.04), -6.0)
	handle("Turn the dial", Vector3(0.3, 0.22, 0.16), Vector3(0, 0.1, 0.02), _on_used)
	remember()


func _on_used(_player: Player) -> void:
	at = (at + 1) % (LINES.size() + 1)
	_dial.rotation.z = at * 0.9
	sound("casino_pool_tune", Vector3(0, 0.08, 0.04), -12.0)
	_voice.quiet()
	if at < LINES.size():
		var mine := at
		get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
			if at == mine:
				_voice.speak("casino_pool/" + LINES[mine]))


func capture() -> Dictionary:
	return {"at": at}


func restore(state: Dictionary) -> void:
	at = int(state.get("at", at))
