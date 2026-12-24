@tool
extends EditorScenePostImport
## Turns on the colors painted into a model's points. Godot leaves them off for
## the first surface of every glTF mesh.


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for i: int in mesh.get_surface_count():
			(mesh.surface_get_material(i) as StandardMaterial3D).vertex_color_use_as_albedo = true
	return scene
