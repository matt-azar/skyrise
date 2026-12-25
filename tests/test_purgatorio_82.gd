extends FinaleSuite
## The knot in the smoke, undone the way a player does it.


func test_purgatorio_release() -> void:
	await start_finale(82)
	var knot := act() as P82Release
	check(knot != null, "no knot")
	check(game.player.is_on_floor(), "the player isn't on the terrace")
	check(not gate_to(83).is_open(), "the way on is open too early")
	# Through the smoke beside the row, on foot, to the first loose end.
	for z: float in [16.0, 10.0, 4.0, -1.0, -5.0, -9.5]:
		await _walk_to(P82People.on_row(z) + Vector3(1.0 if z > -6.0 else -1.2, 0, 0), 14.0)
	for rope: int in P82Knot.ROPES:
		if rope > 0:
			await _walk_to(_around(rope - 0.5, 5.3), 14.0)
			await _walk_to(_around(rope, 4.7), 14.0)
		equal(knot.rope, rope, "the rope that is next")
		await _look_at(knot.to_global(P82Knot.MIDDLE + P82Knot.way(rope) * 2.8 + Vector3(0, -3.1, 0)))
		check(game.player.target != null and game.player.target.prompt == "Take the rope", "the end of rope %d isn't in reach" % rope)
		if rope == 1: # Walking backward does it too.
			game.player.target.use(game.player)
			await wait_until(func() -> bool: return absf(angle_difference(game.player.yaw, atan2(P82Knot.way(1).x, P82Knot.way(1).z))) < 0.3, 4.0, "the turn to the knot")
			Input.action_press(&"back")
			await wait_until(func() -> bool: return knot.rope > 1, 30.0, "rope 1 walked out")
			Input.action_release(&"back")
			continue
		var press := InputEventAction.new()
		press.action = &"interact"
		press.pressed = true
		game.player.target.use(game.player)
		Input.action_press(&"interact")
		if rope == 2: # Let go halfway, and take it up again.
			await wait_until(func() -> bool: return knot.meters > 6.0, 15.0, "half of the rope")
			Input.action_release(&"interact")
			await physics_frames(60)
			var left := knot.meters
			await physics_frames(60)
			check(absf(knot.meters - left) < 0.05, "the rope runs on by itself, or back")
			Input.action_press(&"interact")
		await wait_until(func() -> bool: return knot.rope > rope, 30.0, "rope %d" % rope)
		Input.action_release(&"interact")
		check(rope == 6 or not Finale.act_is_done(82), "done too early")
	await wait_until(func() -> bool: return Finale.act_is_done(82), 14.0, "the end of the act")
	check(gate_to(83).is_open(), "the way on is still shut")
	await wait_until(func() -> bool: return P82Smoke.of(game).is_gone, 14.0, "the smoke to go")
	# On to the gate, on foot.
	await physics_frames(200)
	await _walk_to(Vector3(-4.0, 0, -24.5), 16.0)
	await _walk_to(Vector3(-8.8, 0, -28.7), 14.0)
	check(game.player.global_position.distance_to(gate_to(83).global_position) < 4.5, "the way to the gate is barred")
	await end_finale()


func test_purgatorio_release_can_be_left() -> void:
	await start_finale(82)
	var knot := act() as P82Release
	game.player.place(knot.to_global(_around(0, 4.7) + Vector3.UP * 0.1), PI, 0.0)
	await physics_frames(10)
	await _look_at(knot.to_global(P82Knot.MIDDLE + P82Knot.way(0) * 2.8 + Vector3(0, -3.1, 0)))
	game.player.target.use(game.player)
	check(knot.is_holding, "the rope isn't in hand")
	await physics_frames(40)
	Input.action_press(&"left")
	await physics_frames(60)
	Input.action_release(&"left")
	check(not knot.is_holding, "the rope can't be let go")
	# Who falls comes back.
	game.player.place(knot.to_global(Vector3(14, -4, -10)))
	await physics_frames(5)
	await wait_until(func() -> bool: return game.player.is_on_floor(), 9.0, "the player to be put back")
	check(knot.player_at().y > -1.0, "still below the terrace")
	# Rope and place are remembered.
	knot.show_stage(3.4)
	var state := knot.capture()
	knot.show_stage(0.0)
	knot.restore(state)
	equal(knot.rope, 3, "the ropes that are out after loading")
	await end_finale()


func test_purgatorio_release_things_to_find() -> void:
	await start_finale(82)
	var finds := P82Finds.of(game)
	game.player.place(finds.to_global(P82Finds.BELL + Vector3(-1.2, 0.1, 0)))
	await physics_frames(10)
	await _look_at(finds.to_global(P82Finds.BELL + Vector3(0, 1.4, 0)))
	check(game.player.target != null and game.player.target.prompt == "Ring the bell", "the bell isn't in reach")
	game.player.target.use(game.player)
	game.player.place(finds.to_global(P82People.MARCO + Vector3(0.1, 0.1, 1.3)))
	await physics_frames(10)
	await _look_at(finds.to_global(P82People.MARCO + Vector3(0, 1.3, 0)))
	check(game.player.target != null and game.player.target.prompt == "Listen", "Marco isn't in reach")
	game.player.target.use(game.player)
	check(Captions.showing(game).contains("I was Marco called"), "Marco doesn't answer")
	game.player.place(finds.to_global(P82Finds.BRAZIER + Vector3(1.2, 0.1, -0.4)))
	await physics_frames(10)
	await _look_at(finds.to_global(P82Finds.BRAZIER + Vector3(0, 0.95, 0)))
	check(game.player.target != null and game.player.target.prompt == "Blow on the embers", "the brazier isn't in reach")
	game.player.target.use(game.player)
	check(finds.is_clear, "the brazier still smokes")
	await end_finale()


func _around(rope: float, out: float) -> Vector3:
	var a := TAU * rope / P82Knot.ROPES
	return Vector3(P82Knot.MIDDLE.x - sin(a) * out, 0, P82Knot.MIDDLE.z + cos(a) * out)


func _look_at(place: Vector3) -> void:
	var way := (place - game.player.camera.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await physics_frames(6)
	await get_tree().process_frame
	await physics_frames(2)


func _walk_to(place: Vector3, seconds: float) -> void:
	var there := act().to_global(place)
	Input.action_press(&"forward")
	await wait_until(func() -> bool:
		var way := there - game.player.global_position
		game.player.yaw = atan2(-way.x, -way.z)
		return Vector2(way.x, way.z).length() < 0.4, seconds, "walking to %s" % place)
	Input.action_release(&"forward")
