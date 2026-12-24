extends Prop
## A sodium lamp on a pole, and the moth that has found it.

const HEAD := Vector3(0, 4.9, 0.95)
const COLOR := Color("ff9a3c")

var _moths: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _time := 0.0
var _knock := 4.0


func _ready() -> void:
	RestStop.add_halo(self, HEAD, 3.0, Color(1.0, 0.45, 0.1, 0.5))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 2.6
	cone.height = 4.7
	cone.cap_top = false
	cone.cap_bottom = false
	cone.rings = 0
	cone.radial_segments = 40
	cone.material = RestStop.halo_material(true)
	var beam := part(cone, HEAD + Vector3(0, -2.45, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.set_instance_shader_parameter(&"tint", Color(1.0, 0.5, 0.16, 0.10))
	for i: int in 3:
		var moth := pivot(HEAD)
		for side: float in [-1.0, 1.0]:
			var wing := pivot(Vector3.ZERO, moth)
			var leaf := box(Vector3(0.034, 0.002, 0.026), Vector3(side * 0.018, 0, 0), "#e8dcc0 r0.9 g0.6", wing)
			leaf.visibility_range_end = 0.0
			leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_wings.append(wing)
		_moths.append(moth)
	loop("loop_reststop_canopy", HEAD, -24.0, 10.0).play()


func _process(delta: float) -> void:
	_time += delta
	for i: int in _moths.size():
		var t := _time * (1.4 + i * 0.37) + i * 9.0
		var out := 0.28 + 0.22 * sin(t * 0.7) + 0.12 * i
		var at := Vector3(cos(t * 2.1) * out, -0.14 - 0.16 * absf(sin(t * 1.3)) - 0.05 * i, sin(t * 1.7 + sin(t)) * out)
		_moths[i].rotation.y = atan2(at.x - _moths[i].position.x + HEAD.x, at.z - _moths[i].position.z + HEAD.z)
		_moths[i].position = HEAD + at
		var flap := sin(_time * 70.0 + i) * 0.9
		_wings[i * 2].rotation.z = -flap
		_wings[i * 2 + 1].rotation.z = flap
	_knock -= delta
	if _knock <= 0.0:
		_knock = randf_range(1.5, 7.0)
		sound("reststop_moth", HEAD, -14.0, randf_range(0.85, 1.2))
