extends FinaleSuite
## The Sun: one lamp lit from the taper lights the other twenty-three, and the clock starts.


func _sun() -> D90Sharing:
	return act() as D90Sharing


func _hall() -> D90Hall:
	return D90Hall.of(act())


## Walks along places given as x and z, turning toward each one.
func _follow(way: Array[Vector2], seconds: float) -> void:
	var player := game.player
	Input.action_press(&"forward")
	for spot: Vector2 in way:
		var to := act().to_global(Vector3(spot.x, 0, spot.y))
		await wait_until(func() -> bool:
			var left := Vector2(to.x - player.global_position.x, to.z - player.global_position.z)
			player.yaw = atan2(-left.x, -left.y)
			return left.length() < 0.4, seconds, "walking to %s" % spot)
	Input.action_release(&"forward")
	await physics_frames(3)


func _use(node: Node3D, id: String) -> void:
	await use(node.find_child(id, true, false) as Interactable, id)


func test_paradiso_90_sharing() -> void:
	await start_finale(90)
	var sun := _sun()
	check(sun != null and game.player.is_on_floor(), "the player isn't standing in the hall")
	check(not gate_to(91).is_open(), "the way on is open before the act")
	sun.light(6)
	check(not sun.is_sharing(), "a lamp was lit without the taper")
	# From the gate, down the steps between the lamps to the statue.
	await _follow([Vector2(0, 30), Vector2(0, 14), Vector2(0, 2.4)], 16.0)
	check(sun.player_at().y < 1.0, "the player isn't down among the lamps: %s" % sun.player_at())
	await _use(sun, "Taper")
	check(sun.carried, "the taper wasn't taken")
	await physics_frames(60)
	# Between two lamps and up to one.
	var foot := D90Hall.foot(0)
	var near := Vector2(foot.x, foot.z) * 0.74
	await _follow([Vector2(0, 5), near], 8.0)
	await look_at_point(sun.to_global(foot + Vector3.UP * 2.2))
	await _use(sun, "Lamp0")
	check(sun.is_sharing(), "the lamp wasn't lit")
	await wait_until(func() -> bool: return sun.get(&"_started") >= 0.0, 16.0, "the flame to reach all lamps")
	for i: int in 24:
		check(_hall().lit[i] > 0.9, "lamp %d is dark" % i)
	check(not gate_to(91).is_open(), "the way on opened before the clock ran")
	await wait_until(func() -> bool: return Finale.act_is_done(90), 20.0, "the door's wheel to come round")
	check(gate_to(91).is_open(), "the way on is shut after the act")
	check(sun.carried, "the player's own flame is gone")
	check(absf(_hall().door) < 0.01, "the opening isn't at the foot")
	# Up the steps on the far side and out through the clock, on foot.
	await _follow([Vector2(0, -4), Vector2(0, -14), Vector2(0, -24)], 16.0)
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return finale().crossing, 8.0, "walking through the clock")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return not finale().crossing, 30.0, "the crossing")
	equal(game.floors.level, 91, "the level behind the clock")
	check(game.player.camera.find_children("*", "MultiMeshInstance3D", true, false).is_empty(), "the taper came along")
	await end_finale()


func test_paradiso_90_any_lamp_reaches_all() -> void:
	for first: int in 24:
		var reached: Dictionary[int, bool] = {first: true}
		var last := 0.0
		for leap: Dictionary in D90Sharing.leaps(first):
			check(reached.has(int(leap.from)), "lamp %d gives before it burns, from %d" % [leap.from, first])
			reached[int(leap.to)] = true
			last = maxf(last, float(leap.at) + float(leap.takes))
		equal(reached.size(), 24, "lamps lit from %d" % first)
		check(last < 9.0, "the flame takes %.1f seconds from %d" % [last, first])


func test_paradiso_90_outer_lamp_and_putting_back() -> void:
	await start_finale(90)
	var sun := _sun()
	game.player.place(sun.to_global(Vector3(0, 0.5, 2.4)), 0.0, 0.0)
	await physics_frames(10)
	await _use(sun, "Taper")
	await physics_frames(60)
	await _use(sun, "Taper")
	check(not sun.carried, "the taper can't be put back")
	await physics_frames(60)
	await _use(sun, "Taper")
	await physics_frames(60)
	var foot := D90Hall.foot(17)
	game.player.place(sun.to_global(foot * Vector3(0.85, 1, 0.85) + Vector3.UP * 0.1), 0.0, 0.0)
	await physics_frames(10)
	await look_at_point(sun.to_global(foot + Vector3.UP * 2.2))
	await _use(sun, "Lamp17")
	check(sun.is_sharing(), "a lamp of the outer ring can't be lit")
	await end_finale()


