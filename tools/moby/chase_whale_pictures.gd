extends Node3D
## Pictures of the whale alone: run chase_pictures.sh whale. Only for making him.


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("7f98a8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fb0c8")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	add_child(sun)
	var whale := MobyChaseWhale.make()
	add_child(whale)
	var camera := Camera3D.new()
	add_child(camera)
	var out := OS.get_environment("OUT")
	# name, eye, look at, field, [beat, size, arch, bend, jaw]
	for shot: Array in [
		["side", Vector3(-26, 3, 2), Vector3(0, 0, 2), 45.0, [1.0, 0.6, 0.0, 0.0, 0.05]],
		["front", Vector3(-9, 2.5, -20), Vector3(0, 0, -4), 50.0, [0.0, 0.3, 0.0, 0.0, 0.5]],
		["top", Vector3(4, 26, 6), Vector3(0, 0, 2), 52.0, [0.0, 0.3, 0.0, 0.01, 0.02]],
		["head", Vector3(-6.5, 0.2, -8), Vector3(0, -0.4, -6.5), 65.0, [0.0, 0.3, 0.0, 0.0, 0.15]],
		["eye", Vector3(-4.0, -0.7, -3.8), Vector3(-1.5, -1.0, -3.2), 40.0, [0.0, 0.3, 0.0, 0.0, 0.05]],
		["hump", Vector3(-7, 4.6, 9), Vector3(0, 2.6, 4), 55.0, [0.0, 0.4, 0.0, 0.0, 0.05]],
		["arch", Vector3(-28, 6, 6), Vector3(0, -3, 3), 50.0, [2.0, 0.3, 0.075, 0.0, 0.0]],
		["under", Vector3(-3.5, -5.5, -14), Vector3(0, -1.4, -6), 60.0, [0.0, 0.3, 0.0, 0.0, 0.9]],
	]:
		if OS.has_environment("ONLY") and not String(shot[0]) in OS.get_environment("ONLY").split(","):
			continue
		camera.fov = shot[3]
		camera.look_at_from_position(shot[1], shot[2])
		whale.beat = shot[4][0]
		whale.beat_size = shot[4][1]
		whale.arch = shot[4][2]
		whale.bend = shot[4][3]
		whale.jaw = shot[4][4]
		for i: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
	get_tree().quit()
