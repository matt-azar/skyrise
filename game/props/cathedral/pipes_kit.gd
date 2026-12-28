class_name CathedralPipesKit
## What the props of the organ's works share: the parts pipes are made of, and the wind.

const PARTS: Array[String] = ["res://art/models/cathedral_pipes/parts.glb", "res://art/models/cathedral_workshop/pipes.glb"]
const TOOLS := "res://art/models/cathedral_workshop/tools.glb"
const ENGINE := "res://art/models/cathedral_engine/engine.glb"
const WIND := &"cathedral_pipes_wind"


## The meshes in the model of parts, by name: "mouth", "tube", "wood", "wood_mouth", "stopper", "reed" and
## "pipe" are 1 m wide. "mouth", "tube" and "pipe" also come "_spotted". Most are made by
## tools/cathedral/workshop_models.py, which also makes whole pipes, such as "rack_flute" and "whistle".
static func meshes() -> Dictionary[String, Mesh]:
	var made: Dictionary[String, Mesh] = {}
	for path: String in PARTS:
		var scene := (load(path) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			made[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return made


## One of the workshop's tools, such as "planing_plane".
static func tool(name: String) -> Mesh:
	var scene := (load(TOOLS) as PackedScene).instantiate()
	var made := (scene.find_child(name, true, false) as MeshInstance3D).mesh
	scene.free()
	return made


## One of the parts of the engine room, such as "lever".
static func engine(name: String) -> Mesh:
	var scene := (load(ENGINE) as PackedScene).instantiate()
	var made := (scene.find_child(name, true, false) as MeshInstance3D).mesh
	scene.free()
	return made


## The wind, or null where there is none, such as in a test of one prop.
static func wind(node: Node) -> CathedralPipesWind:
	return node.get_tree().get_first_node_in_group(WIND) as CathedralPipesWind if node.is_inside_tree() else null


## Many of one mesh, drawn together.
static func many(parent: Node3D, mesh: Mesh, places: Array[Transform3D], reach := 18.0) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = mesh
	all.instance_count = places.size()
	for i: int in places.size():
		all.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = reach
	parent.add_child(node)
	return node


## The player, if they are within `reach` of a node on the same storey.
static func is_near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(node.global_position) < reach
