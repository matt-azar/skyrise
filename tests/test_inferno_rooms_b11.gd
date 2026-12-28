extends FinaleSuite
## B11 of the new Inferno: both ways round the shaft, into the rooms, and a door that is answered.

const FOOT := 10.9 ## Z of the landing where the stairs from above end.


func start_inferno(level: int) -> void:
	Building.with_next = true
	await start_finale(level)


func end_inferno() -> void:
	await end_finale()
	Building.with_next = false


## Walks straight to places on the plan, one after another.
func walk_by(places: Array[Vector2], seconds := 14.0) -> bool:
	var player := game.player
	for place: Vector2 in places:
		Input.action_press(&"forward")
		var left := ceili(seconds * Engine.physics_ticks_per_second)
		while Vector2(player.global_position.x, player.global_position.z).distance_to(place) > 0.35:
			var way := place - Vector2(player.global_position.x, player.global_position.z)
			player.yaw = atan2(-way.x, -way.y)
			await get_tree().physics_frame
			left -= 1
			if left <= 0:
				Input.action_release(&"forward")
				check(false, "stuck at %s on the way to %s, on %d" % [player.global_position, place, game.floors.level])
				return false
	Input.action_release(&"forward")
	return true


func test_b11_is_walked_both_ways() -> void:
	await start_inferno(-11)
	game.player.place(Vector3(-5.85, Building.elevation(-11) + 0.05, FOOT), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(-9.6, FOOT), Vector2(-9.6, 5.0), Vector2(9.6, 5.0), Vector2(9.6, 24.6), Vector2(-9.6, 24.6), Vector2(-9.6, FOOT)], 20.0)
	# Into a bedroom, the corner with the lovers, the suite and the bathroom.
	await walk_by([Vector2(-10.6, 13.3), Vector2(-14.6, 13.3), Vector2(-10.6, 13.3), Vector2(-9.6, 22.0), Vector2(-15.2, 23.0), Vector2(-9.6, 22.0), Vector2(-9.6, 4.0), Vector2(-10.7, 3.0), Vector2(-10.7, -1.0), Vector2(-10.7, 3.0), Vector2(-9.6, 5.0), Vector2(9.6, 5.0), Vector2(10.7, 3.0), Vector2(10.7, -0.4)], 20.0)
	equal(game.floors.level, -11, "the level")
	await end_inferno()


func test_b11_doors_are_answered() -> void:
	await start_inferno(-11)
	var doors := prop("b11_doors") as InfernoDoors
	check(doors != null, "no doors")
	var knocks := doors.find_children("*", "Interactable", true, false)
	equal(knocks.size(), InfernoDoors.SHUT.size(), "doors to knock at")
	game.player.place(Vector3(-11.9, Building.elevation(-11) + 0.05, 8.5), 0.0, 0.0)
	await physics_frames(3)
	await use(knocks[0] as Interactable, "a shut door")
	equal(doors.answered, [0] as Array[int], "who answered")
	var wind := prop("b11_wind") as InfernoWind
	equal(wind.find_children("*", "MultiMeshInstance3D", true, false).size(), 4, "kinds of things in the wind")
	await end_inferno()
