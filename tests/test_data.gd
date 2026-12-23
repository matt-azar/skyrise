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
	for id: String in FloorGenerator.floor_ids():
		var path := generator.floors_out + id + "/floor.tscn"
		var generated_path := generator.floors_out + id + "/generated.tscn"
		var built := FileAccess.get_file_as_string(generated_path)
		# An edit like one made in the editor: a new node and a hidden prop.
		var scene := (load(path) as PackedScene).instantiate()
		var prop := String(scene.get_node(^"Generated/Props").get_child(0).name)
		scene.free()
		var edited := FileAccess.get_file_as_string(path) \
				+ "\n[node name=\"HandMade\" type=\"Node3D\" parent=\".\"]\n" \
				+ "\n[node name=\"%s\" parent=\"Generated/Props\" index=\"0\"]\n" % prop \
				+ "visible = false\n\n[editable path=\"Generated\"]\n"
		_write(path, edited)
		_write(generated_path, "out of date")
		generator.write_all()
		equal(FileAccess.get_file_as_string(generated_path), built, id + " rebuilt scene")
		equal(FileAccess.get_file_as_string(path), edited, id + " hand edits")
		scene = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
		check(scene.has_node(^"HandMade"), id + " lost a node added by hand")
		var node := scene.get_node(NodePath("Generated/Props/" + prop)) as Node3D
		check(not node.visible, id + " lost a change to a generated prop")
		scene.free()


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
