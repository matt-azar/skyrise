extends TestSuite
## Doors between rooms.


func test_doors_open_to_their_free_side() -> void:
	await start_on(30)
	var door := (load("res://game/core/door.tscn") as PackedScene).instantiate() as Door
	var far := Vector3(0, 60, 0) # Out of everything's way.
	door.position = far
	game.floors.floor_root.add_child(door)
	await settle()
	var player_side := door.to_global(Vector3(0, 0, 1))
	door.open(player_side, true)
	var usual := signf(float(door.capture()))
	check(usual != 0.0, "the door stays shut")
	door.close(true)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 2, 0.3)
	shape.shape = box
	body.add_child(shape)
	# In front of it on the side it opened to, which a positive angle leaves behind.
	body.position = far + Vector3(0, 1, -0.6 * usual)
	game.floors.floor_root.add_child(body)
	await settle()
	door.open(player_side, true)
	equal(signf(float(door.capture())), -usual, "the side it opens to with a crate in the way")