func test_paradiso_90_again_and_falling() -> void:
	await start_finale(90)
	var sun := _sun()
	game.player.place(sun.to_global(Vector3(3, -8, 60)), 0.0, 0.0)
	await wait_until(func() -> bool: return game.player.is_on_floor() and sun.player_at().distance_to(D90Sharing.BACK) < 1.0, 6.0, "being put back after a fall")
	finale().finish(90)
	await go_to(90)
	check(gate_to(91).is_open() and _hall().going > 0.9 and _hall().lit[5] > 0.9, "the clock stands still for somebody who comes again")
	var before := _hall().clock
	await physics_frames(60)
	check(_hall().clock > before, "the wheels don't turn")
	sun = _sun()
	# The ring in the floor carries whoever stands on it.
	game.player.place(sun.to_global(Vector3(6.6, 0.05, 0)), 0.0, 0.0)
	await physics_frames(10)
	var stood := sun.player_at()
	await physics_frames(120)
	check(sun.player_at().distance_to(stood) > 0.1 and game.player.is_on_floor(), "the ring in the floor doesn't carry the player")
	await walk_through(gate_to(91))
	await walk_through(gate_to(90))
	check(game.player.is_on_floor() and act().player_at().z < 0.0, "coming back leads to the wrong gate")
	await end_finale()


## Stands before a thing on the side of the middle and uses it.
func _try(id: String, high: float, off: float) -> Node3D:
	var thing := prop(id)
	var inward := (act().global_position - thing.global_position) * Vector3(1, 0, 1)
	game.player.place(thing.global_position + inward.normalized() * off + Vector3.UP * 0.05, 0.0, 0.0)
	await physics_frames(10)
	await look_at_point(thing.global_position + Vector3.UP * high)
	check(game.player.target != null, "%s can't be reached" % id)
	return thing


func test_paradiso_90_finds() -> void:
	await start_finale(90)
	var planets := await _try("planetary", 1.5, 1.9) as D90Planetary
	var was := planets.angle_of(0)
	await use(game.player.target, "the planets")
	await physics_frames(30)
	check(planets.angle_of(0) > was + 0.1, "the planets don't turn")
	var bell := await _try("bell", 2.2, 1.9) as D90Bell
	await use(game.player.target, "the bell")
	check(bell.swing > 0.0, "the bell doesn't swing")
	var basin := await _try("basin", 1.0, 1.6) as D90Basin
	await use(game.player.target, "the water")
	check(basin.since < 1.0, "no ring on the water")
	await _try("sphere_0", 2.2, 2.0)
	await use(game.player.target, "the sphere")
	var desk := prop("desk")
	game.player.place(desk.to_global(Vector3(0.1, 0.05, 0.95)), 0.0, 0.0)
	await physics_frames(10)
	for node: Node in desk.find_children("*", "Interactable", true, false):
		if node is Document:
			await use(node as Interactable, "the book")
	check(game.player.station != null, "the book can't be read")
	await press(&"leave")
	var dial := prop("sundial") as D90Sundial
	var by_sun := dial.light_at()
	game.player.place(act().to_global(Vector3(0, 0.5, 2.4)), 0.0, 0.0)
	await physics_frames(10)
	await _use(act(), "Taper")
	check(dial.light_at().distance_to(by_sun) > 1.0, "the sundial doesn't follow the taper")
	for i: int in 5:
		var stone := prop("canto_%d" % (i + 10)) as FinaleCanto
		game.player.place(stone.to_global(Vector3(0, 0.1, 1.25)), stone.global_rotation.y, 0.0)
		await physics_frames(20)
		await look_at_point((stone.find_child("Read", true, false) as Node3D).global_position)
		equal(game.player.target, stone.find_child("Read", true, false), "canto %d can't be read" % (i + 10))
	await end_finale()
