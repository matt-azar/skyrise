extends Prop
## The camcorder on its tripod. Its own little screen shows what it sees. The
## big set across the shop gets the same picture, in its own time.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const GROUP := &"mall_camcorder"

var pan := 0.0
var tilt := 0.0

var _head: Node3D
var _screen: StandardMaterial3D
var _station: PropStation
var _light: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_head = pivot(Vector3(0, 1.36, 0))
	rounded(Vector3(0.1, 0.12, 0.3), 0.02, Vector3(0, 0.08, 0), "#26282e r0.4", _head)
	rounded(Vector3(0.05, 0.05, 0.16), 0.012, Vector3(-0.055, 0.16, 0.06), "#1d1f24 r0.4", _head)
	cylinder(0.042, 0.09, Vector3(0, 0.09, -0.18), "#1d1f24 r0.3", _head).rotation.x = PI / 2.0
	cylinder(0.034, 0.012, Vector3(0, 0.09, -0.222), "#2a4a6a r0.05 m0.4", _head).rotation.x = PI / 2.0
	tube([Vector3(0, 0.14, -0.1), Vector3(0, 0.215, -0.08), Vector3(0, 0.215, 0.08), Vector3(0, 0.15, 0.1)], 0.012, "#3a3c44 r0.5", _head)
	box(Vector3(0.012, 0.08, 0.11), Vector3(0.075, 0.09, 0.03), "#26282e r0.4", _head)
	words("Memoray 8", 0.022, Vector3(0.0815, 0.05, 0.03), Color("d8d4c8"), "script", _head).rotation.y = PI / 2.0
	var glass := QuadMesh.new()
	glass.size = Vector2(0.1, 0.075)
	_screen = StandardMaterial3D.new()
	_screen.albedo_color = Color.BLACK
	_screen.emission_enabled = true
	_screen.emission_energy_multiplier = 1.0
	glass.material = _screen
	var flap := pivot(Vector3(0.06, 0.1, 0.12), _head)
	box(Vector3(0.11, 0.085, 0.01), Vector3(0.055, 0, -0.006), "#26282e r0.4", flap)
	part(glass, Vector3(0.055, 0, 0.0005), flap)
	_light = ball(0.007, Vector3(0.03, 0.15, -0.14), "#ff3030 g3", _head)
	box(Vector3(0.02, 0.02, 0.26), Vector3(0.06, -0.02, 0.16), "#3a3c44 r0.5", _head).rotation.x = 0.3
	Squash.parts(_head)
	_station = station("Aim the camcorder", "[A] [D]  Turn      [W] [S]  Tilt      [Esc]  Step back", Vector3(0.3, 0.4, 0.45), Vector3(0, 1.44, 0.05), Vector3(0.12, 1.6, 0.42), Vector3(0.1, 1.42, 0.1))
	aim()


func capture() -> Variant:
	return [pan, tilt]


func restore(state: Variant) -> void:
	pan = float(state[0])
	tilt = float(state[1])
	aim()


func aim() -> void:
	_head.rotation = Vector3(tilt, pan, 0)


func lens() -> Transform3D:
	return _head.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.09, -0.23))


func show_picture(picture: Texture2D) -> void:
	_screen.emission_texture = picture


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		pan = clampf(pan - stick.x * delta * 0.7, -0.9, 0.9)
		tilt = clampf(tilt - stick.y * delta * 0.4, -0.3, 0.3)
		aim()
