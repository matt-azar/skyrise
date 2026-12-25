extends FinaleSuite
## Every act of the Inferno, done the way a player does it.


func test_inferno_whirlwind() -> void:
	await start_finale(-11)
	var wind := act() as B11Wind
	check(wind != null, "no whirlwind")
	check(game.player.is_on_floor(), "the player isn't on the ledge")
	check(not gate_to(-12).is_open(), "the way on is open too early")
	# In the open during a gust, the wind pushes back, and never past the pillar before.
	game.player.place(wind.to_global(B11Wind.on_ledge(140.0) + Vector3.UP * 0.2))
	await wait_until(func() -> bool: return wind.strength(0) > 0.9, 12.0, "a gust")
	var from := wind.along()
	await physics_frames(50)
	check(wind.along() < from - 5.0, "the wind doesn't push")
	check(wind.along() > 96.0, "the wind pushes past the shelter")
	# From pillar to pillar in the calm.
	for i: int in 3:
		var stretch := B11Wind.STRETCHES[i]
		game.player.place(wind.to_global(B11Wind.on_ledge(stretch.x - 3.0) + Vector3.UP * 0.2))
		await wait_until(func() -> bool: return wind.strength(i) > 0.9, 12.0, "a gust on stretch %d" % i)
		await wait_until(func() -> bool: return wind.strength(i) < 0.05, 6.0, "the calm")
		Input.action_press(&"forward")
		var ahead := func() -> bool:
			var at := wind.to_global(B11Wind.on_ledge(wind.along() + 9.0)) - game.player.global_position
			game.player.yaw = atan2(-at.x, -at.z)
			return wind.along() > stretch.y + 6.0
		await wait_until(ahead, 16.0, "the way past pillar %d" % i)
		Input.action_release(&"forward")
	check(Finale.act_is_done(-11), "the act isn't done past the last pillar")
	check(gate_to(-12).is_open(), "the way on is still shut")
	await end_finale()


func test_inferno_whirlwind_brings_back_who_falls() -> void:
	await start_finale(-11)
	game.player.place(act().to_global(Vector3(0, 0, 0)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 8.0, "the wind to bring the player back")
	check((act() as B11Wind).along() < 100.0, "the player came down too far along")
	await end_finale()
