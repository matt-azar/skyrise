extends Node3D
## Pictures of moments of the chase: chase_pictures.sh hunt [1_beside_18,2_ride_9].
## A name is the day, the beat and the seconds into it, and "_r40" or "_u20" after that looks
## 40 degrees to the right or 20 up. LONG=1 instead plays all days and prints the beats.


func _ready() -> void:
	var world := MobyChaseWorld.new()
	add_child(world)
	var env := WorldEnvironment.new()
	env.environment = world.environment
	add_child(env)
	var hunt := MobyChaseHunt.new(world)
	world.add_child(hunt)
	var camera := Camera3D.new()
	camera.far = 6000
	camera.near = 0.04
	camera.fov = 75
	hunt.mount.add_child(camera)
	hunt.hinted.connect(func(text: String) -> void: print("    ", text))
	hunt.pilot = true
	if OS.has_environment("LONG"):
		for day: int in [1, 2, 3]:
			hunt.muted = true
			hunt.start(day)
			var was := &""
			var spent := 0.0
			while hunt.day == day and hunt.beat != &"night" and spent < 420.0:
				if hunt.beat != was:
					print("%6.1f  day %d  %s  gap %.0f" % [spent, day, hunt.beat, hunt.him.distance_to(hunt.at)])
					was = hunt.beat
				hunt.tick(0.04)
				spent += 0.04
				if hunt.beat == &"rachel" and hunt.t > 27.6:
					break
			print("%6.1f  end, good pulls %d" % [spent, hunt.good_pulls])
		get_tree().quit()
		return
	var out := OS.get_environment("OUT")
	for shot: String in OS.get_environment("ONLY").split(","):
		var words := shot.split("_")
		var beat := words[1]
		var i := 2
		while i < words.size() and not words[i].is_valid_float():
			if words[i].length() > 1 and words[i].substr(1).is_valid_float():
				break
			beat += "_" + words[i]
			i += 1
		var after := words[i].to_float() if i < words.size() else 3.0
		var turn := Vector2.ZERO
		for word: String in words.slice(i + 1):
			var by := deg_to_rad(word.substr(1).to_float())
			match word[0]:
				"r": turn.x = -by
				"l": turn.x = by
				"u": turn.y = by
				"d": turn.y = -by
		var gaze := Basis.from_euler(Vector3(turn.y, turn.x, 0))
		if not hunt.jump(words[0].to_int(), StringName(beat), after):
			print("no such moment: ", shot)
		camera.basis = gaze
		hunt.gaze = hunt.mount.basis * gaze
		hunt.muted = true
		for f: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot])
		print(shot, "  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  he is at ", (hunt.him - hunt.at).rotated(Vector3.UP, -hunt.yaw).snapped(Vector3.ONE * 0.1))
	get_tree().quit()
