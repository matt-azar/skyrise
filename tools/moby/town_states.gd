extends MobySuite
## Pictures of the wharf's things in use, through the player's eyes: town_states.sh


func fail(message: String) -> void:
	print("FAIL ", message)


func keep(_path: String) -> void:
	pass


func _wait(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _shot(title: String) -> void:
	await _wait(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT").path_join(title + ".png"))
	print("shot %s  %d draws, %d thousand triangles" % [title, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


func _look(title: String, x: float, z: float, at: Vector3) -> void:
	await stand_on(2, x, z)
	await look_at_point(Vector3(at.x, Building.elevation(53) + HEIGHTS[2] + at.y, at.z))
	await _shot(title)


func _ready() -> void:
	runner = self
	await enter("TownDesk", 2)
	await _wait(20)
	if OS.get_environment("ONLY") == "wide":
		await _look("wide_west", 0.5, 2.8, Vector3(-19, 1.4, 2.6))
		await _look("wide_east", 0.5, 2.8, Vector3(19, 1.4, 2.6))
		await _look("wide_lane", 10.9, 0.6, Vector3(10.4, 1.5, -14))
		await _look("wide_pots", 13.0, -4.2, Vector3(18, 1.2, -14))
		await _look("wide_owners", 12.8, -0.4, Vector3(19, 1.2, -1.4))
	elif OS.get_environment("ONLY") == "papers":
		await _look("bills", 3.6, 3.0, Vector3(4.3, 1.5, 1.4))
		await _look("bills_2", -1.6, 2.1, Vector3(-1.6, 1.6, 1.4))
		await _look("notice", 8.8, -7.3, Vector3(8, 1.6, -7.4))
		await _look("recipe", 18.4, -13.0, Vector3(19.9, 1.3, -13.3))
		await _look("small_model", 2.0, 2.9, Vector3(2.15, 0.7, 1.95))
		await _look("core", 4.3, 2.1, Vector3(4.4, 1.7, 1.4))
	elif OS.get_environment("ONLY") != "used":
		await _places()
	else:
		await _used()
	get_tree().quit()


func _places() -> void:
	await _look("pots", 9.0, -7.9, Vector3(10.9, 2.7, -6.35))
	await _look("lane_front", 9.4, -9.6, Vector3(12, 1.7, -9.4))
	await _look("lane_front_2", 9.6, -12.6, Vector3(12, 1.5, -11.2))
	await _look("harpoons", 14.0, -9.6, Vector3(12, 1.7, -10))
	await _look("oars", 17.0, -7.2, Vector3(20, 1.5, -6.6))
	await _look("models", 17.4, -1.4, Vector3(18.0, 1.8, -2.9))
	await _look("wigwam", 16.8, -0.6, Vector3(18.75, 1.4, 0.15))
	await _look("chapel", 10.0, -5.6, Vector3(8, 1.6, -8.8))
	await _look("whale", 16.0, 2.3, Vector3(17.0, 0.3, 3.5))
	await _look("elijah", 6.2, 2.9, Vector3(6.5, 1.5, 1.4))
	await _look("bills", 3.6, 3.0, Vector3(4.3, 1.5, 1.4))
	await _look("bills_2", -1.4, 3.0, Vector3(-1.6, 1.5, 1.4))
	await _look("notice", 10.2, -7.0, Vector3(8, 1.6, -7.4))


func _used() -> void:
	var desk := await enter("TownDesk") as MobyTownArticles
	ship().memory["articles_name"] = "mark:1"
	ship().memory["articles_lay"] = 777
	desk._show_signature()
	await stand_on(2, 16.0, 0.1)
	desk.station_here.use(game.player)
	await get_tree().create_timer(1.5).timeout
	await _shot("articles")
	ship().memory["articles_name"] = "Ada Adams"
	desk._show_signature()
	desk.talk.go("lay")
	await get_tree().create_timer(1.0).timeout
	await _shot("articles_talk")
	desk.station_here.leave()
	await _wait(10)
	var rack := await enter("TownMail") as MobyTownMail
	await stand_on(2, 13.75, -1.4)
	rack.station_here.use(game.player)
	await get_tree().create_timer(1.5).timeout
	await _shot("mail")
	rack.sorted_out = 7
	rack._show()
	rack._read()
	await _shot("mail_2")
	rack.station_here.leave()
	await _wait(10)
	await _look("bills", 3.6, 3.0, Vector3(4.3, 1.5, 1.4))
	await _look("notice", 10.2, -7.0, Vector3(8, 1.6, -7.4))
	var crane := await enter("TownCrane") as MobyTownCrane
	crane.restore([0.0, 0.6])
	await stand_on(2, -15.2, 2.4)
	crane.station_here.use(game.player)
	await get_tree().create_timer(1.5).timeout
	await _shot("crane")
	crane.station_here.leave()
	await _wait(10)
	var bowl := MobyTownBowls.bowl()
	Hands.of(game.player).take(bowl)
	MobyTownBowls.fill(bowl, "cod")
	await _look("bowl", 16.0, -12.9, Vector3(16.0, 0.9, -14.4))
	Hands.of(game.player).discard()
	var safe := await enter("TownSafe") as MobyTownSafe
	safe.restore(true)
	await _look("safe", 18.9, -1.2, Vector3(19.45, 0.5, -2.55))
	MobyTownSnowball.hold(game.player)
	await _look("sign", -8.2, 2.7, Vector3(-10.6, 2.8, 1.9))
	Hands.of(game.player).discard()
	var barrow := await enter("TownBarrow") as MobyTownBarrow
	await stand(barrow, Vector3(0, 0, -1.35))
	barrow._toggle(game.player, "push")
	await stand_on(2, -2.0, 3.0)
	game.player.yaw = PI / 2.0
	game.player.pitch = -0.4
	await get_tree().create_timer(1.0).timeout
	await _shot("barrow")
