extends "res://tests/test_inferno.gd"
## The boiler hall, B16.


func parts(_test: String) -> Array[String]:
	return []


func test_inferno_is_walked_down(_from := "") -> void:
	pass


func test_both_ways_round_the_boilers_are_open() -> void:
	await start_inferno(-16)
	game.player.place(Vector3(5.85, Building.elevation(-16) + 0.05, FOOT), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(9.6, FOOT), Vector2(9.6, 5.2), Vector2(0, 5.2), Vector2(0, 2.6), Vector2(0, 5.2), Vector2(-9.6, 5.2), Vector2(-9.6, 24.6), Vector2(9.6, 24.6), Vector2(9.6, FOOT)])
	await end_inferno()


func test_bridges_lead_into_the_wood() -> void:
	await start_inferno(-16)
	game.player.place(Vector3(-9.6, Building.elevation(-16) + 0.2, 11.8), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(-14.3, 11.8), Vector2(-9.6, 11.8), Vector2(-9.6, 20.6), Vector2(-14.3, 20.6), Vector2(-9.6, 20.6), Vector2(-9.6, 24.6), Vector2(-7.6, 24.6), Vector2(-7.6, 28.2), Vector2(-7.6, 24.6), Vector2(5.2, 24.6), Vector2(5.2, 28.2)])
	await end_inferno()


func test_a_fire_door_takes_coal() -> void:
	await start_inferno(-16)
	var boiler := game.floors.find_child("B16Boiler1", true, false)
	check(boiler != null, "there is no boiler")
	if boiler != null:
		var used := boiler.find_children("*", "Interactable", true, false)
		var door := used.filter(func(one: Interactable) -> bool: return one.prompt.ends_with("the fire door"))[0] as Interactable
		var mouth := used.filter(func(one: Interactable) -> bool: return one.prompt == "Throw in the coal")[0] as Interactable
		door.used.emit(game.player)
		equal(door.prompt, "Close the fire door", "the prompt of an open door")
		check(not mouth.enabled, "coal can be thrown in without any")
		var shovel := PlantShovel.new()
		Hands.of(game.player).take(shovel)
		shovel.fill(true)
		await wait_until(func() -> bool: return mouth.enabled, 3.0, "the fire to take coal")
		mouth.used.emit(game.player)
		check(not shovel.full, "the shovel is still full")
	await end_inferno()
