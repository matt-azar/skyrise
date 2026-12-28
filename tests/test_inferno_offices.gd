extends "res://tests/test_inferno.gd"
## B17 of the new Inferno, the gilded offices: both ways round the shaft, its rings, desks and doors.


func parts(_test: String) -> Array[String]:
	return []


func test_inferno_is_walked_down(_from := "") -> void:
	pass # Only in the parent.


func test_the_offices() -> void:
	await start_inferno(-17)
	var player := game.player
	var high := Building.elevation(-17) + 0.05
	var root := game.floors.floor_root
	player.place(Vector3(-5.85, high, FOOT), 0.0, 0.0)
	await physics_frames(5)
	if await walk_by([Vector2(-9.1, FOOT), Vector2(-9.1, 24.2), Vector2(5.85, 24.2), Vector2(5.85, 22.6)]):
		player.place(Vector3(-5.85, high, FOOT), 0.0, 0.0)
		await physics_frames(5)
		await walk_by([Vector2(-9.0, FOOT), Vector2(-9.0, 6.4), Vector2(9.0, 6.4), Vector2(9.0, 24.2), Vector2(5.85, 24.2), Vector2(5.85, 22.6)])
	# Out through the rings to the walls and round behind the desks, on both sides.
	player.place(Vector3(-9.0, high, 10.95), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(-16.3, 10.95), Vector2(-16.3, 27.45), Vector2(16.3, 27.45), Vector2(16.3, 3.0), Vector2(12.6, 3.0), Vector2(12.6, 24.0), Vector2(12.6, 3.0), Vector2(13.0, 0.4)])
	# A lamp and a drawer.
	var desks := root.find_child("B17DesksWest", true, false) as InfernoB17Desks
	player.place(desks.global_position + desks._places[2] * Vector3(0.0, 0.05, 1.45), 0.0, 0.0)
	await physics_frames(5)
	await use(desks._chains[2], "a lamp's chain")
	check(not desks._lit[2], "the lamp is still lit")
	desks.slide(2, 4)
	await wait_until(func() -> bool: return desks._open[2 * 6 + 4] == 1.0, 3.0, "a drawer to open")
	var state: Variant = desks.capture()
	desks.slide(2, 4)
	desks.pull(2)
	await wait_until(func() -> bool: return desks._open[2 * 6 + 4] == 0.0, 3.0, "the drawer to close")
	await use(desks._grips[2 * 2 + 1], "a drawer")
	check(desks.is_out(2, 3) or desks.is_out(2, 4) or desks.is_out(2, 5), "no drawer on the right opened")
	desks.restore(state)
	check(desks.is_out(2, 4) and not desks._lit[2], "the desk isn't remembered")
	# A door with lead behind it.
	var wall := root.find_child("B17DoorsWest", true, false) as InfernoB17Doors
	player.place(Vector3(-16.3, high, float(wall.spots[2][1])), 0.0, 0.0)
	await physics_frames(5)
	await use(wall._handles[2], "a door on lead")
	await wait_until(func() -> bool: return wall._hinges[2].rotation_degrees.y < -95.0, 3.0, "the door to open")
	# The real office, which is shut until its door is opened.
	var doors := root.find_child("B17DoorsOffice", true, false) as InfernoB17Doors
	var x := float(doors.spots[doors.real][0])
	player.place(Vector3(x, high, 2.8), 0.0, 0.0)
	await physics_frames(5)
	check(player.test_move(player.global_transform, Vector3(0, 0, -2.0)), "the office's door lets the player through")
	await use(doors._handles[doors.real], "the office's door")
	await wait_until(func() -> bool: return not doors._moving.has(doors.real), 3.0, "the office's door to open")
	await walk_by([Vector2(x, 0.4), Vector2(-11.4, -1.6)])
	var radio := root.find_child("B17OfficeRadio", true, false) as InfernoB17Radio
	check(radio.is_on, "the radio is off")
	radio.turn(false)
	check(not radio._speaker.playing, "the radio still plays")
	await walk_by([Vector2(x, 0.4), Vector2(x, 2.8)])
	await end_inferno()
