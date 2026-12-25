class_name CathedralTransept
## What the transept's scripts share: models, painted pictures, and who is near.

const MODELS := "res://art/models/cathedral/"
const PICTURES := "res://art/pictures/cathedral_transept/"
const GILT := "cathedral_transept_gilt"
const BRASS := "cathedral_transept_brass"
const OAK := "cathedral_oak_loose"
const IRON := "#25272a r0.55 m0.7"
const FLAME := "#ffc477 g3"
const WAX := "#e8dcbd r0.55"

static var _meshes: Dictionary[String, Mesh] = {}
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/cathedral/transept.json")
	return _data


## One part of a model from tools/cathedral/transept_models.py.
static func model(file: String, part: String) -> Mesh:
	if not _meshes.has(file + "/" + part):
		var scene := (load(MODELS + "transept_%s.glb" % file) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[file + "/" + String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[file + "/" + part]


static func picture(id: String, glow := 0.0, roughness := 0.7) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PICTURES + id + ".jpg") as Texture2D
	paint.roughness = roughness
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow > 0.0: # Keeps small print readable in the dusk.
		paint.emission_enabled = true
		paint.emission_texture = paint.albedo_texture
		paint.emission_energy_multiplier = glow
	return paint


static func sheet(size: Vector2, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	return quad


## A flat disc facing +Z, with a square picture laid over it.
static func disc(radius: float, material: Material, sides := 64) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i: int in sides:
		for angle: float in [-1.0, TAU * (i + 1) / sides, TAU * i / sides]: # Clockwise from the front
			var at := Vector2.ZERO if angle < 0.0 else Vector2(cos(angle), sin(angle))
			points.append(Vector3(at.x, at.y, 0) * radius)
			normals.append(Vector3.BACK)
			uvs.append(Vector2(0.5 + at.x / 2.0, 0.5 - at.y / 2.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


## Many of one mesh, all hidden until they are given a place.
static func many(mesh: Mesh, count: int, parent: Node3D) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = mesh
	made.instance_count = count
	for i: int in count:
		made.set_instance_transform(i, gone())
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = made
	holder.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(holder)
	return made


static func gone() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, 0.02, 0))


static func is_near(prop: Node3D, reach: float) -> bool:
	if not prop.is_inside_tree():
		return false
	var player := prop.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(prop.global_position) < reach


## Calls `tell` with true when the player comes within `reach`, and with false when they go.
static func watch(prop: Node3D, reach: float, tell: Callable) -> void:
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	prop.add_child(timer)
	var was := [false]
	timer.timeout.connect(func() -> void:
		var now := is_near(prop, reach)
		if now != was[0]:
			was[0] = now
			tell.call(now))


## An outline with teeth, for a wheel of the clock.
static func wheel(radius: float, teeth: int, deep: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in teeth:
		for q: Array in [[0.0, 0.0], [0.18, 1.0], [0.42, 1.0], [0.6, 0.0]]:
			var angle: float = TAU * (i + float(q[0])) / teeth
			points.append(Vector2(cos(angle), sin(angle)) * (radius + deep * float(q[1])))
	return points
