extends Prop
## An equipment rack. Its lights run off one small shader, and its labelled
## switches do what they say, or at least change the lights.

const LIGHTS := "shader_type spatial;
render_mode unshaded;
uniform vec2 cells = vec2(16.0, 5.0);
uniform float seed = 1.0;
uniform float pace = 1.0;
uniform float awake = 1.0;
float dice(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 at = UV * cells;
	vec2 cell = floor(at);
	float kind = dice(cell + seed);
	float beat = floor(TIME * pace * (0.6 + 3.0 * dice(cell + seed + 7.0)) + kind * 9.0);
	float lit = step(0.42, dice(cell + beat * 0.37 + seed)) * step(0.18, kind) * awake;
	float shape = smoothstep(0.3, 0.2, length((fract(at) - 0.5) * vec2(1.0, 1.0)));
	vec3 color = kind < 0.62 ? vec3(1.0, 0.45, 0.12) : (kind < 0.86 ? vec3(0.3, 1.0, 0.45) : vec3(1.0, 0.16, 0.1));
	ALBEDO = mix(vec3(0.012), color * mix(0.07, 0.95, lit), shape);
}"

@export var switches: Array = ["DELAY", "ECHO", "HOLD"]
@export var remarks: Array = []
@export var seed_value := 1.0
@export var start_on := true

var on: Array[bool] = []

var _lights: Array[ShaderMaterial] = []
var _levers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.44, 0.14 if i < 2 else 0.055)
		var material := ShaderMaterial.new()
		material.shader = _shader()
		material.set_shader_parameter(&"seed", seed_value * 3.1 + i)
		material.set_shader_parameter(&"cells", [Vector2(16, 5), Vector2(22, 7), Vector2(24, 3)][i])
		quad.material = material
		_lights.append(material)
		part(quad, Vector3(0, [1.78, 1.52, 0.86][i], 0.306))
	for i: int in switches.size():
		on.append(start_on)
		var x := (i - (switches.size() - 1) / 2.0) * 0.44 / switches.size()
		var lever := pivot(Vector3(x, 1.2, 0.31))
		cylinder(0.016, 0.01, Vector3.ZERO, "chrome", lever).rotation.x = PI / 2.0
		var stick := cylinder(0.006, 0.045, Vector3(0, 0.014, 0.02), "chrome", lever)
		stick.rotation.x = 0.7
		_levers.append(lever)
		words(String(switches[i]), 0.0145, Vector3(x, 1.262, 0.308), Color("#f3ead3"), "sign")
		_handles.append(handle("", Vector3(0.42 / switches.size(), 0.17, 0.08), Vector3(x, 1.215, 0.33), _use.bind(i)))
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	for i: int in mini(on.size(), (state as Array).size()):
		on[i] = bool(state[i])
	_show()


static var _shared: Shader


static func _shader() -> Shader:
	if _shared == null:
		_shared = Shader.new()
		_shared.code = LIGHTS
	return _shared


func _use(_player: Player, which: int) -> void:
	on[which] = not on[which]
	sound("switch", _levers[which].position, -6.0)
	if which < remarks.size() and not String(remarks[which]).is_empty():
		Captions.say(self, String(remarks[which]))
	_show()


func _show() -> void:
	for i: int in switches.size():
		_levers[i].rotation.x = 0.0 if on[i] else 1.5
		_handles[i].prompt = "%s: %s" % [String(switches[i]).capitalize(), "on" if on[i] else "off"]
		if i < 3:
			_lights[i].set_shader_parameter(&"awake", 1.0 if on[i] else 0.0)
			_lights[i].set_shader_parameter(&"pace", 1.0 + i)
