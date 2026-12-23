class_name MuseumStores
## Small things found on the shelves of the museum's stores: boxes, jars, eggs
## and tags. `Batch` draws many of them as one mesh.

const EGG_COLORS: Array[String] = ["#cfd9cc r0.5", "#b9c9c4 r0.5", "#ddd0b4 r0.5", "#c8a987 r0.5", "#e6e2d6 r0.5"]


## Collects meshes and makes one node of them, with a surface for each material.
class Batch:
	var _tools: Dictionary[String, SurfaceTool] = {}

	func add(mesh: Mesh, at: Transform3D, material: String) -> void:
		if not _tools.has(material):
			_tools[material] = SurfaceTool.new()
			_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[material].set_material(Blocks.material(material))
		var arrays := mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_tools[material].append_from(plain, 0, at)

	func box(size: Vector3, at: Vector3, material: String, turn := 0.0) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		add(mesh, Transform3D(Basis(Vector3.UP, turn), at), material)

	func done(parent: Node3D) -> MeshInstance3D:
		var mesh := ArrayMesh.new()
		for material: String in _tools:
			_tools[material].commit(mesh)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)
		return node


## An archive box with a paper label toward +Z of `turn`.
static func archive_box(batch: Batch, size: Vector3, at: Vector3, color: String, turn := 0.0) -> void:
	var facing := Basis(Vector3.UP, turn)
	batch.box(size, at + Vector3.UP * size.y / 2.0, color, turn)
	batch.box(Vector3(size.x + 0.008, size.y * 0.25, size.z + 0.008), at + Vector3.UP * size.y * 0.88, color, turn)
	batch.box(Vector3(minf(size.x * 0.5, 0.09), size.y * 0.26, 0.002),
			at + facing * Vector3(0, size.y * 0.45, size.z / 2.0 + 0.002), "#e9e0c8 r0.8", turn)


## A lidded jar of cloudy spirit with something pale curled inside.
static func jar(batch: Batch, radius: float, height: float, at: Vector3, random: RandomNumberGenerator) -> void:
	var here := Transform3D(Basis.IDENTITY, at)
	var glass := PackedVector2Array([Vector2(0, 0), Vector2(radius, 0), Vector2(radius, height * 0.84),
			Vector2(radius * 0.86, height * 0.9), Vector2(radius * 0.86, height * 0.93)])
	batch.add(Shapes.lathe(glass, null, 14), here, "#b9c08e r0.05 a0.34")
	var lid := PackedVector2Array([Vector2(radius * 0.95, height * 0.92), Vector2(radius * 0.95, height * 0.985),
			Vector2(radius * 0.4, height), Vector2(0, height)])
	batch.add(Shapes.lathe(lid, null, 14), here, "#2a2622 r0.4")
	var spine := PackedVector3Array()
	var loops := random.randf_range(0.5, 1.3)
	for i: int in 13:
		var part := i / 12.0
		var angle := part * TAU * loops
		spine.append(Vector3(cos(angle) * radius * 0.45, height * (0.12 + 0.6 * part), sin(angle) * radius * 0.45))
	batch.add(Shapes.tube(spine, radius * random.randf_range(0.14, 0.24), null, 6), here, "#ded3bd r0.6")
	batch.box(Vector3(radius * 1.0, height * 0.2, 0.002), at + Vector3(0, height * 0.32, radius + 0.001), "#e9e0c8 r0.8")


static func model(id: String, parent: Node3D, at: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var node := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	parent.add_child(node)
	Blocks.light_from_probes(node)
	return node


## A few eggs on cotton, in one tray.
static func eggs(parent: Node3D, count: Vector2i, spacing: Vector2, length: float) -> void:
	var batch := Batch.new()
	var random := RandomNumberGenerator.new()
	random.seed = count.x * 31 + count.y
	batch.box(Vector3(count.x * spacing.x, 0.014, count.y * spacing.y), Vector3(0, 0.007, 0), "#eeeae0 r0.95")
	for x: int in count.x:
		var size := length * random.randf_range(0.7, 1.1)
		var mesh := Shapes.sphere(Vector3(size * 0.74, size * 0.74, size), null, 12)
		var color := EGG_COLORS[x % EGG_COLORS.size()]
		for y: int in count.y:
			var at := Vector3((x - (count.x - 1) / 2.0) * spacing.x, 0.01 + size * 0.36, (y - (count.y - 1) / 2.0) * spacing.y)
			batch.add(mesh, Transform3D(Basis(Vector3.UP, random.randf_range(-0.5, 0.5)), at), color)
	batch.done(parent)
