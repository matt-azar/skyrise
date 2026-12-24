extends Prop
## A small lamp with a pull chain. Now and then a mirror shows it lit when it is
## not. Nothing explains that, and turning round shows it dark.

const SHADER := "shader_type spatial;
uniform vec4 tint : source_color;
uniform vec3 mirror_eye = vec3(0.0, -9999.0, 0.0);
uniform float here = 0.0;
uniform float there = 0.0;
void fragment() {
	float lit = distance(CAMERA_POSITION_WORLD, mirror_eye) < 0.01 ? there : here;
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.9;
	EMISSION = tint.rgb * vec3(1.0, 0.78, 0.5) * lit * (0.75 + 0.5 * (1.0 - UV.y));
}"

@export var lit := false
## How often a mirror gets it wrong, from 0 to 1.
@export var chance := 0.2

## True while the reflection disagrees.
var wrong := false

var _shade := ShaderMaterial.new()
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0.03, 0.03), Vector2(0.045, 0.08), Vector2(0.05, 0.12), Vector2(0.03, 0.18), Vector2(0.01, 0.2), Vector2(0.008, 0.26)], Vector3.ZERO, "#2f6f73 r0.2", self)
	_shade.shader = Shader.new()
	_shade.shader.code = SHADER
	_shade.set_shader_parameter(&"tint", Color("#e2d0a8"))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.115
	cone.height = 0.15
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _shade
	part(cone, Vector3(0, 0.33, 0))
	tube([Vector3(0.05, 0.27, 0.03), Vector3(0.05, 0.19, 0.03)], 0.0015, "#b08a45 r0.3 m1")
	_light = lamp(Vector3(0, 0.36, 0.06), Color("#ffcf94"), 1.0, 2.6)
	_handle = handle("", Vector3(0.24, 0.42, 0.24), Vector3(0, 0.21, 0), func(_player: Player) -> void:
		lit = not lit
		wrong = false
		sound("switch", Vector3(0, 0.25, 0), -10.0, 1.2)
		_show())
	var mirrors := TvMirrors.of(self)
	mirrors.chosen_changed.connect(func(mirror: TvMirror) -> void:
		wrong = mirror != null and not lit and randf() < chance
		_show())
	mirrors.looked.connect(func(_mirror: TvMirror, eye: Vector3) -> void:
		_shade.set_shader_parameter(&"mirror_eye", eye))
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	_light.visible = lit
	_handle.prompt = "Turn off the lamp" if lit else "Turn on the lamp"
	_shade.set_shader_parameter(&"here", 1.6 if lit else 0.0)
	_shade.set_shader_parameter(&"there", 1.6 if lit != wrong else 0.0)
