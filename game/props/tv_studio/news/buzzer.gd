extends Prop
## The intercom on the reception desk. Press it and somebody answers.

const ANSWERS: Array[String] = ["go_in", "arch", "minute", "still"]

var _voice: Voice
var _button: MeshInstance3D
var _lamp: MeshInstance3D
var _pressed := 0


func _ready() -> void:
	_button = cylinder(0.02, 0.016, Vector3(0.045, 0.06, 0.02), "#c9652a r0.3")
	_lamp = ball(0.007, Vector3(0.045, 0.057, -0.03), "#4a1410 r0.3")
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0), 2.0)
	_voice.said.connect(func(_id: String) -> void: _light(false))
	handle("Press the buzzer", Vector3(0.2, 0.14, 0.18), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		if _voice.is_speaking():
			return
		sound("tv_buzz", Vector3(0, 0.05, 0), -8.0)
		var push := create_tween()
		push.tween_property(_button, "position:y", 0.052, 0.05)
		push.tween_interval(0.6)
		push.tween_property(_button, "position:y", 0.06, 0.1)
		_light(true)
		var line := ANSWERS[mini(_pressed, ANSWERS.size() - 1)]
		_pressed += 1
		await get_tree().create_timer(1.4, false).timeout
		if is_inside_tree() and not _voice.is_speaking():
			_voice.speak("tv_news/" + line))


func _light(lit: bool) -> void:
	_lamp.mesh.surface_set_material(0, Blocks.material("#ff5a2a g3" if lit else "#4a1410 r0.3"))
