@tool
extends EditorPlugin
## Bakes one floor's lightmap without a person, for scripts/bake.
##
## Godot only offers baking as an editor button, so this opens the floor in the
## editor, presses that button, saves and quits. It does nothing unless the
## editor was started with --bake=FLOOR.
##
## The result goes in floors/<id>/lit.tscn, beside the floor and never in it.


func _enter_tree() -> void:
	var id := Args.value("bake")
	if not id.is_empty():
		_run.call_deferred(id)


func _run(id: String) -> void:
	var error := await _bake(id)
	if error.is_empty():
		print("baked ", id)
	else:
		printerr("bake: ", error)
	get_tree().quit(0 if error.is_empty() else 1)


func _bake(id: String) -> String:
	while EditorInterface.get_resource_filesystem().is_scanning():
		await get_tree().process_frame
	var folder := "res://floors/%s/" % id
	if not ResourceLoader.exists(folder + "floor.tscn"):
		return "no floor called " + id
	_prepare(id, folder)
	EditorInterface.get_resource_filesystem().update_file(folder + "lit.tscn")
	# The editor ignores requests to open a scene while it is still starting.
	var root: Node = null
	var calm := 0
	for attempt: int in 40:
		if calm == 0:
			EditorInterface.open_scene_from_path(folder + "lit.tscn")
		await get_tree().create_timer(1.0).timeout
		root = EditorInterface.get_edited_scene_root()
		# What was open last time can come to the front late, and would then be
		# baked in place of this floor.
		calm = calm + 1 if root != null and root.scene_file_path == folder + "lit.tscn" else 0
		if calm >= 4:
			break
	if root == null or root.scene_file_path != folder + "lit.tscn":
		return "could not open lit.tscn"
	var lightmap := root.get_node(^"Lightmap") as LightmapGI
	EditorInterface.set_main_screen_editor("3D")
	EditorInterface.edit_node(lightmap)
	await get_tree().create_timer(1.0).timeout
	var button := _find_button(EditorInterface.get_base_control())
	if button == null:
		return "Godot's Bake Lightmaps button was not found"
	var started := Time.get_ticks_msec()
	var data: LightmapGIData = null
	# A floor's first bake can end before Godot has imported the new picture.
	for attempt: int in 2:
		if EditorInterface.get_edited_scene_root() != root:
			return "the editor went to another scene"
		button.pressed.emit() # Returns when the bake is done.
		await get_tree().process_frame
		data = lightmap.light_data
		if data != null and data.get_user_count() > 0:
			break
	if data == null or data.get_user_count() == 0:
		return "the bake made no lightmap"
	print("%d surfaces in %.1f s" % [data.get_user_count(), (Time.get_ticks_msec() - started) / 1000.0])
	if EditorInterface.save_scene() != OK:
		return "could not save lit.tscn"
	_drop_noise(folder + "light.exr")
	return ""


## Rounds away the last bits of the light. They are noise nobody can see, and they
## make up a third of a file that is kept in the repository for good.
static func _drop_noise(path: String) -> void:
	var image := Image.load_from_file(path)
	if image == null or image.get_format() not in [Image.FORMAT_RGBH, Image.FORMAT_RGBAH]:
		return
	var bytes := image.get_data()
	var size := bytes.size()
	bytes.resize(ceili(size / 8.0) * 8)
	var words := bytes.to_int64_array()
	for i: int in words.size():
		words[i] &= ~0x0007000700070007
	bytes = words.to_byte_array()
	bytes.resize(size)
	Image.create_from_data(image.get_width(), image.get_height(), false, image.get_format(), bytes).save_exr(path)


## Starts from an empty lightmap that already has a path, or Godot would ask.
func _prepare(id: String, folder: String) -> void:
	var data_path := folder + "light.lmbake"
	ResourceSaver.save(LightmapGIData.new(), data_path)
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	root.set_meta(&"bake_key", Building.bake_key(id))
	var floor_scene := (load(folder + "floor.tscn") as PackedScene) \
			.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	floor_scene.name = "Floor"
	root.add_child(floor_scene)
	floor_scene.owner = root
	var lightmap := LightmapGI.new()
	lightmap.name = "Lightmap"
	lightmap.quality = LightmapGI.BAKE_QUALITY_LOW if Args.has("draft") else LightmapGI.BAKE_QUALITY_HIGH
	# Less detail makes a smaller file and a quicker bake, for a floor of many storeys.
	lightmap.texel_scale = Building.read_json("res://data/floors/%s.json" % id).get("light_detail", 1.0)
	lightmap.light_data = ResourceLoader.load(data_path, "", ResourceLoader.CACHE_MODE_REPLACE)
	root.add_child(lightmap)
	lightmap.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	ResourceSaver.save(scene, folder + "lit.tscn")


func _find_button(node: Node) -> Button:
	if node is Button and (node as Button).text == "Bake Lightmaps":
		return node
	for child: Node in node.get_children(true):
		var found := _find_button(child)
		if found != null:
			return found
	return null
