extends TestSuite
## Vesper Television: its wiring and the things on its floors.


func _net() -> TvNet:
	Save.section("stations").erase(TvNet.STORE)
	var home := Node3D.new()
	add_child(home)
	return TvNet.of(home)


func test_switching_keeps_program_and_preview_straight() -> void:
	var net := _net()
	await get_tree().process_frame
	var mount := Node3D.new()
	net.get_parent().add_child(mount)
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
	net.get_parent().queue_free()
