extends TestSuite
## Sitting down, looking around, using what is in reach, and standing up.


func test_sit_read_and_stand() -> void:
	await start_game()
	var player := game.player
	var sofa := game.floors.floor_root.get_node(^"Generated/Props/Sofa") as Node3D
	var seat := sofa.get_node(^"Seat1") as Seat
	var stood := sofa.to_global(Vector3(-0.4, 0.02, 0.75))
	player.place(stood, 0.0, -0.7)
	await wait_until(func() -> bool: return player.target is Seat, 2.0, "the sofa to be in reach")
	Input.action_press(&"forward") # Still walking when they sit.
	await physics_frames(2)
	player.target.use(player)
	await physics_frames(20)
	check(player.seat != null, "walking up to a seat stood the player straight up again")
	Input.action_release(&"forward")
	await get_tree().create_timer(0.8).timeout
	seat = player.seat
	check(player.camera.global_position.distance_to(seat.eye()) < 0.05, "the eyes are not at the seat")
	seat.use(player)
	check(player.seat == seat, "using the seat again changed something")
	# A magazine on the table in front can be read from here.
	var magazine := game.floors.floor_root.find_children("*", "Magazine", true, false)[0] as Magazine
	magazine.use(player)
	await get_tree().create_timer(0.6).timeout
	check(player.station == magazine, "cannot read while sitting")
	press(&"leave")
	await physics_frames(3)
	check(player.station == null and player.seat == seat, "putting it down should stay seated")
	Input.action_press(&"back")
	await wait_until(func() -> bool: return player.seat == null, 1.0, "standing up")
	Input.action_release(&"back")
	check(seat.sitter == null, "the seat still thinks it is taken")
	check(player.global_position.distance_to(stood) < 0.6, "standing up moved the player")


## One part for each floor, named by its lowest level and its id: "04_aquarium".
func parts(test: String) -> Array[String]:
	var made: Array[String] = []
	if test == "test_every_seat_has_room":
		for stop: Dictionary in Building.stops():
			if int(stop.get("storey", 0)) == 0:
				made.append("%02d_%s" % [stop.level, stop.floor])
	return made


func test_every_seat_has_room(part: String) -> void:
	await start_game()
	var head := SphereShape3D.new()
	head.radius = 0.12
	var total := 0
	var level := part.get_slice("_", 0).to_int()
	await game.floors.load_floor(level)
	await physics_frames(2)
	for node: Node in game.floors.floor_root.find_children("*", "Seat", true, false):
		var seat := node as Seat
		total += 1
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = head
		query.transform = Transform3D(Basis.IDENTITY, seat.eye())
		query.collision_mask = 1
		var hits := game.get_world_3d().direct_space_state.intersect_shape(query)
		# A car is solid to walk into, but there is room inside it.
		hits = hits.filter(func(hit: Dictionary) -> bool: return not (hit.collider as Node).is_in_group(&"hollow"))
		check(hits.is_empty(), "%s: %s has its head in %s" % [part, seat.get_path(),
				"" if hits.is_empty() else str(hits[0].collider)])
		check(not seat.is_processing() and not seat.is_physics_processing(), "an empty seat is doing work")
	check(total > 0, "nowhere to sit")
	game.elevator.place_at(1)
	await game.floors.load_floor(1)
