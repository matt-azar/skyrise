class_name B12Mover
extends MeshInstance3D
## A carved figure that can go from one pose to another, slowly, as stone would.
## tools/finale/b12_movers.py makes its poses, which all have the same points.

const FILE := "res://data/finale/b12_movers.json"

static var _made: Dictionary[String, ArrayMesh] = {}

## From 0, lying, to 1, risen.
var risen := 0.0:
	set(value):
		risen = clampf(value, 0.0, 1.0)
		_pose()

var _steps := 1


static func make(figure: String, material: Material) -> B12Mover:
	var mover := B12Mover.new()
	if not _made.has(figure):
		_made[figure] = _join(figure)
	mover.mesh = _made[figure]
	mover.material_override = material
	mover._steps = mover.mesh.get_blend_shape_count()
	mover._pose()
	return mover


static func _join(figure: String) -> ArrayMesh:
	var data: Dictionary = Building.read_json(FILE)[figure]
	var made := ArrayMesh.new()
	made.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses: Array[Array] = []
	for k: int in (data.points as Array).size():
		var pose: Array = [_vectors(data.points[k], 2, 10000.0), _vectors(data.normals[k], 1, 127.0), null]
		if k > 0:
			made.add_blend_shape("step_%d" % k)
		poses.append(pose)
	var surface: Array = []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = poses[0][0]
	surface[Mesh.ARRAY_NORMAL] = poses[0][1]
	var colors := PackedColorArray()
	for gray: int in Marshalls.base64_to_raw(data.gray as String):
		colors.append(Color8(gray, gray, gray))
	surface[Mesh.ARRAY_COLOR] = colors
	var corners := Marshalls.base64_to_raw(data.triangles as String)
	var index := PackedInt32Array()
	for i: int in range(0, corners.size(), 6): # Godot turns triangles the other way round.
		index.append_array([corners.decode_u16(i), corners.decode_u16(i + 4), corners.decode_u16(i + 2)])
	surface[Mesh.ARRAY_INDEX] = index
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface, poses.slice(1))
	made.custom_aabb = AABB(Vector3(-1.4, -0.3, -1.4), Vector3(2.8, 1.8, 2.8))
	return made


static func _vectors(code: String, bytes: int, scale_: float) -> PackedVector3Array:
	var raw := Marshalls.base64_to_raw(code)
	var made := PackedVector3Array()
	for i: int in range(0, raw.size(), bytes * 3):
		if bytes == 2:
			made.append(Vector3(raw.decode_s16(i), raw.decode_s16(i + 2), raw.decode_s16(i + 4)) / scale_)
		else:
			made.append(Vector3(raw.decode_s8(i), raw.decode_s8(i + 1), raw.decode_s8(i + 2)) / scale_)
	return made


func _pose() -> void:
	var at := risen * _steps
	for k: int in _steps:
		set_blend_shape_value(k, clampf(1.0 - absf(at - (k + 1)), 0.0, 1.0))
