class_name InfernoParts
## What the scripts of the new Inferno share: meshes out of a file, and whether the player is near a level.


## The meshes of a model file by their names.
static func of(path: String) -> Dictionary[String, Mesh]:
	var found: Dictionary[String, Mesh] = {}
	var scene := (load(path) as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		found[String(node.name)] = (node as MeshInstance3D).mesh
	scene.free()
	return found


## Whether the player is on a level or within some levels of it, from where the shaft shows it.
static func is_near(node: Node, level: int, within := 2) -> bool:
	var floors := FloorManager.containing(node)
	return floors == null or absi(floors.level - level) <= within
