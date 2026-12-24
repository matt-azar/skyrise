class_name CathedralOrganFittings
extends Prop
## What is screwed to the organ's console: a lamp over the book, and a mirror to see the church in, since an
## organist sits with their back to it. It stands at the same place as the console.

const WARM := Color("#ffd29a")

var is_on := true

var _light: OmniLight3D
var _shade: MeshInstance3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var brass := "#a8843f r0.32 m0.9"
	# The lamp: a long shade on a stem from the top of the case
	tube([Vector3(0.0, 1.47, -0.38), Vector3(0.0, 1.55, -0.375), Vector3(0.0, 1.605, -0.33), Vector3(0.0, 1.615, -0.22), Vector3(0.0, 1.60, -0.14)], 0.008, brass)
	cylinder(0.03, 0.012, Vector3(0.0, 1.476, -0.38), brass)
	var shade := pivot(Vector3(0.0, 1.578, -0.12))
	shade.rotation = Vector3(0.0, 0.0, PI / 2.0)
	cylinder(0.034, 0.34, Vector3.ZERO, "#24513c r0.25", shade)
	for side: float in [-1.0, 1.0]:
		cylinder(0.037, 0.012, Vector3(0, side * 0.17, 0), brass, shade)
	_shade = box(Vector3(0.31, 0.006, 0.036), Vector3(0.0, 1.546, -0.12), "#ffe2b4 g3")
	_light = lamp(Vector3(0.0, 1.50, 0.0), WARM, 0.55, 1.9)
	_switch = handle("", Vector3(0.42, 0.13, 0.13), Vector3(0.0, 1.585, -0.12), func(_by: Player) -> void: set_on(not is_on))
	# The mirror, turned a little down and inward
	tube([Vector3(-0.56, 1.47, -0.36), Vector3(-0.56, 1.60, -0.35), Vector3(-0.53, 1.66, -0.31)], 0.007, brass)
	cylinder(0.026, 0.012, Vector3(-0.56, 1.476, -0.36), brass)
	var mirror := pivot(Vector3(-0.50, 1.66, -0.29))
	mirror.rotation = Vector3(0.15, 0.185, 0.0)
	rounded(Vector3(0.33, 0.215, 0.016), 0.006, Vector3(0, 0, -0.009), "#33231a r0.5", mirror)
	rounded(Vector3(0.306, 0.191, 0.004), 0.0015, Vector3(0, 0, 0.0005), brass, mirror)
	var glass := QuadMesh.new()
	glass.size = Vector2(0.292, 0.177)
	var silver := ShaderMaterial.new()
	silver.shader = load("res://game/props/cathedral/organ_mirror.gdshader") as Shader
	silver.set_shader_parameter(&"nave", load("res://art/pictures/cathedral_organ/mirror.webp") as Texture2D)
	glass.material = silver
	part(glass, Vector3(0, 0, 0.0032), mirror)
	set_on(true, true)


func set_on(on: bool, silent := false) -> void:
	is_on = on
	_light.visible = on
	_shade.visible = on
	_switch.prompt = "Turn off the lamp" if on else "Turn on the lamp"
	if not silent:
		sound("cathedral_organ_lamp", Vector3(0, 1.58, -0.12), -8.0, 1.0 if on else 0.9)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	set_on(bool(state), true)
