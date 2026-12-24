extends TestSuite
## The balloon that is on every liminal floor.

const FLOORS: Array[String] = ["yellow", "airport", "school", "suburb", "reststop", "waiting"]


func parts(test: String) -> Array[String]:
	return FLOORS if test == "test_liminal_balloon_has_places" else [] as Array[String]


func test_liminal_balloon_has_places(part: String) -> void:
	var balloon := await _arrive(part)
	check(balloon.place >= 0, "the balloon is nowhere")
	for i: int in balloon.spots.size():
		check(balloon.rest(i) != Vector3.INF, "no room for the balloon at %s" % [balloon.spots[i]])


func test_liminal_balloon_comes_along() -> void:
	var balloon := await _arrive("waiting")
	var grip := balloon.find_children("*", "Interactable", true, false)[0] as Interactable
	game.player.place(grip.global_position * Vector3(1, 0, 1) + Vector3(0, Building.elevation(74) + 0.02, 1.2))
	await use(grip, "the balloon")
	check(Hands.has(game, LiminalBalloon.ID), "the balloon was not taken")
	var next := await _arrive("yellow", false)
	equal(next.place, -1, "places used while it is carried")
	game.player.place(Vector3(0, Building.elevation(13) + 0.02, 3.2), PI, 0.0)
	await settle()
	await press(Hands.USE)
	check(not Hands.has(game, LiminalBalloon.ID), "the balloon was not let go")
	var loose := game.find_children("*", "Dropped", true, false)
	if loose.is_empty(): # An inner class may not be found by its name.
		loose = game.floors.floor_root.find_children("Dropped*", "RigidBody3D", true, false)
	equal(loose.size(), 1, "loose balloons")
	var from := (loose[0] as Node3D).global_position.y
	await physics_frames(120)
	check((loose[0] as Node3D).global_position.y > from + 0.1, "the balloon does not rise")


func _arrive(id: String, fresh := true) -> LiminalBalloon:
	if fresh:
		await start_game()
	var level := int(Building.storeys(id)[0].level)
	await game.floors.load_floor(level)
	game.elevator.place_at(level)
	await physics_frames(10)
	return game.floors.floor_root.get_node(^"Generated/Props/LiminalBalloon") as LiminalBalloon
