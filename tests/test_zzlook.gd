extends "res://tests/test_jazz_front.gd"

func shot(name: String) -> void:
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/front/look_%s.jpg" % name, 0.9)

func test_zzlook() -> void:
	var cutting := await enter("FrontCutting") as LullFrontCutting
	await stand(0.0, 3.4)
	var st := await start(cutting)
	cutting.drawn = 6.0
	cutting.call(&"_show")
	await press(&"back"); await press(&"back")
	await shot("cut")
	for i in 3: await press(&"back")
	await get_tree().create_timer(1.0).timeout
	await stand(-1.0, 3.2)
	await look_at_point(Vector3(-1.72, game.player.global_position.y + 1.0, 4.2))
	await shot("cloth")
	await stand(-1.72, 3.4)
	var w := await enter("FrontWrapping") as LullFrontWrapping
	st = await start(w)
	await press(&"fire")
	await shot("wrap1")
	await press(&"fire"); await get_tree().create_timer(0.6).timeout
	await press(&"fire"); await get_tree().create_timer(0.2).timeout
	await shot("wrap2")
	await press(&"fire")
	await get_tree().create_timer(1.0).timeout
	await shot("parcel")
	Hands.of(game.player).discard()
	await stand(3.4, 2.75)
	var m := await enter("FrontSewing") as LullFrontSewingMachine
	st = await start(m)
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return m.stitches > 14, 20.0, "s")
	Input.action_release(&"fire")
	await shot("sew")
	st.leave()
	await stand(-1.95, 2.35)
	st = await start(await enter("FrontPatternBook"))
	await shot("book")
	st.leave()
	await stand(-13.1, 2.05)
	st = await start(await enter("FrontCrossword"))
	await shot("cross")
	st.leave()
	await stand(-6.55, 2.4)
	st = await start(await enter("FrontMirror"))
	await press(&"right")
	await shot("mirror")
	await press(&"fire")
	await get_tree().create_timer(0.8).timeout
	await shot("hat")
	await stand(0.6, 4.95)
	var d := await enter("FrontDrawers") as LullFrontDrawers
	for i in [2, 4, 9, 11]: d.call(&"_show", i, true, true)
	await look_at_point(Vector3(0.3, game.player.global_position.y + 0.55, 5.1))
	await shot("drawers")
	await stand(-3.6, 3.4)
	var door := await enter("FrontSecretDoor") as LullFrontSecretDoor
	door.call(&"_show", true, false, true)
	(door.get(&"_eyes") as Node3D).show()
	(door.get(&"_shutter") as Node3D).position.x += 0.29
	await look_at_point(Vector3(-5, game.player.global_position.y + 1.2, 3.5))
	await shot("steel")
	door.call(&"_show", true, true, true)
	await stand(-3.4, 3.2)
	await look_at_point(Vector3(-5, game.player.global_position.y + 1.2, 3.6))
	await shot("open")
	for c in ["FrontCrateA", "FrontCrateB"]:
		var crate := await enter(c)
		crate.call(&"_show", 1 if c == "FrontCrateA" else 2, true)
	await stand(6.7, 4.1)
	await look_at_point(Vector3(6.8, game.player.global_position.y + 0.4, 5.2))
	await shot("crates")
	var form := await enter("FrontDressForm") as LullFrontDressForm
	form.restore({"dressed": 0, "quarters": 12})
	await stand(-2.4, 2.9)
	await look_at_point(Vector3(-3.35, game.player.global_position.y + 1.1, 1.95))
	await shot("form")
	var street := await enter("FrontStreetDoor") as LullFrontStreetDoor
	street.call(&"_swing", true, true)
	await stand(3.4, 3.4)
	await look_at_point(Vector3(3.6, game.player.global_position.y + 1.2, 5.5))
	await shot("street")
