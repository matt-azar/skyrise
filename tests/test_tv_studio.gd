extends TestSuite
## Vesper Television: its wiring and the things on its floors.


func _net() -> TvNet:
	Save.section("stations").erase(TvNet.STORE)
	return TvNet.of(self)


func test_switching_keeps_program_and_preview_straight() -> void:
	var net := _net()
	await get_tree().process_frame
	var mount := Node3D.new()
	add_child(mount)
	net.add_camera(&"cam1", "Camera 1", mount)
	net.add_picture(&"tape", "Tape", Control.new())
	equal(net.program, &"card", "what is on air at first")
	net.choose_preview(&"cam1")
	net.cut()
	equal([net.program, net.preview], [&"cam1", &"card"], "after a cut")
	net.choose_preview(&"tape")
	net.take(0.2)
	await wait_until(func() -> bool: return net.program == &"tape", 3.0, "the dissolve")
	equal(net.preview, &"cam1", "preview after the dissolve")
	net.set_key(&"cam1", &"tape")
	equal(net.key_of(&"cam1"), &"tape", "the green screen")
	net.go_live(true)
	check((Save.section("stations")[TvNet.STORE] as Dictionary).on_air, "being live was not saved")
	mount.free()
	check(not net.has(&"cam1"), "a camera that is gone should leave the list")
	equal(net.wanted(), [] as Array[StringName], "cameras drawn with no screens")
	net.free()


func test_every_source_is_wired_on_the_real_floor() -> void:
	await start_game()
	await ride_to(45)
	var net := TvNet.of(game.floors.floor_root.get_node(^"Generated/Props").get_child(0))
	await physics_frames(5)
	for id: StringName in [&"cam1", &"cam2", &"cam3", &"cam4", &"cam5", &"cam6", &"card", &"weather", &"vtr", &"dish", &"slate"]:
		check(net.has(id), "nothing sends " + id)
	equal(net.key_of(&"cam3"), &"weather", "what fills the green wall")
	equal(game.floors.floor_root.find_children("TvNet*", "", true, false).size(), 1, "wirings on the floor")
