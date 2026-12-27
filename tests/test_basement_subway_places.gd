extends TestSuite
## The abandoned subway's stairs, the company's model of the line and the lamp
## over the black water.

const FLOOR := -7
const HERE := "Generated/Props/"


func _prop(id: String) -> Node3D:
	return game.floors.floor_root.get_node(HERE + id.to_pascal_case()) as Node3D


func _load_again() -> void:
	game.store()
	await start_game(false)
	await physics_frames(4)


## Walks in a straight line and says how near the player came, up or down included.
func _miss(from: Vector3, to: Vector3) -> float:
	game.player.place(from + Vector3.UP * 0.03)
	await physics_frames(3)
	var event := InputEventAction.new()
	event.action = &"forward"
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var player := game.player
	for i: int in 420:
		if Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() < 0.25:
			break
		look_at_point(Vector3(to.x, player.camera.global_position.y, to.z))
		await physics_frames(1)
	event = event.duplicate() as InputEventAction
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await physics_frames(3)
	return player.global_position.distance_to(to)


## Every flight can be walked down and up again.
func test_basement_subway_stairs_can_be_walked() -> void:
	await start_on(FLOOR)
	var base := Vector3.UP * Building.elevation(FLOOR)
	var flights: Dictionary[String, Array] = {
		"gallery west": [Vector3(-12.8, 0, 15), Vector3(-20.0, -3, 15)],
		"gallery east": [Vector3(12.8, 0, 15), Vector3(20.0, -3, 15)],
		"workshop north": [Vector3(-41, -3, 20), Vector3(-45, -4.1, 20)],
		"workshop south": [Vector3(-41, -3, 32), Vector3(-45, -4.1, 32)],
		"pit east": [Vector3(-56.5, -4.1, 27.95), Vector3(-61, -5.4, 27.95)],
		"pit west": [Vector3(-76.5, -4.1, 27.95), Vector3(-72, -5.4, 27.95)],
	}
	for data: Dictionary in Building.read_json("res://data/floors/basement_subway.json").props:
		if String(data.kind) == "subway_tunnel_steps":
			var tunnel := _prop(data.id)
			flights[data.id] = [tunnel.to_global(Vector3(-1.75, 1.1, -1.9)) - base, tunnel.to_global(Vector3(0.85, 0.03, -1.9)) - base]
			# And off the landing, onto the track.
			var off := await _miss(tunnel.to_global(Vector3(0.85, 0.03, -1.9)), tunnel.to_global(Vector3(0.85, 0.05, -1.05)))
			check(off < 0.5, "from the landing of %s to the track: %.2f m away" % [data.id, off])
	check(flights.size() > 6, "there are steps in the tunnels")
	for id: String in flights:
		var top: Vector3 = flights[id][0] + base
		var foot: Vector3 = flights[id][1] + base
		var down := await _miss(top, foot)
		check(down < 0.4, "down %s: %.2f m away, at %s" % [id, down, game.player.global_position - base])
		var up := await _miss(foot, top)
		check(up < 0.4, "up %s: %.2f m away, at %s" % [id, up, game.player.global_position - base])


func test_basement_subway_model_of_the_line() -> void:
	await start_on(FLOOR)
	var table := _prop("company_model")
	game.player.place(table.to_global(Vector3(0.3, 0.03, 2.2)))
	await physics_frames(3)
	await use(table.get_node(^"Lever") as Interactable, "the lever")
	check(bool(table.get("running")), "the car runs")
	var pull := table.get_node(^"Pull") as Interactable
	await wait_until(func() -> bool: return float(table.get("_s")) > SubwayLine.STOPS[&"tallow"] - 60.0, 30.0, "the car to come round")
	table.call("work_lever")
	pull.use(game.player)
	check(not bool(table.get("is_open")), "the drawer is locked between stations")
	table.call("work_lever")
	await wait_until(func() -> bool: return float(table.get("_s")) > SubwayLine.STOPS[&"tallow"] - 10.0, 30.0, "Tallow Street")
	table.call("work_lever")
	await wait_until(func() -> bool: return table.call("standing_at") == &"tallow", 6.0, "the car to stop there")
	await use(pull, "the drawer")
	check(bool(table.get("is_open")), "the drawer opens")
	await get_tree().create_timer(0.8).timeout
	await use(table.get_node(^"Drawer/Pass") as Interactable, "the pass")
	check(Hands.has(game.player, "subway_pass"), "the pass is in hand")
	await use(table.get_node(^"Drawer/Letter") as Interactable, "the letter")
	await press(&"leave")
	await get_tree().create_timer(0.8).timeout
	await _load_again()
	table = _prop("company_model")
	check(bool(table.get("is_open")), "the drawer is open after loading")
	check(not bool(table.get("has_pass")), "the pass is gone after loading")
	equal(table.call("standing_at"), &"tallow", "where the car stands after loading")


func test_basement_subway_inspection_lamp() -> void:
	await start_on(FLOOR)
	var lamp := _prop("inspection_lamp")
	var ground := Building.elevation(FLOOR) - 2.97
	game.player.place(Vector3(lamp.global_position.x + 0.2, ground, lamp.global_position.z + 1.15))
	await physics_frames(3)
	await use(lamp.get_node(^"Switch") as Interactable, "the lamp")
	check(bool(lamp.get("is_on")), "the lamp is lit")
	var beam := lamp.find_children("*", "SpotLight3D", true, false)[0] as SpotLight3D
	var ways: Array[Vector3] = []
	for spot: Vector3 in [Vector3(207, -4.75, 56), Vector3(219, -4.75, 56)] as Array[Vector3]:
		look_at_point(spot + Vector3.UP * Building.elevation(FLOOR))
		await get_tree().create_timer(1.2).timeout
		ways.append(-beam.global_basis.z)
	check(ways[0].x < -0.1 and ways[1].x > 0.1, "the beam follows the eyes: %s" % [ways])
	check(ways[0].y < -0.1 and ways[0].z > 0.5, "it points down at the water: %s" % ways[0])
	await _load_again()
	check(bool(_prop("inspection_lamp").get("is_on")), "still lit after loading")
