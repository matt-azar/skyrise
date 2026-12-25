extends FinaleSuite
## The whirlwind, done the way a player does it.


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


func test_inferno_whirlwind_is_silent_for_the_lovers() -> void:
	await start_finale(-11)
	var wind := act() as B11Wind
	var lovers := prop("lovers") as B11Lovers
	game.player.place(wind.to_global(B11Wind.on_ledge(190.0, 14.7) + Vector3.UP * 0.2))
	# They come past, near enough to be called.
	var call_ := lovers.get("_call") as Interactable
	var aimed := func() -> bool:
		look_at_point(call_.global_position)
		return lovers.is_near and game.player.target == call_
	await wait_until(aimed, 40.0, "the two to come within call")
	call_.use(game.player)
	await wait_until(func() -> bool: return Captions.showing(game).contains("Love, that on gentle heart"), 4.0, "their first words")
	await wait_until(func() -> bool: return wind.is_silent(), 4.0, "the wind to fall silent")
	for stretch: int in 3:
		check(wind.strength(stretch) < 0.1, "it blows while they speak")
	await wait_until(func() -> bool: return Captions.showing(game).contains("Love has conducted us"), 14.0, "their last words")
	await wait_until(func() -> bool: return not wind.is_silent(), 12.0, "the wind to come back")
	equal(lovers.called, 1, "how often they were called")
	await end_finale()


func test_inferno_whirlwind_takes_the_cloth_and_turns_the_leaf() -> void:
	await start_finale(-11)
	var wind := act() as B11Wind
	# The cloth stirs before the gust is there.
	await wait_until(func() -> bool: return wind.front(0) > 0.75 and wind.front(0) < 0.95, 12.0, "a gust on its way")
	check(wind.wind_at(150.0) > 0.4, "nothing shows the wind before it comes")
	check(wind.wind_at(190.0) < 0.2, "it blows in the shelter")
	var cloth := prop("cloth_1") as B11Cloth
	var hold := cloth.get("_handle") as Interactable
	game.player.place(wind.to_global(B11Wind.on_ledge(77.0, 15.3) + Vector3.UP * 0.2))
	await physics_frames(5)
	look_at_point(hold.global_position)
	await physics_frames(3)
	equal(game.player.target, hold, "the cloth in reach")
	hold.use(game.player)
	check(cloth.is_gone, "the cloth can't be let go")
	await wait_until(func() -> bool: return not (cloth.get("_cloth") as Node3D).visible, 12.0, "the storm to take the cloth")
	var book := prop("book") as B11Book
	game.player.place(wind.to_global(B11Wind.on_ledge(290.0, 15.8) + Vector3.UP * 0.2))
	await physics_frames(5)
	look_at_point(book.global_position + Vector3.UP * 0.1)
	await physics_frames(3)
	check(game.player.target != null and book.is_ancestor_of(game.player.target), "the book is out of reach")
	game.player.target.use(game.player)
	await physics_frames(5)
	check(LibReader._open_now != null, "the book doesn't open")
	LibReader._open_now.close()
	# Both stay as they were left.
	await go_to(-12)
	await go_to(-11)
	check((prop("cloth_1") as B11Cloth).is_gone, "the cloth is back")
	check((prop("book") as B11Book).is_read, "the leaf turns again")
	await end_finale()
