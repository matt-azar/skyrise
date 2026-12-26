extends FinaleSuite
## The track round the mountain, run the way a player runs it.

const AHEAD := 9.0 # Degrees to look on along the track.


func test_purgatorio_track() -> void:
	await start_finale(83)
	var lap := act() as P83Lap
	check(lap != null, "no lap")
	check(game.player.is_on_floor(), "the player isn't on the track")
	check(not gate_to(84).is_open(), "the way on is open too early")
	near(lap.share(), 0.0, 0.001, "how much is done at first")
	check(FileAccess.get_file_as_string("res://game/props/finale/purgatorio/p83_light.gdshaderinc").contains("P83_FLOOR = %.1f;" % Building.elevation(83)), "the shaders have another height for the floor")
	# The wrong way round does nothing.
	await _run(lap, func() -> bool: return _angle() < 285.0 and _angle() > 200.0, 30.0, "the wrong way", -1.0)
	near(lap.share(), 0.0, 0.001, "the lap after going the wrong way")
	game.player.place(lap.to_global(P83Plan.place(318.0, 36.2, 0.1)))
	await physics_frames(5)
	# On to the first quarter.
	await _run(lap, func() -> bool: return lap.share() > 0.2, 60.0, "the first part")
	var hour := lap.share()
	var runner := lap.pack.runners[3]
	var stride := runner.phase
	await physics_frames(50)
	near(lap.share(), hour, 0.01, "the hour while standing")
	near(runner.phase, stride, 0.2, "a runner while the player stands")
	stride = runner.phase
	await _run(lap, func() -> bool: return lap.share() < hour - 0.04, 20.0, "going back", -1.0)
	check(runner.phase < stride - 0.5, "the runners don't go back with the player")
	# All the rest of it, and the ribbon.
	await _run(lap, func() -> bool: return Finale.act_is_done(83), 200.0, "the lap")
	check(gate_to(84).is_open(), "the way on is still shut")
	await wait_until(func() -> bool: return lap.pack.runners.all(func(one: P83Pack.Runner) -> bool: return one.stopped > P83Pack.STOPPING), 12.0, "all to come to rest")
	var moon := PurgatorioHeavens.of(game).values
	near(moon.moon_phase, 1.0, 0.001, "the moon")
	check((moon.moon_way as Vector3).x > 0.9, "the moon isn't in the east")
	await end_finale()


func test_purgatorio_track_finds() -> void:
	await start_finale(83)
	var lap := act() as P83Lap
	# Over the rim, and back.
	game.player.place(lap.to_global(P83Plan.place(60.0, 47.0, 0.0)))
	await physics_frames(10)
	await wait_until(func() -> bool: return game.player.is_on_floor() and P83Plan.at("height", _angle()) - 1.0 < lap.player_at().y, 12.0, "the player to be brought back")
	# The wreath goes from one post to the other.
	_use("find_post", "Take the wreath")
	check(Hands.has(game, "p83_wreath"), "no wreath in the hands")
	await physics_frames(3)
	_use("find_goal", "Hang up the wreath")
	check(not Hands.has(game, "p83_wreath"), "the wreath is still in the hands")
	# Thrown off the terrace, it comes back to its first post.
	await physics_frames(3)
	_use("find_goal", "Take the wreath")
	var thrown := Hands.of(game.player).throw(1.0)
	await physics_frames(3)
	check(not _hangs("find_post"), "the wreath hangs on its post and lies on the ground too")
	thrown.global_position = lap.to_global(Vector3(0, -40, 0))
	await wait_until(func() -> bool: return _hangs("find_post"), 4.0, "the wreath to come back")
	for id: String in ["start", "spout", "shell"]:
		_use("find_" + id, "")
	await physics_frames(5)
	check(P83Plan.angle_of(lap.player_at()) > 322.0, "the starting stone didn't take the player")
	await end_finale()


func test_purgatorio_track_afterward() -> void:
	await start_finale(83)
	Facts.put("finale:act:83", true, ["finale"])
	await go_to(83)
	var lap := act() as P83Lap
	near(lap.share(), 1.0, 0.001, "the hour for somebody who comes back")
	check(gate_to(84).is_open(), "the way on is shut again")
	await _run(lap, func() -> bool: return _angle() > 20.0 and _angle() < 90.0, 60.0, "running again")
	await walk_through(gate_to(84))
	await end_finale()


func _angle() -> float:
	return P83Plan.angle_of(act().player_at())


func _hangs(id: String) -> bool:
	return bool(prop(id).call(&"capture").wreath)


func _use(id: String, prompt: String) -> void:
	for node: Node in prop(id).find_children("*", "Interactable", true, false):
		var one := node as Interactable
		if not one is Seat and one.enabled:
			if not prompt.is_empty():
				equal(one.prompt, prompt, "the prompt of " + id)
			one.use(game.player)
			return
	check(false, "nothing to use at " + id)


func _run(lap: P83Lap, until: Callable, seconds: float, what: String, way := 1.0) -> void:
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await wait_until(func() -> bool:
		var at := lap.player_at()
		var goal := P83Plan.place(P83Plan.angle_of(at) + AHEAD * way, 36.2) - at
		game.player.yaw = atan2(-goal.x, -goal.z)
		return until.call(), seconds, what)
	Input.action_release(&"forward")
	Input.action_release(&"sprint")


func near(found: float, wanted: float, by: float, message: String) -> void:
	check(absf(found - wanted) <= by, "%s: %f instead of %f" % [message, found, wanted])
