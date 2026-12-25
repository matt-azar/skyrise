class_name Sculpted
## Models from tools/assets/soft_toys.py and the scripts beside it. One file holds many
## things, each a node with one mesh. Its points carry color, roughness and metal, so
## everything sculpted shares one material, and a MultiMesh can tint its copies.

static var _files: Dictionary[String, Dictionary] = {}
static var _paint: ShaderMaterial


static func material() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://game/core/sculpted.gdshader")
	return _paint


## One thing, such as mesh("pier_toys", "rabbit"). Every caller gets the same mesh, so don't change it.
static func mesh(file: String, id: String) -> Mesh:
	if not _files.has(file):
		var found := {}
		var scene := (load("res://art/models/%s/%s.glb" % [file, file]) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			var made := (node as MeshInstance3D).mesh
			made.surface_set_material(0, material())
			found[String(node.name)] = made
		scene.free()
		_files[file] = found
	return _files[file][id]


## One thing in an ordinary material, for joining many of them into one mesh.
static func loose(file: String, id: String, finish: StandardMaterial3D) -> ArrayMesh:
	var arrays := Shapes.arrays_of(mesh(file, id))
	arrays[Mesh.ARRAY_TEX_UV] = null
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, finish)
	return made


## Many copies, drawn at once.
static func crowd(file: String, id: String, places: Array[Transform3D], tints: Array[Color] = []) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_colors = not tints.is_empty()
	made.multimesh.mesh = mesh(file, id)
	made.multimesh.instance_count = places.size()
	for i: int in places.size():
		made.multimesh.set_instance_transform(i, places[i])
		if not tints.is_empty():
			made.multimesh.set_instance_color(i, tints[i].srgb_to_linear())
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return made
