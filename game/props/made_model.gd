class_name MadeModel
## Takes one named thing out of a file made by tools/blender/clay.py, where a thing of
## several finishes is several nodes: `coat`, `coat__2` and so on.
##   MadeModel.add(self, "res://art/models/tap/tap.glb", "tap", spout)


static func add(parent: Node3D, path: String, thing: String, at := Vector3.ZERO, turn := Vector3.ZERO, size := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees = turn
	root.scale = Vector3.ONE * size
	var scene := (load(path) as PackedScene).instantiate()
	for child: Node in scene.get_children():
		var made := child as MeshInstance3D
		if made == null or String(made.name).get_slice("__", 0) != thing:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = made.mesh
		copy.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(copy)
	if root.get_child_count() == 0:
		push_error("%s has nothing called %s" % [path, thing])
	scene.free()
	parent.add_child(root)
	return root
