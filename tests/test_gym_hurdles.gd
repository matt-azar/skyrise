extends TestSuite
## The hurdles of the running track on level 20.


func _hurdles() -> GymHurdles:
	return game.floors.floor_root.get_node(^"Generated/Props/S2TrainingHurdles") as GymHurdles


func _go(at: Vector2, yaw := 0.0) -> void:
	if game == null:
		await start_on(20)
	game.player.place(Vector3(at.x, Building.elevation(20) + 0.03, at.y), yaw, 0.0)
	await settle()


func test_gym_hurdles_lever() -> void:
	await _go(Vector2(3.7, 11.7), PI)
	var hurdles := _hurdles()
	var lever := hurdles.find_children("*", "GymOffer", true, false)[0] as GymOffer
	await use(lever, "the lever")
	check(hurdles.is_out, "the lever did nothing")
	check(hurdles.angle_of(9) > 1.5, "the last hurdle did not wait for the others")
	await wait_until(func() -> bool: return absf(hurdles.angle_of(0)) < 0.05 and absf(hurdles.angle_of(9)) < 0.05, 12.0, "the hurdles to swing out")
	await _go(Vector2(5.0, 14.1), -PI / 2.0)
	await wait_until(func() -> bool: return game.player.hop > 0.0, 2.0, "the player to be able to jump")
	await _go(Vector2(5.0, 11.0))
	await wait_until(func() -> bool: return game.player.hop == 0.0, 2.0, "the jumping to end off the track")
	var state: Dictionary = JSON.parse_string(JSON.stringify(hurdles.capture()))
	hurdles.swing(false)
	hurdles.restore(state)
	check(hurdles.is_out and hurdles.angle_of(4) == 0.0, "the hurdles forgot that they were out")


## Runs a real lap and jumps every hurdle but one.
func test_gym_hurdles_lap() -> void:
	await _go(Vector2(-3.0, 14.1), -PI / 2.0)
	var hurdles := _hurdles()
	var state := hurdles.capture()
	state["out"] = true
	hurdles.restore(state)
	var track := GymTrack.of(game.player)
	var player := game.player
	await wait_until(track.is_physics_processing, 2.0, "the track to notice")
	await wait_until(hurdles.is_physics_processing, 2.0, "the hurdles to notice")
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	var deadline := Time.get_ticks_msec() + 90000
	var most := 0.0
	while track.laps == 0 and Time.get_ticks_msec() < deadline:
		var spot := Vector2(player.global_position.x, player.global_position.z)
		var along := GymTrackPath.along_of(spot)
		var to := GymTrackPath.at(along + 1.4, 0.7)
		player.yaw = atan2(-(to.x - spot.x), -(to.z - spot.y))
		var is_near := false
		for i: int in GymHurdles.PLACES.size():
			var gap := GymHurdles.PLACES[i] - along
			is_near = is_near or (i != 4 and gap > 0.9 and gap < 1.7)
		if is_near:
			Input.action_press(&"hop")
		else:
			Input.action_release(&"hop")
		most = maxf(most, absf(hurdles.angle_of(4)))
		await get_tree().physics_frame
	for action: StringName in [&"forward", &"sprint", &"hop"]:
		Input.action_release(action)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	equal(track.laps, 1, "laps")
	equal(hurdles.best_cleared, 9, "hurdles cleared")
	check(most > 1.0, "the hurdle that was hit did not swing away")
	check(hurdles.best > 22.0 and hurdles.best < 40.0, "the lap took %.1f" % hurdles.best)
