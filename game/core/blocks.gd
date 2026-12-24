class_name Blocks
## Grey-box building helpers shared by the floor generator and code-built parts.

const MATERIAL_DIR := "res://art/materials/"


static var _paints: Dictionary[String, StandardMaterial3D] = {}


## A material from art/materials, or plain paint written as "#rrggbb" with any of
## r0.4 (roughness), m1 (metal), g2 (glow) and a0.5 (see-through) after it.
static func material(id: String) -> Material:
	return paint(id) if id.begins_with("#") else load(MATERIAL_DIR + id + ".tres") as Material


static func paint(id: String) -> StandardMaterial3D:
	if _paints.has(id):
		return _paints[id]
	var words := id.split(" ")
	var result := StandardMaterial3D.new()
	result.resource_name = id
	result.albedo_color = Color(words[0])
	result.roughness = 0.6
	for word: String in words.slice(1):
		var amount := word.substr(1).to_float()
		match word[0]:
			"r":
				result.roughness = amount
			"m":
				result.metallic = amount
			"g":
				result.emission_enabled = true
				result.emission = Color(words[0])
				result.emission_energy_multiplier = amount
			"a":
				result.albedo_color.a = amount
				result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	result.set_scene_unique_id("paint_" + id.md5_text().left(10))
	_paints[id] = result
	return result


static func box_mesh(size: Vector3, material_id: String) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.add_uv2 = true # Lightmap baking needs a second UV set.
	mesh.material = material(material_id)
	return mesh


## An upright cylinder that fits inside [param size].
static func cylinder_mesh(size: Vector3, material_id: String) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = size.x / 2.0
	mesh.bottom_radius = size.x / 2.0
	mesh.height = size.y
	mesh.radial_segments = 32
	mesh.rings = 0
	mesh.add_uv2 = true
	mesh.material = material(material_id)
	return mesh


## A box with rounded edges, for furniture. Its second UV set gives each face
## its own patch, so it can take a lightmap.
static func rounded_mesh(size: Vector3, radius: float, material_id: String) -> ArrayMesh:
	const PAD := 0.02
	# Sides in the first row of the lightmap, top and bottom in the second.
	var sheet := Vector2(2.0 * (size.x + size.z) + 5.0 * PAD, size.y + size.z + 3.0 * PAD)
	var key := [&"rounded", size, radius]
	var arrays := Shapes.kept(key)
	if arrays.is_empty():
		arrays = _rounded_arrays(size, radius, sheet, PAD)
		Shapes.keep(key, arrays)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material(material_id))
	Shapes.know(mesh, arrays)
	var texel: float = ProjectSettings.get_setting("rendering/lightmapping/primitive_meshes/texel_size", 0.2)
	mesh.lightmap_size_hint = Vector2i((sheet / texel).ceil()).maxi(4)
	return mesh


static func _rounded_arrays(size: Vector3, radius: float, sheet: Vector2, pad: float) -> Array:
	const STEPS := 2
	var half := size / 2.0
	radius = minf(radius, size[size.min_axis_index()] * 0.499)
	var inner := half - Vector3.ONE * radius
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var patches := PackedVector2Array()
	var indices := PackedInt32Array()
	var row_ends: Array[float] = [pad, pad]
	for face: int in 6:
		var axis: int = [2, 2, 0, 0, 1, 1][face]
		var across: int = [0, 0, 2, 2, 0, 0][face]
		var up: int = [1, 1, 1, 1, 2, 2][face]
		var side := 1.0 if face % 2 == 0 else -1.0
		var row := 1 if axis == 1 else 0
		var corner := Vector2(row_ends[row], pad if row == 0 else size.y + 2.0 * pad)
		row_ends[row] += size[across] + pad
		var first := points.size()
		var count := 2 * STEPS + 2
		var rises := PackedFloat32Array()
		for j: int in count:
			rises.append(_rounded_step(j, STEPS, inner[up], radius))
		var on_box := Vector3.ZERO
		on_box[axis] = side * half[axis]
		for i: int in count:
			on_box[across] = _rounded_step(i, STEPS, inner[across], radius)
			for j: int in count:
				on_box[up] = rises[j]
				var core := on_box.clamp(-inner, inner)
				var normal := (on_box - core).normalized()
				points.append(core + normal * radius)
				normals.append(normal)
				patches.append((corner + Vector2(on_box[across] + half[across], on_box[up] + half[up])) / sheet)
		var tangent := Vector3.ZERO
		tangent[across] = 1.0
		var rise := Vector3.ZERO
		rise[up] = 1.0
		var flip := tangent.cross(rise)[axis] * side > 0.0
		for i: int in count - 1:
			for j: int in count - 1:
				var a := first + i * count + j
				var b := a + count
				# Godot's front faces wind clockwise.
				indices.append_array(PackedInt32Array([a, a + 1, b, b, a + 1, b + 1]) if flip
						else PackedInt32Array([a, b, a + 1, b, b + 1, a + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = patches
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## Grid lines across a rounded face: curved near both edges, flat between.
static func _rounded_step(i: int, steps: int, inner: float, radius: float) -> float:
	if i <= steps:
		return -inner - radius * tan(PI / 4.0 * (steps - i) / steps)
	return inner + radius * tan(PI / 4.0 * (i - steps - 1) / steps)


## Lights code-built parts from a baked floor's light probes. Without this they
## would get plain sky light, because they were not there for the bake.
static func light_from_probes(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Adds a visible box centred on [param at].
static func add_mesh(parent: Node, id: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


static func add_shape(body: CollisionObject3D, id: String, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.name = id
	node.shape = shape
	node.position = at
	body.add_child(node)


## Adds a box that is both visible and solid.
static func add_box(
		body: CollisionObject3D, id: String, size: Vector3, at: Vector3, material_id: String
) -> void:
	add_mesh(body, id, box_mesh(size, material_id), at)
	add_shape(body, id + "Shape", size, at)
