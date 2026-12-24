class_name LibChildrenGlobe
extends Prop
## A globe with a lamp in it, for anyone who doesn't care for the dark.
## The origin is on the table.

const ROUND := 0.15
const AT := Vector3(0, 0.26, 0)

var is_lit := true

var _ball: Node3D
var _paint: StandardMaterial3D
var _lamp: OmniLight3D
var _switch: Interactable
var _spin := 0.0


func _ready() -> void:
	remember()
	lathe([Vector2(0.095, 0), Vector2(0.1, 0.012), Vector2(0.07, 0.028), Vector2(0.022, 0.04), Vector2(0.018, 0.085), Vector2(0.03, 0.095), Vector2(0, 0.098)], Vector3.ZERO, "lib_oak_loose")
	var arc: Array[Vector3] = []
	for i: int in 17:
		var a := deg_to_rad(-90.0 - 23.4 + 180.0 * i / 16.0)
		arc.append(AT + Vector3(cos(a), sin(a), 0) * (ROUND + 0.018))
	tube(arc, 0.005, "lib_brass_loose")
	var tilt := pivot(AT)
	tilt.rotation.z = deg_to_rad(-23.4)
	_ball = pivot(Vector3.ZERO, tilt)
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load("res://art/textures/penthouse_globe/color.jpg") as Texture2D
	_paint.roughness = 0.5
	_paint.emission_enabled = true
	_paint.emission_texture = _paint.albedo_texture
	_paint.emission = Color("ffca86")
	_paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_paint.emission_energy_multiplier = 1.0
	var mesh := SphereMesh.new()
	mesh.radius = ROUND
	mesh.height = ROUND * 2
	mesh.radial_segments = 40
	mesh.rings = 20
	mesh.material = _paint
	part(mesh, Vector3.ZERO, _ball)
	for y: float in [-1.0, 1.0]:
		cylinder(0.006, 0.03, Vector3(0, y * (ROUND + 0.012), 0), "lib_brass_loose", tilt)
	_lamp = lamp(AT + Vector3(0, 0.05, 0.12), Color("ffcf94"), 0.35, 1.9)
	handle("Spin the globe", Vector3(0.34, 0.32, 0.34), AT + Vector3(0, 0.03, 0), func(_p: Player) -> void:
		_spin = 5.0
		sound("lib_children_swell", AT, -14.0, 1.6))
	_switch = handle("Turn off the globe", Vector3(0.22, 0.1, 0.22), Vector3(0, 0.05, 0), func(_p: Player) -> void: light(not is_lit))
	box(Vector3(0.012, 0.016, 0.012), Vector3(0, 0.03, 0.082), "lib_brass_loose")


func light(on: bool, quietly := false) -> void:
	is_lit = on
	_lamp.visible = on
	_paint.emission_energy_multiplier = 1.0 if on else 0.0
	_switch.prompt = "Turn off the globe" if on else "Turn on the globe"
	if not quietly:
		sound("lib_children_click", Vector3.ZERO, -8.0)


func _process(delta: float) -> void:
	if _spin > 0.0:
		_spin = maxf(_spin - delta * 1.1, 0.0)
		_ball.rotation.y += _spin * delta


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	light(bool(state), true)
