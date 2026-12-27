extends TestSuite
## Floors with several storeys: stairs, landings and an elevator that comes when
## called. Uses the first such floor in data/building.json.


func test_stairs_and_calls_join_storeys() -> void:
	var low := _tall_floor()
	if low == 0:
		return
	await start_game()
	await ride_to(low)
	var player := game.player
	var scene := game.floors.floor_root
	equal(game.floors.base, low, "base level")
	# Stand on the storey above, as if by the stairs.
	var up := Vector3(0, Building.elevation(low + 1) + 0.02, 2.4)
	player.place(up, 0.0, 0.0)
	await wait_until(func() -> bool: return game.floors.level == low + 1, 2.0, "the level to follow the stairs")
	equal(game.floors.floor_root, scene, "floor after changing storey")
	check(Facts.has("floor_entered:%d" % (low + 1)), "arriving by stairs was not announced")
	equal(game.elevator.level, low, "the elevator should stay where it was")
	# Call it up here.
	var button := game.elevator.find_child("Landing%d" % (low + 1), false, false).get_node(^"CallButton/Button") as Interactable
	player.place(up + Vector3(0.6, 0, 0), 0.0, 0.0)
	await physics_frames(3)
	await use(button, "the call button")
	await wait_until(func() -> bool: return game.elevator.is_open() and game.elevator.level == low + 1, 15.0, "the elevator")
	check(player.global_position.distance_to(up) < 1.0, "the player was carried along by an empty elevator")
	# Ride back down without loading anything.
	await ride_to(low)
	equal(game.floors.level, low, "level after riding down")
	equal(game.floors.floor_root, scene, "floor after riding down")
	# A save on an upper storey comes back to it.
	player.place(up)
	await wait_until(func() -> bool: return game.floors.level == low + 1, 2.0, "the level to follow again")
	game.store()
	Save.reset()
	await start_game(false)
	equal(game.floors.level, low + 1, "restored level")
	check(game.player.global_position.distance_to(up) < 0.2, "restored to the wrong place")


func test_every_flight_can_be_walked() -> void:
	var low := _tall_floor()
	if low == 0:
		return
	await start_game()
	await ride_to(low)
	var player := game.player
	var data := Building.read_json("res://data/floors/%s.json" % Building.stop_at(low).floor)
	for flight: Dictionary in data.get("stairs", []):
		var yaw := deg_to_rad(flight.get("yaw", 0.0))
		var way := Vector3.FORWARD.rotated(Vector3.UP, yaw)
		var foot := Vector3(flight.at[0], Building.elevation(low) + flight.get("y", 0.0) + Building.lift(data.id, flight.get("storey", 0)), flight.at[1])
		var top: float = foot.y + flight.rise
		player.place(foot - way * 0.55 + Vector3.UP * 0.02, yaw, 0.0)
		await physics_frames(5)
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return player.global_position.y > top - 0.03, 8.0, "climbing " + flight.id)
		await physics_frames(12)
		Input.action_release(&"forward")
		check(absf(player.global_position.y - top) < 0.05, "%s does not end level with the next floor" % flight.id)
		await physics_frames(10)
		player.yaw = yaw + PI
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return player.global_position.y < foot.y + 0.05, 8.0, "going down " + flight.id)
		Input.action_release(&"forward")
		await physics_frames(10)


## The lowest level of a floor with several storeys, or 0.
func _tall_floor() -> int:
	for stop: Dictionary in Building.stops():
		if int(stop.get("storey", 0)) == 1:
			return int(stop.level) - 1
	return 0
