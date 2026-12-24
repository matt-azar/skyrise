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
	var last := -1000
	for stop: Dictionary in Building.stops():
		check(int(stop.level) > last, "stops must be in order and unique")
		last = int(stop.level)
		check(last != 0, "there is no level 0")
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
	# An ordinary floor, a sloping one and one with several storeys.
	var floors: PackedStringArray = ["lobby", "theater", "museum"]
	check(_floor_data("theater").rooms.any(func(room: Dictionary) -> bool: return room.has("slope")), "the theater is level")
	check(Building.storeys("museum").size() > 1 and _floor_data("museum").has("stairs"), "the museum has one storey")
	var generator := FloorGenerator.new()
	generator.floors_out = Save.directory.path_join("floors/")
	generator.only = floors
	generator.write_all()
	check(generator.problems.is_empty(), "\n".join(generator.problems))
	# Building is slow, so all of them are edited first and rebuilt once.
	var built: Dictionary[String, String] = {}
	var edited: Dictionary[String, String] = {}
	var props: Dictionary[String, String] = {}
	for id: String in floors:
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


## A fresh clone has no cache, and a cache must not hide what a clone would find.
func test_cache_never_hides_a_stale_scene() -> void:
	var path := Save.directory.path_join("scene.tscn")
	var data := {"material": "plaster", "size": 1.5}
	var cache := SceneCache.new()
	var key := cache.key(data)
	equal(cache.key(data.duplicate()), key, "key of the same data")
	check(cache.key({"material": "plaster", "size": 1.6}) != key, "other data has the same key")
	check(cache.key({"material": "steel", "size": 1.5}) != key, "another material has the same key")
	_write(path, "right")
	check(not cache.is_current(path, key), "a scene nobody built counts as current")
	cache.remember(path, key, "right")
	check(cache.is_current(path, key), "an unchanged scene is built again")
	check(not cache.is_current(path, "other"), "changed data was missed")
	_write(path, "edited by hand")
	check(not cache.is_current(path, key), "an edited scene was missed")
	DirAccess.remove_absolute(path)
	check(not cache.is_current(path, key), "a missing scene was missed")
	# A scene follows the scripts and scenes it is made of.
	var script := Save.directory.path_join("part.gd")
	_write(script, "extends Node\n")
	key = cache.key({"script": script})
	_write(script, "extends Node3D\n")
	cache.files_changed()
	check(cache.key({"script": script}) != key, "a changed script was missed")


## Two computers round lightmap coordinates differently. That alone must not
## rewrite a scene, because it would throw away the floor's baked light.
func test_only_rounding_leaves_a_scene_alone() -> void:
	var generator := FloorGenerator.new()
	generator._load_props()
	var kind := "bench"
	var build := generator._build_prop.bind(kind, generator._props[kind])
	var right := generator._to_text(build.call())
	var path := Save.directory.path_join("bench.tscn")
	var cases: Array[Array] = [
		["rounding", _nudged(right, "attribute_data", 0.0000005), true],
		["a moved lightmap coordinate", _nudged(right, "attribute_data", 0.001), false],
		["a vertex moved 1 mm", _nudged(right, "vertex_data", 0.001), false],
		["a vertex moved by a hair", _nudged(right, "vertex_data", 0.0000005), false],
		["another digit elsewhere", right.replace("[node name=\"Bench\"", "[node name=\"Bench2\""), false],
		["rounding and an edit", _nudged(right, "attribute_data", 0.0000005).replace("\"Model\"", "\"Madel\""), false],
	]
	for case: Array in cases:
		check(case[1] != right, "%s changed nothing" % case[0])
		_write(path, case[1])
		var result: Dictionary[String, String] = {}
		generator._build(result, path, [kind], build)
		equal(result[path] == case[1], case[2], "%s is left alone" % case[0])
		equal(generator._store(path, result[path]), not case[2], "%s is written again" % case[0])
		check(generator.cache.is_current(path, generator.cache.key([kind])), "%s: built again next time" % case[0])
	check(generator.problems.is_empty(), "\n".join(generator.problems))
	equal(DirAccess.get_files_at(path.get_base_dir()).has("bench.tscn"), true, "the scene is there")


## Scene text with the first number of its first such array changed.
func _nudged(text: String, array: String, by: float) -> String:
	var start := text.find("\"%s\": PackedByteArray(\"" % array) + array.length() + 21
	var old := text.substr(start, text.find("\"", start) - start)
	var bytes := Marshalls.base64_to_raw(old)
	bytes.encode_float(0, bytes.decode_float(0) + by)
	return text.replace(old, Marshalls.raw_to_base64(bytes))


func _floor_data(id: String) -> Dictionary:
	return Building.read_json(FloorGenerator.FLOORS + id + ".json")


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
