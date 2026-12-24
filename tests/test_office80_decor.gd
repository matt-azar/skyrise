extends TestSuite
## The posters and desk things of the 1980s office.


func _made(kind: String, values: Dictionary = {}) -> Node3D:
	var made := (load("res://game/props/generated/office80_%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	for key: String in values:
		made.set(key, values[key])
	add_child(made)
	return made


func test_every_picture_on_the_floor_exists() -> void:
	var floor_data: Dictionary = Building.read_json("res://data/floors/office80.json")
	var seen := 0
	for prop: Dictionary in floor_data.props:
		if prop.kind in ["office80_poster", "office80_photo_frame"]:
			seen += 1
			check(ResourceLoader.exists(Office80Poster.FOLDER + str(prop.set.art) + ".webp"), "no picture for %s" % prop.id)
	check(seen >= 12, "only %d pictures" % seen)


func test_calendar_turns_and_remembers() -> void:
	var calendar := _made("wall_calendar")
	calendar.call(&"turn")
	equal(calendar.get(&"page"), 1, "page after one turn")
	var other := _made("wall_calendar")
	other.call(&"restore", calendar.call(&"capture"))
	equal(other.get(&"page"), 1, "remembered page")
	await get_tree().create_timer(0.6).timeout
	calendar.queue_free()
	other.queue_free()
	await get_tree().process_frame


func test_photo_turns_around() -> void:
	var photo := _made("photo_frame")
	photo.call(&"turn")
	check(photo.get(&"turned"), "the photo did not turn")
	await get_tree().create_timer(0.6).timeout
	photo.queue_free()
	await get_tree().process_frame


## Where each piece of the cube is, in the order they were made.
func _places(cube: Node3D) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for piece: Node3D in cube.get(&"_pieces"):
		places.append((piece.position / 0.019).round())
	return places


func test_cube_can_be_solved() -> void:
	var cube := _made("puzzle_cube")
	var other := _made("puzzle_cube")
	other.call(&"restore", cube.call(&"capture"))
	equal(_places(other), _places(cube), "remembered cube")
	for i: int in 14:
		cube.call(&"step")
		await get_tree().create_timer(0.3).timeout
	check(cube.call(&"solved"), "still scrambled")
	var home := 0
	for x: int in [-1, 0, 1]:
		for y: int in [-1, 0, 1]:
			for z: int in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					check(_places(cube)[home].is_equal_approx(Vector3(x, y, z)), "piece %d is out of place" % home)
					check((cube.get(&"_pieces")[home] as Node3D).basis.is_equal_approx(Basis.IDENTITY), "piece %d is twisted" % home)
					home += 1
	cube.queue_free()
	other.queue_free()
	await get_tree().process_frame
