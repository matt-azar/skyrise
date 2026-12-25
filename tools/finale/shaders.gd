extends SceneTree
## Compiles every shader of the finale and names those that don't, because a broken one only shows as a flat shape.
## Needs a display, unlike the tests:
##
##     xvfb-run -a godot --path . --script res://tools/finale/shaders.gd

const FOLDERS: Array[String] = ["res://game/finale", "res://game/props/finale"]


func _init() -> void:
	var count := 0
	for folder: String in FOLDERS:
		count += _look(folder)
	print("%d shaders read" % count)
	quit()


func _look(folder: String) -> int:
	var count := 0
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gdshader"):
			count += 1
			print("reading %s" % file) # Errors come after the name.
			var material := ShaderMaterial.new()
			material.shader = load(folder.path_join(file))
			RenderingServer.material_get_param(material.get_rid(), &"none")
	for inner: String in DirAccess.get_directories_at(folder):
		count += _look(folder.path_join(inner))
	return count
