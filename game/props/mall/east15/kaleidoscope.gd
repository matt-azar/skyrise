extends Prop
## A big brass kaleidoscope on a post. Turn it and the glass tumbles.

const Kit := preload("res://game/props/mall/east15/kit.gd")

var _station: PropStation
var _paint := ShaderMaterial.new()
var _turn := 0.0
var _slip := 0.0
var _speed := 0.0
var _heard := 0.0
var _tube: Node3D


func _ready() -> void:
	Kit.gather(self)
	_tube = pivot(Vector3(0, 1.36, 0))
	_tube.rotation.x = -0.1
	var brass := "#c79a4a r0.3 m0.8"
	for piece: Array in [[0.115, 0.36, 0.0], [0.13, 0.05, -0.2], [0.13, 0.03, 0.17]]:
		var ring_part := cylinder(piece[0], piece[1], Vector3(0, 0, piece[2]), brass if piece[0] > 0.12 else "#4a2246 r0.4", _tube)
		ring_part.rotation.x = PI / 2.0
	var lens := cylinder(0.05, 0.012, Vector3(0, 0, 0.19), "#141216 r0.05", _tube)
	lens.rotation.x = PI / 2.0
	_paint.shader = load("res://game/props/mall/east15/kaleidoscope.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.6
	quad.material = _paint
	part(quad, Vector3(0, 0, 0.215), _tube).visible = false
	_station = station("Look through it", "[A] [D]  Turn", Vector3(0.3, 0.3, 0.3), Vector3(0, 1.38, 0.1), Vector3(0, 1.42, 0.46), Vector3(0, 1.375, 0.1))
	_station.field_of_view = 33.0
	# The picture hangs just outside the eyepiece, and only for whoever looks in.
	_station.began.connect(func() -> void:
		await get_tree().create_timer(0.36, false).timeout
		(_tube.get_child(4) as Node3D).visible = _station.in_use())
	_station.finished.connect(func() -> void: (_tube.get_child(4) as Node3D).visible = false)


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_speed = lerpf(_speed, _station.stick().x * 1.1, 1.0 - exp(-4.0 * delta))
	_turn += _speed * delta
	_slip += absf(_speed) * delta * 1.6 + delta * 0.05
	_paint.set_shader_parameter("turn", _turn)
	_paint.set_shader_parameter("slip", _slip)
	_heard += absf(_speed) * delta
	if _heard > 0.55:
		_heard = 0.0
		sound("mall_toys_glass", Vector3(0, 1.4, 0), -16.0, randf_range(0.9, 1.15))
