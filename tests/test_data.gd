extends TestSuite
## Data files, the schema checker and the floor generator.


func test_generated_scenes_match_data() -> void:
	var generator := FloorGenerator.new()
	var stale := generator.stale()
	check(generator.problems.is_empty(), "\n".join(generator.problems))
	check(stale.is_empty(), "run scripts/generate: %s" % ", ".join(stale))


func test_building_data_is_valid() -> void:
	var schema := Building.read_json("res://data/schema/building.schema.json")
	var problems := SchemaCheck.check(Building.data(), schema)
	check(problems.is_empty(), "\n".join(problems))
	var last := 0
	for stop: Dictionary in Building.stops():
		check(int(stop.level) > last, "stops must be in order and unique")
		last = int(stop.level)
		check(ResourceLoader.exists(Building.scene_path(stop.floor)), "no scene for " + stop.floor)
	check(not Building.stop_at(int(Building.data().start.level)).is_empty(), "start is not a stop")


func test_bad_data_is_rejected() -> void:
	var schema := Building.read_json("res://data/schema/floor.schema.json")
	var good := Building.read_json("res://data/floors/office.json")
	equal(SchemaCheck.check(good, schema).size(), 0, "problems in the office")
	var cases: Dictionary[String, Callable] = {
		"missing key": func(floor_data: Dictionary) -> void: floor_data.erase("rooms"),
		"unknown key": func(floor_data: Dictionary) -> void: floor_data["colour"] = 1,
		"bad id": func(floor_data: Dictionary) -> void: floor_data.rooms[0].id = "Big Room",
		"short rect": func(floor_data: Dictionary) -> void: floor_data.rooms[0].rect.pop_back(),
		"wrong type": func(floor_data: Dictionary) -> void: floor_data.height = "tall",
		"bad kind": func(floor_data: Dictionary) -> void: floor_data.walls[4].openings[0].kind = "hole",
	}
	for id: String in cases:
		var bad := good.duplicate(true)
		cases[id].call(bad)
		check(SchemaCheck.check(bad, schema).size() > 0, id + " was accepted")


func test_rebuild_keeps_hand_edits() -> void:
	var generator := FloorGenerator.new()
	generator.floors_out = Save.directory.path_join("floors/")
	generator.write_all()
	check(generator.problems.is_empty(), "\n".join(generator.problems))
	# Building every floor is slow, so all of them are edited first and rebuilt once.
	var built: Dictionary[String, String] = {}
	var edited: Dictionary[String, String] = {}
	var props: Dictionary[String, String] = {}
	for id: String in FloorGenerator.floor_ids():
		var path := generator.floors_out + id + "/floor.tscn"
		var generated_path := generator.floors_out + id + "/generated.tscn"
		built[id] = FileAccess.get_file_as_string(generated_path)
		# An edit like one made in the editor: a new node and a hidden prop.
		var scene := (load(path) as PackedScene).instantiate()
		props[id] = String(scene.get_node(^"Generated/Props").get_child(0).name)
		scene.free()
		edited[id] = FileAccess.get_file_as_string(path) \
				+ "\n[node name=\"HandMade\" type=\"Node3D\" parent=\".\"]\n" \
				+ "\n[node name=\"%s\" parent=\"Generated/Props\" index=\"0\"]\n" % props[id] \
				+ "visible = false\n\n[editable path=\"Generated\"]\n"
		_write(path, edited[id])
		_write(generated_path, "out of date")
	generator.write_all()
	for id: String in built:
		var path := generator.floors_out + id + "/floor.tscn"
		equal(FileAccess.get_file_as_string(generator.floors_out + id + "/generated.tscn"), built[id], id + " rebuilt scene")
		equal(FileAccess.get_file_as_string(path), edited[id], id + " hand edits")
		var scene := (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
		check(scene.has_node(^"HandMade"), id + " lost a node added by hand")
		var node := scene.get_node(NodePath("Generated/Props/" + props[id])) as Node3D
		check(not node.visible, id + " lost a change to a generated prop")
		scene.free()


func test_sloped_floors_match_the_ground_props_stand_on() -> void:
	var cases: Array[Dictionary] = [
		{"axis": "z", "from": 4.5, "to": -8.5, "drop": 1.6},
		{"axis": "z", "from": -10.0, "to": 6.0, "drop": 0.8},
		{"axis": "x", "from": 10.0, "to": 18.0, "drop": 1.0},
		{"axis": "x", "from": 20.0, "to": 8.0, "drop": 2.0},
	]
	for slope: Dictionary in cases:
		var room := {"id": "ramp", "rect": [8.0, -15.0, 20.0, 8.5], "floor": "carpet", "ceiling": "ceiling", "slope": slope}
		var generator := FloorGenerator.new()
		var made := Node3D.new()
		generator._build_room(made, room, 6.0)
		add_child(made)
		await physics_frames(2)
		var space := made.get_world_3d().direct_space_state
		for x: float in [8.5, 11.0, 14.0, 17.0, 19.5]:
			for z: float in [-14.0, -9.0, -3.0, 2.0, 8.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 1, z), Vector3(x, -5, z)))
				check(not hit.is_empty(), "a hole at %s, %s" % [x, z])
				if not hit.is_empty():
					var height: float = hit.position.y
					check(absf(height - FloorGenerator.ground_at([room], Vector2(x, z))) < 0.002,
							"%s: the floor at %s, %s is at %.3f" % [slope, x, z, height])
		made.free()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
