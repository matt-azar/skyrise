extends SceneTree
## Pictures models by themselves, from the front and from behind, without starting the
## game. Use through scripts/gallery --models.


func _initialize() -> void:
	_run()


func _run() -> void:
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.near = 0.005
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.42, 0.45, 0.5)
	var sky := Sky.new() # Only for metal to reflect.
	sky.sky_material = ProceduralSkyMaterial.new()
	plain.sky = sky
	plain.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	plain.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	plain.ambient_light_color = Color.WHITE
	plain.ambient_light_energy = 0.55
	plain.tonemap_mode = Environment.TONE_MAPPER_AGX
	camera.environment = plain
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.4
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	camera.add_child(sun)
	root.add_child(camera)
	await process_frame
	camera.make_current()
	var out := Args.value("out")
	for path: String in Args.value("models").split(","):
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var model := scene.instantiate() as Node3D
		root.add_child(model)
		var box := AABB()
		var triangles := 0
		for part: Node in model.find_children("*", "MeshInstance3D", true, false):
			var shape := part as MeshInstance3D
			var around := shape.global_transform * shape.get_aabb()
			box = box.merge(around) if box.size.length() > 0.0 else around
			for surface: int in shape.mesh.get_surface_count():
				triangles += (shape.mesh as ArrayMesh).surface_get_array_index_len(surface) / 3
		var middle := box.get_center()
		var reach := box.size.length() * 0.5 / sin(deg_to_rad(15.0))
		for side: int in 2:
			camera.look_at_from_position(middle + (Vector3(0.55, 0.42, 1.0) if side == 0 else Vector3(-0.8, 0.25, -0.8)).normalized() * reach, middle)
			for i: int in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, path.get_file().get_basename(), side + 1])
		print("model %s %.3f wide %.3f high %.3f deep, %d triangles" % [path, box.size.x, box.size.y, box.size.z, triangles])
		model.free()
	quit()
