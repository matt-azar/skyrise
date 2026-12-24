class_name Office80Cord
extends MeshInstance3D
## A coiled telephone cord. `bend` moves its four guiding points.

const TURNS := 44
const STEPS := 9
const SIDES := 5
const COIL := 0.0048
const WIRE := 0.0015

static var _coil: ArrayMesh


static func add_to(parent: Node3D, color: String) -> Office80Cord:
	var cord := Office80Cord.new()
	cord.name = "Cord"
	if _coil == null:
		_coil = _make()
	cord.mesh = _coil
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/office80/office80_cord.gdshader") as Shader
	paint.set_shader_parameter(&"color", Color(color))
	cord.material_override = paint
	cord.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cord.custom_aabb = AABB(Vector3(-0.6, -0.1, -0.6), Vector3(1.2, 1.1, 1.2))
	cord.visibility_range_end = 9.0
	parent.add_child(cord)
	return cord


func bend(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var paint := material_override as ShaderMaterial
	paint.set_shader_parameter(&"a", a)
	paint.set_shader_parameter(&"b", b)
	paint.set_shader_parameter(&"c", c)
	paint.set_shader_parameter(&"d", d)


static func _make() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var along := PackedVector2Array()
	var order := PackedInt32Array()
	var count := TURNS * STEPS
	for i: int in count + 1:
		var angle := TAU * i / STEPS
		var out := Vector3(cos(angle), 0, sin(angle))
		for side: int in SIDES:
			var turn := TAU * side / SIDES
			var normal := out * cos(turn) + Vector3.UP * sin(turn)
			points.append(out * COIL + normal * WIRE)
			normals.append(normal)
			along.append(Vector2(0, float(i) / count))
			if i < count:
				var here := i * SIDES + side
				var next := i * SIDES + (side + 1) % SIDES
				order.append_array(PackedInt32Array([here, next, here + SIDES, next, next + SIDES, here + SIDES]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = along
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
