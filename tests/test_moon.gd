extends MoonSuite
## The moon base's shell: gravity, the airlock, the land, and that nothing of it stays behind.


func test_moon_gravity_comes_and_goes() -> void:
	await enter("Airlock")
	await stand_on(0, 4)
	var player := game.player
	await wait_until(player.is_on_floor, 3.0, "landing")
	var start := player.global_position.y
	var top := [start]
	Input.action_press(&"hop")
	await physics_frames(3)
	Input.action_release(&"hop")
	for i: int in 260:
		await get_tree().physics_frame
		top[0] = maxf(top[0], player.global_position.y)
		if i > 20 and player.is_on_floor():
			break
	# The ceiling is at 2.9 and the player 1.8 tall, so indoors a hop stops short of two meters.
	check(top[0] - start > 0.9, "hopped only %.2f m" % (top[0] - start))
	await game.floors.load_floor(1)
	game.elevator.place_at(1)
	equal(player.gravity, Player.GRAVITY, "gravity in the lobby")
	equal(player.hop, 0.0, "hopping in the lobby")
	check((game.get_node(^"City") as Node3D).visible, "the city is gone")
	check((game.get_node(^"Sky") as WorldEnvironment).environment.resource_path.ends_with("blue_hour.tres"), "the sky stayed black")


func test_moon_airlock_lets_the_player_out_and_in() -> void:
	var lock := await enter("Airlock") as MoonAirlock
	await stand_on(0, 8.75)
	await use(lock.find_children("*", "Interactable", true, false)[0] as Interactable, "the lever")
	check(lock.is_busy, "nothing happened")
	await wait_until(func() -> bool: return not lock.is_busy, 12.0, "the airlock")
	check(base().suited, "no suit")
	Input.action_press(&"back")
	game.player.yaw = 0.0
	await wait_until(func() -> bool: return base().is_outside(), 8.0, "walking out")
	Input.action_release(&"back")
	await physics_frames(60)
	check(absf(game.player.global_position.y - MoonGround.height(game.player.global_position)) < 0.7, "not standing on the ground")
	await stand_on(0, 8.75)
	lock.cycle()
	await wait_until(func() -> bool: return not lock.is_busy, 12.0, "the airlock")
	check(not base().suited, "still in the suit")


func test_moon_ground_is_solid_where_it_looks_it() -> void:
	await enter("Ground")
	for id: String in ["home_pad", "far_pad", "chairs", "earth_set", "well", "golf_tee"]:
		var at := MoonGround.place(id)
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3, at + Vector3.DOWN * 3, 1)
		var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty(), "nothing to stand on at " + id)
	for x: int in range(-240, 241, 60):
		var at := MoonBase.middle + Vector3(x, 0, 187)
		at.y = MoonGround.height(at)
		var hit := game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5, at + Vector3.DOWN * 5, 1))
		check(not hit.is_empty() and absf((hit.position as Vector3).y - at.y) < 0.6, "the ground is elsewhere at x %d" % x)
	check(game.player.get_world_3d() != null, "no world")


## What the building's own walking test can't get to, because the airlock is shut.
func test_moon_everything_outside_can_be_reached() -> void:
	await enter("Ground")
	var space := game.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = 1.6
	for prop: Node in get_tree().get_nodes_in_group(MoonBase.OUT_HERE):
		for node: Node in prop.find_children("*", "Area3D", true, false):
			var station := node as ActivityStation
			if station == null or station.has_meta(&"inside"): # In something that is climbed into.
				continue
			var found := false
			for i: int in 48:
				var away := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0)) * (0.8 + 0.35 * (i / 16))
				if away.dot(station.global_basis.z) <= 0.0:
					continue
				var spot := station.global_position + away
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.6, spot + Vector3.DOWN * 2.6, 1))
				if hit.is_empty():
					continue
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = body
				query.collision_mask = 1
				query.transform.origin = (hit.position as Vector3) + Vector3.UP * 0.98
				if space.intersect_shape(query, 1).is_empty():
					found = true
					break
			check(found, "nobody can stand at %s" % station.station_key())
