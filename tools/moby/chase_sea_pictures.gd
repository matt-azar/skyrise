extends Node3D
## Pictures of the chase's sea in each weather: chase_pictures.sh sea.


func _ready() -> void:
	var world := MobyChaseWorld.new()
	add_child(world)
	var env := WorldEnvironment.new()
	env.environment = world.environment
	add_child(env)
	var rig := MobyChaseRig.new()
	world.add_child(rig)
	var camera := Camera3D.new()
	camera.far = 6000
	camera.near = 0.04
	add_child(camera)
	var out := OS.get_environment("OUT")
	for shot: Array in [
		["sea_first", &"first", "stern"], ["sea_first_side", &"first", "side"], ["sea_ghost", &"first", "ghost"], ["sea_maw", &"first", "maw"],
		["sea_second", &"second", "stern"], ["sea_third", &"third", "bow"], ["sea_night", &"night", "stern"], ["sea_dirge", &"dirge", "low"], ["sea_whirl", &"third", "whirl"], ["sea_boat", &"third", "over"],
	]:
		if OS.has_environment("ONLY") and not String(shot[0]) in OS.get_environment("ONLY").split(","):
			continue
		world.clear()
		world.set_weather(shot[1])
		world.clock = 20.0
		rig.transform = world.afloat(Vector3.ZERO, 0.0, 7.2, 0.9)
		rig.stroke(0.1)
		rig.steer(0.0)
		rig.light(shot[1] == &"night")
		rig.water = 0.0
		world.hull = Vector4(0, 0, 0, 1)
		world.hull_speed = 3.0
		world.ghost = 0.0
		world.whale.jaw = 0.04
		world.whale.transform = Transform3D(Basis(), Vector3(9, world.height(9, -16) - 1.5, -16))
		world.birds.middle = Vector3(9, 2, -12)
		world.birds.mind = MobyChaseFlock.Mind.WHEEL
		world.birds.gather()
		for i: int in 14:
			world.foam(Vector3(9 + 2.4 * sin(i * 2.4), 0, -26 + i * 2.2), 1.8 + i * 0.06, 0.55, 60)
		var eye := rig.transform * MobyChaseRig.STERN_EYE
		var at := Vector3(4, 0.8, -14)
		match shot[2]:
			"bow":
				eye = rig.transform * MobyChaseRig.BOW_EYE
				at = Vector3(5, 0.5, -10)
			"side":
				eye = Vector3(-7, 2.0, 5)
				at = Vector3(3, 0.6, -5)
			"over":
				eye = Vector3(-3.6, 3.0, 4.4)
				at = Vector3(0, 0.2, 0)
			"ghost":
				world.ghost = 1.0
				world.whale.transform = Transform3D(Basis(Vector3.UP, 1.1), Vector3(3, -6.5, -9))
				at = Vector3(2, -0.5, -7)
				eye.y += 1
			"maw":
				world.ghost = 1.0
				world.whale.jaw = 1.0
				world.whale.transform = Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(3.0, -18.0, -2.0))
				at = Vector3(3.3, 0, 0)
			"low":
				eye = Vector3(0, 0.75, 0)
				at = Vector3(4, 0.7, -6)
				world.hull.w = -1
				rig.visible = false
			"whirl":
				world.whirl = Vector4(4, -16, 13, 4.5)
				world.whale.position.y = -40
				at = Vector3(4, -1, -16)
				eye.y += 1.5
		for i: int in 5:
			world.tick(0.02)
			await get_tree().process_frame
		camera.fov = 75
		camera.look_at_from_position(eye, at)
		for i: int in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
		rig.visible = true
	get_tree().quit()
