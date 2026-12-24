extends Prop
## The strings along the grotto's ceiling. Dark until somebody mends them.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const TWINKLE := "shader_type spatial;
render_mode unshaded;
uniform float power = 0.0;
varying flat float phase;
void vertex() { phase = INSTANCE_CUSTOM.x; }
void fragment() {
	float beat = 0.72 + 0.28 * sin(TIME * (1.1 + phase) + phase * 40.0);
	vec3 off = COLOR.rgb * 0.16 + vec3(0.02);
	ALBEDO = mix(off, COLOR.rgb * beat * 1.35, power);
}"

@export var wide := 11.3
@export var deep := 7.2
@export var high := 3.35

var _material: ShaderMaterial
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	add_to_group(Kit.FESTIVE)
	_material = ShaderMaterial.new()
	_material.shader = Shader.new()
	_material.shader.code = TWINKLE
	var x := wide / 2.0
	var z := deep / 2.0
	var lines: Array[Array] = [
		[Vector3(-x, high, -z), Vector3(x, high, -z), 6], [Vector3(x, high, -z), Vector3(x, high, z), 4], [Vector3(x, high, z), Vector3(-x, high, z), 6], [Vector3(-x, high, z), Vector3(-x, high, -z), 4],
		[Vector3(-x, high + 0.15, -z), Vector3(x, high + 0.15, z), 5], [Vector3(-x, high + 0.15, z), Vector3(x, high + 0.15, -z), 5]]
	var spots: Array[Vector3] = []
	var join := Kit.Join.new()
	for line: Array in lines:
		var from: Vector3 = line[0]
		var to: Vector3 = line[1]
		var swags: int = line[2]
		var path: Array[Vector3] = []
		var steps := swags * 8
		for i: int in steps + 1:
			var t := i / float(steps)
			var sag := fmod(t * swags, 1.0) if i < steps else 0.0
			path.append(from.lerp(to, t) - Vector3.UP * 0.32 * 4.0 * sag * (1.0 - sag))
		join.tube(path, 0.0055, "#1c4a30 r0.8", 4)
		for i: int in steps:
			spots.append(path[i] - Vector3.UP * 0.03)
	var wires := part(join.done(), Vector3.ZERO)
	wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulbs := MultiMesh.new()
	bulbs.transform_format = MultiMesh.TRANSFORM_3D
	bulbs.use_colors = true
	bulbs.use_custom_data = true
	bulbs.mesh = Shapes.sphere(Vector3(0.036, 0.058, 0.036), _material, 7)
	bulbs.instance_count = spots.size()
	for i: int in spots.size():
		bulbs.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
		bulbs.set_instance_color(i, Color(["#ff4030", "#ffb830", "#40d060", "#4090ff", "#ff70b8"][i % 5]).srgb_to_linear())
		bulbs.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var strands := MultiMeshInstance3D.new()
	strands.multimesh = bulbs
	strands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strands)
	for at: Vector3 in [Vector3(-3.0, 2.5, 0.6), Vector3(2.9, 2.5, -0.8)]:
		_lamps.append(lamp(at, Color("ffb070"), 0.0, 6.0))


func set_lit(now: bool) -> void:
	create_tween().tween_method(func(at: float) -> void: _material.set_shader_parameter(&"power", at), 0.0 if now else 1.0, 1.0 if now else 0.0, 1.2)
	for light: OmniLight3D in _lamps:
		create_tween().tween_property(light, "light_energy", 1.1 if now else 0.0, 1.2)
