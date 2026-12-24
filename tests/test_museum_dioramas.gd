extends TestSuite
## The museum's habitats: lamps, sounds, and what lives in them.

const KINDS: Array[String] = ["highlands", "steppe", "coal_swamp", "deep_sea", "pine_barrens", "rooftop", "office"]


func test_every_diorama_works() -> void:
	await start_game()
	for kind: String in KINDS:
		var scene := _place(kind)
		await physics_frames(3)
		check(ResourceLoader.exists("res://art/sounds/%s.ogg" % scene.loop_id), kind + " has no sound")
		check(not Document.find("museum_dioramas/" + kind).is_empty(), kind + " has no plaque")
		check(not scene.lamps.is_empty(), kind + " has no lamps")
		scene.play_sound()
		check(scene._speaker.playing, kind + " is silent")
		scene.play_sound()
		check(not scene._speaker.playing, kind + " does not stop")
		scene.time = 5.0
		scene.act()
		await physics_frames(5)
		for step: int in scene.hours.size() - 1:
			scene.turn_dial()
		equal(scene.capture(), {"hour": scene.hours.size() - 1}, kind + " state")
		scene.restore({"hour": scene.hours.size() - 1})
		check(scene.lamps[0].light_energy < 0.01 or not scene.lamps[0].visible, kind + " lamps stay on")
		scene.queue_free()
		await physics_frames(1)


func test_eyes_only_open_in_the_dark() -> void:
	await start_game()
	var pines := _place("pine_barrens")
	await physics_frames(4)
	pines.time = 60.0
	await physics_frames(10)
	equal(pines.call(&"eyes_open"), 0, "eyes with the lamp on")
	pines.turn_dial()
	await wait_until(func() -> bool: return pines.call(&"eyes_open") > 2, 12.0, "the eyes")
	pines.act()
	equal(pines.call(&"eyes_open"), 0, "eyes after the twig")


func test_far_dioramas_rest() -> void:
	await start_game()
	var scene := _place("coal_swamp")
	scene.global_position = Vector3(0, 0, 200)
	await get_tree().create_timer(0.8).timeout
	var before := scene.time
	await physics_frames(10)
	equal(scene.time, before, "time in a far diorama")


func _place(kind: String) -> MuseumDiorama:
	var scene := (load("res://game/props/generated/museum_diorama_%s.tscn" % kind) as PackedScene).instantiate() as MuseumDiorama
	game.add_child(scene)
	scene.global_position = game.player.global_position + Vector3(0, 0, -3)
	return scene
