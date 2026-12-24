extends RomeSuite
## The play's words, the scenes the player has been through, the weather and the flames.


func test_rome_has_every_scene_of_the_play() -> void:
	equal(Rome.SCENES.size(), 18, "scenes")
	for id: String in Rome.SCENES:
		check(Rome.speeches(id).size() > 2, "scene %s has no words" % id)


func test_rome_remembers_scenes_and_weather() -> void:
	var sign := await enter("LevelName0")
	Rome.play(sign, "3.2")
	Rome.play(sign, "3.2")
	Rome.play(sign, "1.1")
	rome().set_storm(0.2)
	await game.floors.load_floor(1)
	await game.floors.load_floor(33)
	equal(rome().count_played(), 2, "scenes played after coming back")
	equal(rome().times_played("3.2"), 2, "times the Forum was played")
	check(absf(rome().storm - 0.2) < 0.01, "the storm came back")


func test_rome_lightning_fades_and_leaves_the_sky_dark() -> void:
	var sign := await enter("LevelName0")
	await stand(sign, Vector3(0, -2.5, 3))
	check(rome().is_outdoors(), "the Forum has no sky")
	rome().strike(1.0)
	var sky := Blocks.material("rome_sky") as ShaderMaterial
	await wait_until(func() -> bool: return float(sky.get_shader_parameter(&"flash")) > 0.5, 1.0, "the flash")
	await wait_until(func() -> bool: return float(sky.get_shader_parameter(&"flash")) < 0.01, 3.0, "the dark")
