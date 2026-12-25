extends FinaleSuite
## Venus, played the way a player does it.

func test_paradiso_venus_whatever_is_played_opens_the_rose() -> void:
	await start_finale(89)
	var harp := act() as D89Strings
	check(harp != null, "no instrument")
	check(game.player.is_on_floor(), "the player isn't on the floor")
	check(not gate_to(90).is_open(), "the way on is open too early")
	# From the gate to the instrument on foot, down the shadow, and into it.
	game.player.place(harp.to_global(Vector3(0, D89Strings.bowl(24.0) + 0.1, 24.0)), 0.0, 0.0)
	await wait_walk(func() -> bool: return harp.player_at().z < 0.6, 16.0, "the way into the instrument")
	check(harp.player_at().y > 0.25, "the player isn't on the dais")
	for i: int in D89Strings.NOTES:
		var string := (i * 5) % D89Strings.STRINGS
		look_at_point(harp.to_global(D89Strings.foot_of(string) + Vector3.UP * 0.9))
		await physics_frames(4)
		check(game.player.target != null and game.player.target.prompt == "Pluck", "string %d can't be reached" % string)
		press(&"interact")
		await physics_frames(4)
		equal(harp.played.size(), i + 1, "notes played")
		equal(harp.played[-1], string, "the string that sounded")
	await wait_until(func() -> bool: return Finale.act_is_done(89), 30.0, "the rose to open")
	check(gate_to(90).is_open(), "the way on is still shut")
	await wait_until(func() -> bool: return D89Hall.of(game).opened >= 1.0, 12.0, "the petals")
	equal(harp.played.size(), D89Strings.NOTES, "the notes in the figure")
	harp.pluck(3) # It can still be played, and the figure stays as it was.
	await physics_frames(40)
	equal(harp.played.size(), D89Strings.NOTES, "the notes in the figure after another")
	# Out, round the instrument and through the gate on foot.
	game.player.place(harp.to_global(Vector3(0, D89Strings.bowl(16.0) + 0.1, -16.0)), 0.0, 0.0)
	await wait_walk(func() -> bool: return finale().crossing, 12.0, "the way on")
	await end_finale()


func test_paradiso_venus_strums_and_remembers() -> void:
	await start_finale(89)
	var harp := act() as D89Strings
	game.player.place(harp.to_global(Vector3(0, 0.4, 0.2)))
	# The key held down while looking from the first string to the last.
	look_at_point(harp.to_global(D89Strings.foot_of(2) + Vector3.UP * 0.9))
	await physics_frames(4)
	Input.action_press(&"interact")
	harp.pluck(2)
	await physics_frames(2)
	look_at_point(harp.to_global(D89Strings.foot_of(9) + Vector3.UP * 0.9))
	await wait_until(func() -> bool: return harp.played.size() >= 8, 4.0, "the hand to run along the strings")
	Input.action_release(&"interact")
	equal(harp.played.slice(0, 8), [2, 3, 4, 5, 6, 7, 8, 9] as Array[int], "a run along the strings")
	var heard := harp.played.duplicate()
	await go_to(88)
	await go_to(89)
	harp = act() as D89Strings
	equal(harp.played, heard, "the notes after coming back")
	finale().finish(89)
	await go_to(88)
	await go_to(89)
	harp = act() as D89Strings
	equal(harp.played.size(), D89Strings.NOTES, "the figure of a finished level")
	equal(harp.played.slice(0, heard.size()), heard, "the player's own notes in it")
	check(D89Hall.of(game).opened >= 1.0, "the rose is shut again")
	await end_finale()


func test_paradiso_venus_left_before_the_rose_opened() -> void:
	await start_finale(89)
	Facts.put(D89Strings.FOUND, D89Strings.TUNE.duplicate(), ["finale"])
	await go_to(88)
	await go_to(89)
	check(not Finale.act_is_done(89), "the act is done by itself")
	await wait_until(func() -> bool: return Finale.act_is_done(89), 30.0, "the rose to open")
	await end_finale()


func test_paradiso_venus_things_to_find() -> void:
	await start_finale(89)
	var wheel := prop("wheel") as D89Wheel
	wheel.spin()
	await physics_frames(60)
	check(wheel.angle > 1.0, "the wheel doesn't turn")
	var doves := prop("doves") as D89Doves
	game.player.place(doves.to_global(Vector3(2.0, 0.2, 2.0)))
	var turned := func() -> bool:
		var way := doves.birds[0].global_basis.z
		var to := game.player.global_position - doves.birds[0].global_position
		return Vector2(way.x, way.z).normalized().dot(Vector2(to.x, to.z).normalized()) > 0.9
	await wait_until(turned, 8.0, "a dove to turn to the player")
	(act() as D89Strings).pluck(7)
	equal((prop("conch") as D89Conch).last(), 7, "what the shell keeps")
	for id: String in ["songbook", "conch", "wheel"]:
		var thing := prop(id)
		game.player.place(thing.to_global(Vector3(0, 0.1, 1.1)))
		look_at_point(thing.to_global(Vector3(0, 1.35 if id != "wheel" else 1.62, 0)))
		await physics_frames(30)
		check(game.player.target != null, id + " can't be reached")
		check(game.player.is_on_floor(), "no footing at " + id)
	# Whoever falls out is put back.
	game.player.place(act().to_global(Vector3(0, -9, 0)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 6.0, "to be put back")
	await end_finale()


func wait_walk(done: Callable, seconds: float, what: String) -> void:
	Input.action_press(&"forward")
	await wait_until(done, seconds, what)
	Input.action_release(&"forward")
