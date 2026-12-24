extends TestSuite
# SCRATCH, never committed.
# At real speed: pictures.
func test_zz_photo() -> void:
	await start_game()
	await game.floors.load_floor(44)
	game.elevator.place_at(44)
	await physics_frames(5)
	get_viewport().size = Vector2i(960, 540)
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/alley/photo.json"))
	for shot: Dictionary in list:
		var p := game.player
		if shot.has("at"):
			p.place(Vector3(shot.at[0], Building.elevation(44) + shot.at[1], shot.at[2]), deg_to_rad(shot.yaw), deg_to_rad(shot.pitch))
			p.frozen = true
		for c: Array in shot.get("do", []):
			var node := game.floors.floor_root.get_node("Generated/Props/" + String(c[0]))
			if c[1] == "station":
				((node.find_children("*", "ActivityStation", true, false)[int(c[2])]) as ActivityStation).use(p)
			elif c[1] == "hide":
				(node as Node3D).visible = false
			elif c[1] == "set":
				node.set(c[2], c[3])
			else:
				node.callv(c[1], c.slice(2))
		await get_tree().create_timer(float(shot.get("wait", 0.5))).timeout
		if shot.has("eye"):
			var cam := Camera3D.new()
			game.add_child(cam)
			cam.fov = shot.get("fov", 60)
			cam.global_position = Vector3(shot.eye[0], Building.elevation(44) + shot.eye[1], shot.eye[2])
			cam.look_at(Vector3(shot.look[0], Building.elevation(44) + shot.look[1], shot.look[2]))
			cam.cull_mask = p.camera.cull_mask
			cam.current = true
		for i: int in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/alley/p_%s.png" % shot.name)
		if p.station != null and shot.get("leave", true):
			p.station.leave()
			await get_tree().create_timer(0.6).timeout
