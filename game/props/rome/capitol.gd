class_name RomeCapitol
## What the Capitol's props share: its daggers, cloth, papers and the book of portents.

const ART := "res://art/textures/rome_capitol/"
const SEEN := "capitol_portents" # In Rome's memory: which portents the player has met.
const TODAY := "capitol_today" # {"answers": ["grant", ...], "done": bool}
const NIGHTS := "capitol_nights" # One of those for every finished session.
const STEEL := "#a9a79f r0.32 m0.9"
const BRONZE := "#7a5a30 r0.42 m0.85"
const GOLD := "#b8923f r0.35 m0.9"


## Another prop of this room by its node name, such as "CapitolMantle", or null.
static func other(from: Node, id: String) -> Node:
	return from.get_parent().get_node_or_null(NodePath(id)) if from.get_parent() != null else null


## Lets something be used, or takes it out of the way: a thing that is only disabled would
## still hide what is behind it.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## Several meshes as one, with a surface for each material. Each is [mesh, where it goes].
static func joined(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for part: Array in parts:
		var mesh: Mesh = part[0]
		var material := mesh.surface_get_material(0)
		if mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] == null:
			# Shapes come without an index, and mixed with others they would be left out.
			var indexed := SurfaceTool.new()
			indexed.create_from(mesh, 0)
			indexed.index()
			mesh = indexed.commit()
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
		tools[material].append_from(Shapes.loose(mesh), 0, part[1])
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].set_material(material)
		tools[material].commit(made)
	return made


## A dagger with its guard at the origin and its blade hanging down.
static func dagger() -> ArrayMesh:
	var blade := PackedVector2Array([Vector2(-0.02, 0), Vector2(-0.024, -0.05), Vector2(-0.018, -0.1), Vector2(-0.021, -0.15), Vector2(0, -0.225),
			Vector2(0.021, -0.15), Vector2(0.018, -0.1), Vector2(0.024, -0.05), Vector2(0.02, 0)])
	var grip := PackedVector2Array([Vector2(0.008, 0), Vector2(0.013, 0.02), Vector2(0.009, 0.045), Vector2(0.013, 0.07), Vector2(0.009, 0.09)])
	var brass := Blocks.material(GOLD)
	return joined([
		[Shapes.prism(blade, 0.004, Blocks.material(STEEL)), Transform3D.IDENTITY],
		[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.17, 0)]), 0.0035, Blocks.material(STEEL), 5), Transform3D.IDENTITY],
		[Blocks.rounded_mesh(Vector3(0.066, 0.016, 0.02), 0.006, GOLD), Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0))],
		[Shapes.lathe(grip, Blocks.material("#2c1d14 r0.6"), 10), Transform3D(Basis.IDENTITY, Vector3(0, 0.012, 0))],
		[Shapes.sphere(Vector3(0.04, 0.026, 0.022), brass, 10), Transform3D(Basis.IDENTITY, Vector3(0, 0.112, 0))],
	])


static func daggers(places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = dagger()
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func held_dagger() -> Held:
	var held := Held.new(&"rome_dagger", "Dagger", Vector3(0.07, 0.03, 0.34))
	var mesh := MeshInstance3D.new()
	mesh.mesh = dagger()
	mesh.rotation_degrees = Vector3(90, 0, 0)
	mesh.position = Vector3(0, 0.012, 0)
	held.add_child(mesh)
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(38), deg_to_rad(24), 0)), Vector3(0.2, -0.2, -0.42))
	return held


## One of the cloth models from tools/rome/capitol_cloth.py, as a mesh.
static func cloth(id: String) -> Mesh:
	var scene := (load("res://art/models/rome_capitol_%s/rome_capitol_%s.glb" % [id, id]) as PackedScene).instantiate()
	var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	return dyed(mesh)


## The colors of the draped cloth are in its points, which the importer doesn't use.
static func dyed(from: Mesh, tint := Color.WHITE) -> Mesh:
	var mesh := from.duplicate() as Mesh
	var wool := StandardMaterial3D.new()
	wool.vertex_color_use_as_albedo = true
	wool.albedo_color = tint
	wool.roughness = 0.9
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, wool)
	return mesh


## Marks a portent as met. The first time, Casca says his piece about it.
static func saw(from: Node3D, id: String, voice: Voice = null) -> void:
	var rome := Rome.of(from)
	if rome == null:
		return
	var met: Dictionary = rome.memory.get_or_add(SEEN, {})
	var first := not met.has(id)
	met[id] = true
	if first:
		rome.tell(&"portent", {"id": id})
	if voice != null and not voice.is_speaking():
		voice.speak("rome_capitol_night/" + id)


static func seen(from: Node) -> Dictionary:
	var rome := Rome.of(from)
	return rome.memory.get(SEEN, {}) if rome != null else {}
