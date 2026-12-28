extends "res://tests/test_inferno.gd"
## The flooded swimming hall, B14.


func parts(_test: String) -> Array[String]:
	return []


func test_inferno_is_walked_down(_from := "") -> void:
	pass


func test_both_ways_round_the_bath_are_open() -> void:
	await start_inferno(-14)
	game.player.place(Vector3(5.85, Building.elevation(-14) + 0.05, FOOT), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(9.6, FOOT), Vector2(9.6, 5.2), Vector2(0, 5.2), Vector2(0, 2.6), Vector2(0, 5.2), Vector2(-9.6, 5.2), Vector2(-9.6, 24.6), Vector2(9.6, 24.6), Vector2(9.6, FOOT)])
	await end_inferno()


func test_the_water_can_be_waded_in() -> void:
	await start_inferno(-14)
	game.player.place(Vector3(9.6, Building.elevation(-14) + 0.2, 15.0), 0.0, 0.0)
	await physics_frames(5)
	var bath := game.floors.find_children("*", "Prop", true, false).filter(func(prop: Node) -> bool: return prop is InfernoBath)[0] as InfernoBath
	if await walk_by([Vector2(14.5, 13.0)]):
		var at := bath.to_local(game.player.global_position)
		check(bath.is_water(Vector2(at.x, at.z)), "the water isn't where it is waded in")
		check(absf(at.y) < 0.05, "the bottom isn't at 0 but at %f" % at.y)
		await walk_by([Vector2(9.6, 14.8)])
	await end_inferno()


func test_a_cubicle_door_opens() -> void:
	await start_inferno(-14)
	var row := game.floors.find_child("B14CubiclesEast", true, false)
	check(row != null, "there are no cubicles")
	if row != null:
		var door := row.find_children("*", "Interactable", true, false).filter(func(one: Interactable) -> bool: return one.prompt == "Open the door")[0] as Interactable
		door.used.emit(game.player)
		equal(door.prompt, "Close the door", "the prompt of an open door")
	await end_inferno()
