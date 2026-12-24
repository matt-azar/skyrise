extends TestSuite
## What joins the basement's sections: the stairs that swap one for another, and
## the power.


func parts(test: String) -> Array[String]:
	var made: Array[String] = []
	if test == "test_basement_stairs_match":
		for stop: Dictionary in Building.stops():
			if int(stop.level) < 0 and int(stop.get("storey", 0)) == 0:
				made.append(String(stop.floor))
	return made


## Every stair stands at the same place in the section it leads to.
func test_basement_stairs_match(part: String) -> void:
	var here := _stairs_of(part)
	check(not here.is_empty(), "%s has no stairs to another section" % part)
	for id: String in here:
		var there: Dictionary = _stairs_of(String(Building.stop_at(here[id].leads_to).floor))
		check(there.has(id), "%s: %s leads nowhere" % [part, id])
		if there.has(id):
			check((there[id].at as Vector3).distance_to(here[id].at) < 0.001 and is_equal_approx(there[id].yaw, here[id].yaw),
					"%s: %s is at %s here and %s there" % [part, id, here[id].at, there[id].at])


# At real speed: the section is read on another thread.
func test_basement_stairs_swap_the_floor() -> void:
	await start_game()
	await ride_to(-2)
	var player := game.player
	var stair := game.floors.floor_root.get_node(^"Generated/Props/StairNear2") as BasementStair
	var door := stair.get_node(^"Door") as Door
	var origin := stair.global_position
	check(stair.upper, "the garage is above")
	door.open(null, true)
	await _walk(origin + Vector3(0, 0, 1.0), [origin + Vector3(0, 0, -0.75), origin + Vector3(-0.7, 0, -1.2), origin + Vector3(-0.7, -2, -5.3)])
	await wait_until(func() -> bool: return game.floors.level == -3 and not Basement.of(game.floors.floor_root).crossing, 30.0, "the freight section")
	equal(game.elevator.level, -3, "the elevator's level")
	check(absf(player.global_position.y - origin.y + 2.0) < 0.1, "the player fell to %s" % (player.global_position.y - origin.y))
	await _walk(player.global_position, [origin + Vector3(0.7, -2, -5.3), origin + Vector3(0.7, -4, -0.75)])
	stair = game.floors.floor_root.get_node(^"Generated/Props/StairNear2") as BasementStair
	check(not stair.upper, "freight is below")
	(stair.get_node(^"Door") as Door).open(null, true)
	await _walk(player.global_position, [origin + Vector3(0, -4, -0.6), origin + Vector3(0, -4, 1.0)])
	check(absf(player.global_position.y - Building.elevation(-3)) < 0.1, "not standing on the freight level")
	equal(game.floors.level, -3, "level after leaving the stairs")
	# And back up, turning round half way once.
	await _walk(player.global_position, [origin + Vector3(0, -4, -0.6), origin + Vector3(0.7, -4, -1.2), origin + Vector3(0.7, -2, -5.3)])
	await wait_until(func() -> bool: return game.floors.level == -2, 30.0, "the garage")
	await _walk(player.global_position, [origin + Vector3(0.7, -4, -0.75)])
	await wait_until(func() -> bool: return game.floors.level == -3, 30.0, "freight after turning back")


## The section comes in pieces around the stairs, so its door waits for the last one.
# At real speed: the section is read on another thread.
func test_basement_stairs_come_first() -> void:
	await start_game()
	await ride_to(-2)
	var floors := game.floors
	var origin := (floors.floor_root.get_node(^"Generated/Props/StairNear2") as Node3D).global_position
	game.player.place(origin + Vector3(0, 0.02, -0.75), 0.0, 0.0)
	await physics_frames(5)
	game.player.place(origin + Vector3(-0.7, -1.98, -5.3), 0.0, 0.0)
	var seen: Array[String] = []
	var look := func() -> void:
		if floors.level != -3 or floors.is_complete:
			return
		var stair := floors.floor_root.get_node_or_null(^"Generated/Props/StairNear2") as BasementStair
		if stair == null or not stair.can_process():
			seen.append("no stairs")
			return
		var door := stair.get_node(^"Door") as Door
		if door.is_open:
			seen.append("the door is open")
		elif seen.is_empty():
			seen.append("waiting")
			door._on_used(game.player)
	get_tree().process_frame.connect(look)
	await wait_until(func() -> bool: return floors.level == -3 and floors.is_complete, 30.0, "freight")
	get_tree().process_frame.disconnect(look)
	equal(seen, ["waiting"] as Array[String], "while the section came in")
	check(absf(game.player.global_position.y - origin.y + 2.0) < 0.1, "the player fell")
	var door := floors.floor_root.get_node(^"Generated/Props/StairNear2/Door") as Door
	await wait_until(func() -> bool: return door.is_open, 5.0, "the door to open once it can")
	equal(floors.floor_root.get_node(^"Generated/Props/StairNear2").process_mode, Node.PROCESS_MODE_INHERIT, "the stairs' process mode")
	var unseen := _unseen()
	await floors.load_floor(-2)
	await floors.load_floor(-3)
	equal(unseen, _unseen(), "hidden after the stairs, and after a ride")


func test_basement_power_goes_off_and_returns_upstairs() -> void:
	await start_game()
	await ride_to(-1)
	var root := game.floors.floor_root
	var basement := Basement.of(root)
	var light := root.get_node(^"Generated/Lights").get_child(0) as Light3D
	var before := light.light_energy
	check(basement.power() and before > 0.0, "the power is off to begin with")
	check(not (game.get_node(^"City") as Node3D).visible, "the city is drawn underground")
	basement.set_power(false)
	equal(light.light_energy, 0.0, "light without power")
	basement.set_power(true)
	equal(light.light_energy, before, "light with power again")
	basement.set_power(false)
	await ride_to(1)
	check(basement.power(), "the lobby stays dark")
	check((game.get_node(^"City") as Node3D).visible, "the city is missing")


func _unseen() -> Array[String]:
	var found: Array[String] = []
	for group: Node in game.floors.floor_root.get_node(^"Generated").get_children():
		for node: Node in group.get_children():
			if node is Node3D and not (node as Node3D).visible:
				found.append(String(node.name))
	return found


func _stairs_of(id: String) -> Dictionary:
	var made := {}
	var data := Building.read_json("res://data/floors/%s.json" % id)
	var base := Building.elevation(int(Building.storeys(id)[0].level))
	for prop: Dictionary in data.props:
		if prop.kind == "basement_stair":
			var y: float = base + Building.lift(id, prop.get("storey", 0)) + prop.get("y", 0.0)
			made[prop.id] = {"at": Vector3(prop.at[0], y, prop.at[1]), "yaw": float(prop.get("yaw", 0.0)), "leads_to": int(prop.set.leads_to)}
	return made


## Walks with the keys, straight from point to point.
func _walk(from: Vector3, path: Array[Vector3]) -> void:
	game.player.place(from + Vector3.UP * 0.02)
	Input.action_press(&"forward")
	for point: Vector3 in path:
		await wait_until(func() -> bool:
			var way := point - game.player.global_position
			game.player.yaw = atan2(-way.x, -way.z)
			return Vector2(way.x, way.z).length() < 0.15, 12.0, "walking to %s from %s" % [point, game.player.global_position])
	Input.action_release(&"forward")
	await physics_frames(5)
