extends "res://tests/test_inferno.gd"
## B15 of the new Inferno, the hall of files: both ways round the shaft, its drawers and its ladders.


func parts(_test: String) -> Array[String]:
	return []


func test_inferno_is_walked_down(_from := "") -> void:
	pass # Only in the parent.


func test_the_hall_of_files() -> void:
	await start_inferno(-15)
	var player := game.player
	var high := Building.elevation(-15) + 0.05
	player.place(Vector3(-5.85, high, FOOT), 0.0, 0.0)
	await physics_frames(5)
	if await walk_by([Vector2(-9.6, FOOT), Vector2(-9.6, 24.0), Vector2(5.85, 24.0), Vector2(5.85, 22.6)]):
		player.place(Vector3(-5.85, high, FOOT), 0.0, 0.0)
		await physics_frames(5)
		await walk_by([Vector2(-9.0, FOOT), Vector2(-9.0, 4.0), Vector2(9.2, 4.0), Vector2(9.2, 24.0), Vector2(5.85, 24.0), Vector2(5.85, 22.6)])
	# Down an aisle on each side, and into the rooms by the elevator.
	for places: Array in [[Vector2(-9.6, 9.95), Vector2(-16.2, 9.95)], [Vector2(9.6, 13.65), Vector2(16.2, 13.65)], [Vector2(-10.4, 2.4), Vector2(-11.0, -2.4)], [Vector2(10.4, 2.4), Vector2(10.6, -2.4)]]:
		var from: Vector2 = places[0]
		player.place(Vector3(from.x, high, from.y), 0.0, 0.0)
		await physics_frames(5)
		var way: Array[Vector2] = [places[1]]
		await walk_by(way)
	var drawers := game.floors.floor_root.find_child("B15Drawers", true, false) as InfernoB15Drawers
	check(drawers != null and drawers._drawers.size() == InfernoB15Drawers.THINGS.size(), "the drawers don't match what lies in them")
	if drawers != null:
		player.place(Vector3(-15.425, high, 9.75), 0.0, 0.0)
		await physics_frames(5)
		await use(drawers._drawers[1].get_meta(&"grip") as Interactable, "a drawer")
		await wait_until(func() -> bool: return drawers._drawers[1].position.z > 0.3, 3.0, "the drawer to open")
		check((drawers._drawers[1].get_meta(&"inside") as Node3D).visible, "nothing lies in the drawer")
		var state: Variant = drawers.capture()
		await use(drawers._drawers[1].get_meta(&"grip") as Interactable, "the drawer again")
		await wait_until(func() -> bool: return drawers._drawers[1].position.z < 0.01, 3.0, "the drawer to close")
		drawers.restore(state)
		check(drawers._drawers[1].position.z > 0.3, "the drawer isn't remembered")
	var ladder := game.floors.floor_root.find_child("B15Ladder1", true, false) as InfernoB15Ladder
	player.place(Vector3(-12.8, high, 6.4), 0.0, 0.0)
	await physics_frames(5)
	await use(ladder._station, "the ladder")
	await physics_frames(40)
	check(player.station == ladder._station, "nobody is on the ladder")
	ladder._station.leave()
	await wait_until(func() -> bool: return player.station == null, 3.0, "to step off")
	await end_inferno()
