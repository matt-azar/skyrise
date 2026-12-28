extends FinaleSuite
## B12 of the new Inferno: both ways round the shaft, into the rooms, and the kitchen's doors and bell.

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


func test_b12_is_walked_both_ways() -> void:
	await start_inferno(-12)
	game.player.place(Vector3(5.85, Building.elevation(-12) + 0.05, FOOT), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(9.6, FOOT), Vector2(9.6, 5.0), Vector2(-9.6, 5.0), Vector2(-9.6, 24.6), Vector2(9.6, 24.6), Vector2(9.6, FOOT)], 20.0)
	# Both rooms, the hound, the doors behind it, and the head of the next flight.
	await walk_by([Vector2(9.6, 3.0), Vector2(13.1, 3.0), Vector2(13.1, -0.2), Vector2(13.1, 3.0), Vector2(9.6, 4.6), Vector2(-9.6, 4.6), Vector2(-13.1, 3.0), Vector2(-13.1, 0.0), Vector2(-13.1, 3.0), Vector2(-9.6, 5.0), Vector2(-9.6, 22.6), Vector2(-16.4, 22.6), Vector2(-9.6, 22.6), Vector2(-9.6, 24.6), Vector2(-5.85, 24.6), Vector2(-5.85, 22.6)], 20.0)
	equal(game.floors.level, -12, "the level")
	await end_inferno()


func test_b12_kitchen_answers() -> void:
	await start_inferno(-12)
	var kitchen := prop("b12_kitchen") as InfernoKitchen
	check(kitchen != null, "no kitchen")
	var handles := kitchen.find_children("*", "Interactable", true, false)
	equal(handles.size(), 3, "two doors and a bell")
	game.player.place(kitchen.to_global(Vector3(0.4, 0.05, 1.3)), 0.0, 0.0)
	await physics_frames(3)
	await use(handles[0] as Interactable, "a kitchen door")
	game.player.place(kitchen.to_global(Vector3(1.7, 0.05, 1.7)), 0.0, 0.0)
	await physics_frames(3)
	await use(handles[2] as Interactable, "the bell")
	equal(kitchen.rings, 1, "rings")
	var rain := prop("b12_rain") as InfernoRain
	equal(rain.find_children("*", "MultiMeshInstance3D", true, false).size(), 3, "drops, splashes and flames")
	await end_inferno()
