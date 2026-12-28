extends FinaleSuite
## The new Inferno: nine stories round a shaft, walked down by the stairs. See tools/floors/inferno.

const HEAD := 21.2 ## Z of the landings where a flight starts, and where it ends.
const FOOT := 10.9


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


func parts(test: String) -> Array[String]:
	var result: Array[String] = []
	if test == "test_inferno_is_walked_down":
		result.assign(["-10", "-12", "-14", "-16"])
	return result


## Two levels in each part: half round the gallery, down a flight, and again.
func test_inferno_is_walked_down(from: String) -> void:
	var level := int(from)
	await start_inferno(level)
	check(not game.elevator.is_open() and game.elevator.held, "the elevator doesn't stay shut")
	for i: int in 2:
		var side := -1.0 if level % 2 == 0 else 1.0 # Where the flight down from here is.
		var x := side * 5.85
		if i == 0:
			game.player.place(Vector3(-side * 5.85, Building.elevation(level) + 0.05, FOOT if level < -10 else 6.0), 0.0, 0.0)
			await physics_frames(5)
		var out := -side * 9.6
		if not await walk_by([Vector2(out, FOOT if level < -10 else 6.0), Vector2(out, 24.6), Vector2(x, 24.6), Vector2(x, HEAD), Vector2(x, FOOT)]):
			break
		level -= 1
		if level == -18:
			equal(game.floors.level, -17, "the level on the last landing")
			if not await walk_by([Vector2(side * 8.15, FOOT), Vector2(side * 8.15, 22.0)]):
				break
		await physics_frames(5)
		equal(game.floors.level, level, "the level at the foot of the stairs")
	if level == -18:
		await wait_until(func() -> bool: return game.elevator.is_open(), 6.0, "the elevator at the bottom")
		equal(game.elevator.level, -18, "where the elevator is")
		if await walk_by([Vector2(11.0, 22.0), Vector2(11.0, 5.0), Vector2(0, 4.0), Vector2(0, 0.1)]):
			_keep(Finale.SHORE)
			await use(game.elevator.get_node(^"Panel/Single/Stop80") as Interactable, "the only button")
			await wait_until(func() -> bool: return game.floors.level == Finale.SHORE and game.elevator.is_open(), 60.0, "the ride to 80")
	await end_inferno()
