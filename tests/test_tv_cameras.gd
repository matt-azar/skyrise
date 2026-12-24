extends TestSuite
## The studio cameras, the lamps over them, and the things on the catwalk.


## Without a window nothing counts as being on screen.
class WatchedScreen extends TvScreen:
	func is_watched() -> bool:
		return true


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Node3D


func _station(id: String) -> PropStation:
	return _prop(id).get_node(^"Station") as PropStation


func _seconds(count: float) -> void:
	await get_tree().create_timer(count).timeout


func test_a_camera_can_be_operated() -> void:
	await start_game()
	await game.floors.load_floor(45)
	var camera := _prop("Cam1") as PedestalCamera
	var net := TvNet.of(camera)
	await get_tree().process_frame
	for id: StringName in [&"cam1", &"cam2", &"cam3", &"cam4"]:
		check(net.has(id), "%s is not plugged in" % id)
	_station("Cam1").use(game.player)
	await _seconds(0.6)
	equal(net.hot, &"cam1", "the camera being drawn every frame")
	var picture := net.camera(&"cam1")
	var wide := picture.fov
	var home := camera.position
	var before := _facing(camera)
	camera.steer(-0.4, 0.1)
	Input.action_press(&"forward")
	Input.action_press(&"right")
	await _seconds(0.12)
	var early := _facing(camera).angle_to(before)
	await _seconds(1.2)
	Input.action_release(&"forward")
	Input.action_release(&"right")
	await _seconds(0.6)
	var turned := _facing(camera).angle_to(before)
	check(turned > 0.1 and early < turned * 0.8, "the head should swing round gently: %.2f then %.2f" % [early, turned])
	check(picture.fov < wide * 0.75, "zooming in did nothing")
	check(camera.position.distance_to(home) > 0.2 and camera.position.distance_to(home) < 0.7, "the pedestal did not roll")
	check(game.player.camera.global_position.distance_to(camera.global_position) < 2.2, "the eye left the viewfinder")
	await press(&"leave")
	equal(net.hot, &"", "the camera being drawn after leaving")
	var saved: Dictionary = camera.capture()
	camera.restore({})
	camera.restore(saved)
	check(is_equal_approx(camera.yaw, saved.yaw) and is_equal_approx(camera.field(), saved.zoom), "the shot was forgotten")


func _facing(camera: Node3D) -> Vector3:
	return -(camera.find_child("Mount", true, false) as Node3D).global_basis.z


func test_the_tally_burns_only_on_the_air() -> void:
	await start_game()
	await game.floors.load_floor(45)
	var net := TvNet.of(_prop("Cam2"))
	var tally := _prop("Cam2").find_children("*", "TvTally", true, false)[0] as TvTally
	net.cut(&"cam2")
	check(not tally.lit, "lit while off the air")
	net.go_live(true)
	check(tally.lit, "dark while on the air")
	net.cut(&"cam3")
	check(not tally.lit, "lit while another camera is on")
	net.go_live(false)
	await _seconds(0.4)


func test_only_one_camera_is_drawn_in_a_frame() -> void:
	await start_game()
	await game.floors.load_floor(45)
	var net := TvNet.of(_prop("Cam1"))
	await get_tree().process_frame
	var views: Array[SubViewport] = []
	for id: String in ["cam1", "cam2", "cam3", "cam4"]:
		views.append(net.camera(StringName(id)).get_parent() as SubViewport)
		var screen := WatchedScreen.new()
		screen.source = StringName(id)
		game.floors.floor_root.add_child(screen)
	var turns: Dictionary[SubViewport, int] = {}
	for hot: StringName in [&"", &"cam3"]:
		net.hot = hot
		for frame: int in 12:
			for view: SubViewport in views:
				view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			net._process(0.016)
			var drawn := views.filter(func(view: SubViewport) -> bool:
				return view.render_target_update_mode != SubViewport.UPDATE_DISABLED)
			equal(drawn.size(), 1, "cameras drawn in one frame")
			for view: SubViewport in drawn:
				turns[view] = turns.get(view, 0) + 1
		equal(turns.size(), views.size() if hot.is_empty() else 1, "cameras that got a turn")
		turns.clear()
	net.hot = &""


