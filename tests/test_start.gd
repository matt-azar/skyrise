extends TestSuite
## The loading screen, which starts the game.


func test_loading_screen_starts_the_game_and_goes() -> void:
	await clean_up()
	Save.reset()
	var was_mute := AudioServer.is_bus_mute(0)
	var start := (load("res://game/start.tscn") as PackedScene).instantiate()
	add_child(start)
	while start.get(&"_game") == null:
		await get_tree().process_frame
	game = start.get(&"_game") as Game
	var reached := 0.0
	while not game.playing:
		check(game.progress >= reached, "the bar goes back from %f to %f" % [reached, game.progress])
		reached = game.progress
		check(game.player.frozen, "the player can move behind the loading screen")
		await get_tree().process_frame
	check(reached > 0.5, "the bar stopped at %f" % reached)
	equal(AudioServer.is_bus_mute(0), was_mute, "sound afterwards")
	check(not get_viewport().disable_3d and not get_tree().paused, "the game does not go on")
	var id := start.get_instance_id() # Not the screen itself, which is about to be freed.
	await wait_until(func() -> bool: return not is_instance_id_valid(id), 5.0, "the loading screen to go")


func test_every_floors_shaders_are_listed_once() -> void:
	var files := FloorManager.shader_files()
	check(files.size() > 20, "only %d shader files" % files.size())
	for path: String in files:
		equal(files.count(path), 1, path)
		check(ResourceLoader.exists(path), path + " is missing")
