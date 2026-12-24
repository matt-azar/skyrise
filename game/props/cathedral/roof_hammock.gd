class_name CathedralRoofHammock
extends Prop
## Tolliver's hammock, slung along X. Lie in it and it swings a little under the rafters.

const LONG := 2.5
const HIGH := 1.45
const SAG := 0.72

var _swing: Node3D
var _station: PropStation
var _time := 0.0
var _push := 0.0
var _creak: AudioStreamPlayer3D


func _ready() -> void:
	_swing = pivot(Vector3(0, HIGH, 0))
	var rows := 13
	var across := 7
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var at := func(i: int, j: int) -> Vector3:
		var t := i / float(rows - 1) * 2.0 - 1.0
		var s := j / float(across - 1) * 2.0 - 1.0
		var wide := 0.42 * pow(1.0 - t * t, 0.35) + 0.02
		return Vector3(t * LONG * 0.42, -SAG * (1.0 - t * t) - 0.08 * absf(t) + 0.22 * s * s * (1.0 - t * t), s * wide)
	for i: int in rows - 1:
		for j: int in across - 1:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i + 1, j)
			var c: Vector3 = at.call(i + 1, j + 1)
			var d: Vector3 = at.call(i, j + 1)
			var up := (d - a).cross(b - a).normalized()
			points.append_array([a, b, c, a, c, d])
			for k: int in 6:
				normals.append(up)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	var cloth := ArrayMesh.new()
	cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	var look := (Blocks.material("#b9ab8b r0.95") as StandardMaterial3D).duplicate() as StandardMaterial3D
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.surface_set_material(0, look)
	part(cloth, Vector3.ZERO, _swing)
	var bits := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		for j: int in 5:
			var s := j / 2.0 - 1.0
			bits.tube([Vector3(side * LONG * 0.42, -0.08, s * 0.03), Vector3(side * LONG * 0.5, 0.0, 0)], 0.004, CathedralRoof.ROPE, 4)
		bits.tube([Vector3(side * LONG * 0.5, 0, 0), Vector3(side * LONG * 0.56, 0.02, 0)], 0.012, CathedralRoof.ROPE, 6)
	bits.rounded(Vector3(0.24, 0.1, 0.42), 0.045, Vector3(-0.72, -0.34, 0), "cathedral_cobalt_loose", Vector3(0, 0, -24))
	bits.rounded(Vector3(0.8, 0.03, 0.5), 0.012, Vector3(0.35, -0.6, 0), "#7d1d2a r0.95", Vector3(0, 0, 10))
	part(bits.build(), Vector3.ZERO, _swing)
	_creak = loop("loop_cathedral_roof_hammock", Vector3(0, HIGH, 0), -14.0, 8.0)
	_station = station("Lie in the hammock", "[A] [D]  Swing      [Esc]  Get up", Vector3(1.9, 0.6, 0.8), Vector3(0, HIGH - 0.5, 0), Vector3(-0.7, 1.24, 0), Vector3(0.5, 2.3, 0.0))
	_station.field_of_view = 80.0
	_station.began.connect(func() -> void:
		_push = 0.09
		_creak.play()
		set_process(true)
		Captions.say(self, "Below you, the vault. Below that, everything.", 4.0))
	_station.finished.connect(func() -> void: _creak.stop())
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_push = clampf(move_toward(_push, 0.02 if _station.in_use() else 0.0, delta * 0.012) + absf(_station.stick().x) * delta * 0.06, 0.0, 0.24)
	_swing.rotation.x = sin(_time * 2.1) * _push
	if _station.in_use():
		var lying := Transform3D(Basis.looking_at(Vector3(1.0, 0.85, 0.0).normalized(), Vector3.UP), Vector3(-0.7, -0.2, 0))
		_station.aim(global_transform * _swing.transform * lying)
	elif _push <= 0.0:
		set_process(false)
