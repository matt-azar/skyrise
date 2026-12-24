extends Prop
## An oscilloscope on a trolley. Its knob goes through the lines it can see.

const LOOKS: Array[String] = ["Line voltage. Even as a floor.", "A camera line. Every tooth is a row of picture.", "Relay noise. It almost repeats.", "Unlabeled. Slow, like something asleep."]

var line := 0
var has_power := true

var _trace := ShaderMaterial.new()
var _knob: Node3D


func _ready() -> void:
	add_to_group(&"security_switch_power")
	remember()
	_trace.shader = load("res://game/props/security/switch/scope.gdshader") as Shader
	var glass := QuadMesh.new()
	glass.size = Vector2(0.19, 0.19)
	glass.material = _trace
	part(glass, Vector3(-0.08, 0.98, 0.2365))
	_knob = pivot(Vector3(0.13, 1.01, 0.236))
	cylinder(0.026, 0.024, Vector3(0, 0, 0.012), "#d9d0b6 r0.35", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.022, 0.003), Vector3(0, 0.012, 0.025), "#a03020 r0.4", _knob)
	for i: int in 2:
		cylinder(0.015, 0.018, Vector3(0.09 + i * 0.075, 0.88, 0.244), "#17191a r0.35").rotation.x = PI / 2.0
	words("LINE", 0.02, Vector3(0.13, 1.06, 0.237), Color("d9d0b6"), "sign")
	handle("Turn the knob", Vector3(0.46, 0.34, 0.1), Vector3(0, 0.95, 0.23), func(_player: Player) -> void:
		sound("click", _knob.position, -8.0)
		_choose((line + 1) % LOOKS.size())
		Captions.say(self, LOOKS[line] if has_power else "Dark. Its fuse is out.")).name = "Knob"
	_choose(0)


func set_power(id: String, on: bool) -> void:
	if id == "SCOPE":
		has_power = on
		_trace.set_shader_parameter(&"on", 1.0 if on else 0.0)


func _choose(which: int) -> void:
	line = which
	_knob.rotation.z = -which * 0.8
	_trace.set_shader_parameter(&"line", which)


func capture() -> Dictionary:
	return {"line": line}


func restore(state: Dictionary) -> void:
	_choose(clampi(int(state.get("line", 0)), 0, LOOKS.size() - 1))