func test_the_lighting_desk_works_the_lamps() -> void:
	await start_game()
	await game.floors.load_floor(46)
	var rig := _prop("LightRig") as LightRig
	var key := rig.get_node(^"Key") as SpotLight3D
	check(key.light_energy > 5.0, "the studio starts dark")
	var shadows := rig.find_children("*", "SpotLight3D", true, false).filter(
			func(spot: SpotLight3D) -> bool: return spot.shadow_enabled)
	check(shadows.size() <= 1, "%d lamps cast shadows" % shadows.size())
	var desk := _station("LightingDesk")
	desk.use(game.player)
	await _press_key(KEY_4)
	await _seconds(0.25)
	check(rig.level_of(&"key") > 0.05 and rig.level_of(&"key") < 0.85, "the fader jumped instead of sliding")
	await _seconds(2.2)
	check(not key.visible, "blackout left the key light on")
	await _press_key(KEY_C)
	Input.action_press(&"forward")
	await _seconds(0.7)
	Input.action_release(&"forward")
	check(rig.level_of(&"key") > 0.2, "the picked fader did not slide")
	rig.set_level(&"weather", 0.7)
	rig.set_corner(true)
	await press(&"leave")
	var tint := rig.tint
	var level := rig.level_of(&"key")
	await game.floors.load_floor(1)
	await game.floors.load_floor(45)
	rig = _prop("LightRig") as LightRig
	check(is_equal_approx(rig.level_of(&"key"), level) and is_equal_approx(rig.level_of(&"weather"), 0.7), "the levels were forgotten")
	check(rig.corner and rig.tint == tint, "the patch or the color was forgotten")
	rig.set_level(&"master", 0.0)
	await _seconds(1.6)
	check(rig.brightness(&"weather") < 0.01, "the master does not master")


func _press_key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func test_the_desk_can_be_worked_with_the_mouse() -> void:
	await start_game()
	await game.floors.load_floor(46)
	var rig := _prop("LightRig") as LightRig
	_station("LightingDesk").use(game.player)
	await _seconds(0.7)
	var face := _prop("LightingDesk").get(&"_face") as Node3D
	var eye := game.player.camera
	var places: Array[Vector3] = [Vector3(-0.735, 0.015, 0.0), Vector3(-0.735, 0.015, 0.08)]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = eye.unproject_position(face.to_global(places[0]))
	game.player.station._station_input(click)
	check(absf(rig.level_of(&"key") - 0.5) < 0.05, "the key fader is at %.2f, not where it was pressed" % rig.level_of(&"key"))
	var move := InputEventMouseMotion.new()
	move.position = eye.unproject_position(face.to_global(places[1]))
	game.player.station._station_input(move)
	check(rig.level_of(&"key") < 0.15, "dragging the fader did not pull it down")


func test_the_follow_spot_takes_a_gel() -> void:
	await start_game()
	await game.floors.load_floor(46)
	var spot := _prop("FollowSpot") as AimLamp
	(_prop("GelRack").get_node(^"Slot2") as Interactable).use(game.player)
	check(Hands.has(spot, "gel:teal"), "no gel in hand")
	Hands.of(game.player).item.on_use.call(game.player)
	var slot := spot.find_child("GelSlot", true, false) as Interactable
	slot.use(game.player)
	equal(spot.gel, "teal", "the gel in the lamp")
	equal(Hands.of(game.player).item, null, "in hand after loading the lamp")
	_station("FollowSpot").use(game.player)
	spot.steer(0.5, 0.0)
	spot.switch(true)
	await _seconds(1.5)
	await press(&"leave")
	await game.floors.load_floor(1)
	await game.floors.load_floor(46)
	spot = _prop("FollowSpot") as AimLamp
	check(spot.on and spot.gel == "teal" and spot.yaw > 0.2, "the lamp forgot how it was left")
	var light := spot.find_children("*", "SpotLight3D", true, false)[0] as SpotLight3D
	check(light.visible and light.light_color.r < 0.7, "the beam is not teal")
	(spot.find_child("GelSlot", true, false) as Interactable).use(game.player)
	check(Hands.has(spot, "gel:teal"), "the gel is stuck in the lamp")


func test_the_catwalk_props_give_and_take() -> void:
	await start_game()
	await game.floors.load_floor(46)
	var thermos := _prop("Thermos")
	var pour := thermos.find_children("*", "Interactable", true, false)[0] as Interactable
	pour.use(game.player)
	await _seconds(2.0)
	pour.use(game.player)
	check(Hands.has(thermos, "tea_cup"), "no tea")
	Hands.of(game.player).item.on_use.call(game.player)
	pour.use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after putting the cup back")
	var flashlight := _prop("LightCart").get_node(^"Flashlight") as Interactable
	flashlight.use(game.player)
	check(Hands.has(thermos, "flashlight"), "no flashlight")
	Hands.of(game.player).item.on_use.call(game.player)
	flashlight.use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after putting the flashlight back")
	var remote := _prop("Cam4") as RemoteCamera
	(remote.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	check(remote.holding, "camera 4 will not hold still")
	Hands.of(game.player).discard()
