extends Prop
## An intercom with three buttons. Everyone who answers can see who is asking.

const TO: Array[Array] = [["WATCH", "watch", "the watch room"], ["LAMP", "lamp", "the lamp deck"], ["WARDEN", "warden", "the Warden"]]

var calls: Array[int] = [0, 0, 0]

var _voice: Voice
var _lights: Array[MeshInstance3D] = []
var _call := 0


func _ready() -> void:
	remember()
	rounded(Vector3(0.3, 0.12, 0.2), 0.015, Vector3(0, 0.062, -0.02), "#d8cfb4 r0.4")
	for i: int in 7:
		box(Vector3(0.13, 0.005, 0.004), Vector3(-0.065, 0.03 + i * 0.011, 0.081), "#3a3a34 r0.6")
	_voice = Voice.add_to(self, Vector3(-0.06, 0.08, 0.08), -2.0)
	_voice.said.connect(func(_id: String) -> void: _show(-1))
	for i: int in 3:
		var y := 0.1 - i * 0.034
		rounded(Vector3(0.026, 0.02, 0.012), 0.003, Vector3(0.035, y, 0.084), "#7a2a22 r0.4")
		words(TO[i][0], 0.017, Vector3(0.087, y, 0.0815), Color("20302c"), "sign")
		_lights.append(ball(0.005, Vector3(0.133, y, 0.082), "#ffb040 r0.3"))
		var use_it := handle("Call %s" % TO[i][2], Vector3(0.14, 0.033, 0.016), Vector3(0.08, y, 0.084), func(_player: Player) -> void: call_up(i))
		use_it.name = "Button%d" % (i + 1)
	_show(-1)


func call_up(i: int) -> void:
	_call += 1
	var mine := _call
	if _voice.is_speaking():
		_voice.quiet()
	sound("security_gate_buzz", _voice.position, -12.0, 1.0 + i * 0.08)
	_show(i)
	calls[i] += 1
	await get_tree().create_timer(1.1, false).timeout
	if is_inside_tree() and mine == _call:
		_voice.speak("security_gate/%s_%d" % [TO[i][1], (calls[i] - 1) % 2 + 1])


func _show(on: int) -> void:
	for i: int in 3:
		_lights[i].material_override = Blocks.material("#ffb040 r0.3 g4") if i == on else Blocks.material("#4a3a20 r0.3")


func capture() -> Array:
	return calls.duplicate()


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in mini(was.size(), 3):
		calls[i] = int(was[i])
