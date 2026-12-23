extends TestSuite
## Sounds exist, follow the player's place, and steps come at a walking pace.


func test_every_sound_named_in_code_exists() -> void:
	var names := RegEx.create_from_string("Sounds\\.(?:play\\([^,]+, |stream\\()\"([a-z_0-9]+)\"")
	var found := 0
	for folder: String in ["res://game/core/", "res://game/stations/"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for call: RegExMatch in names.search_all(FileAccess.get_file_as_string(folder + file)):
					found += 1
					check(ResourceLoader.exists(Sounds.FOLDER + call.get_string(1) + ".ogg"),
							"%s plays a missing sound, %s" % [file, call.get_string(1)])
	check(found > 4, "found only %d sounds in the code" % found)
	for kind: String in ["hard", "soft"]:
		for i: int in 8:
			check(ResourceLoader.exists(Sounds.FOLDER + "step_%s_%d.ogg" % [kind, i]), "missing step")
	check((Sounds.stream("loop_city") as AudioStreamOggVorbis).loop, "the city does not repeat")
	check(not (Sounds.stream("button") as AudioStreamOggVorbis).loop, "a button repeats")


func test_rooms_and_the_city_follow_the_player() -> void:
	await start_game()
	var ambience := game.get_node(^"Ambience") as Ambience
	await wait_until(func() -> bool: return ambience.room.get("id", "") == "hall", 2.0, "the lobby hall")
	game.player.place(Vector3(0, 0.02, 14))
	await get_tree().create_timer(2.5).timeout
	var by_window := ambience.loudness("loop_city")
	check(by_window > 0.4, "the city is too quiet at the windows: %.2f" % by_window)
	game.player.place(game.elevator.global_position + Vector3.UP * 0.02)
	game.elevator.close_doors()
	await wait_until(func() -> bool: return ambience.room.is_empty(), 2.0, "the cab")
	await get_tree().create_timer(2.5).timeout
	check(ambience.loudness("loop_city") < by_window * 0.2, "the city is loud in a shut elevator")


func test_steps_match_the_distance_walked() -> void:
	await start_game()
	var steps: Array[float] = []
	game.player.stepped.connect(func(speed: float) -> void: steps.append(speed))
	await get_tree().create_timer(0.5).timeout
	equal(steps.size(), 0, "steps while standing")
	var from := game.player.global_position
	Input.action_press(&"forward")
	await get_tree().create_timer(2.0).timeout
	Input.action_release(&"forward")
	var walked := from.distance_to(game.player.global_position)
	check(absf(steps.size() - walked / Player.STEP_LENGTH) <= 1.5,
			"%d steps in %.1f m" % [steps.size(), walked])
