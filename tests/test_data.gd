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


## The stamp on a scene must be right on every computer and never hide a stale scene.
func test_scenes_are_rebuilt_only_when_they_should_be() -> void:
	var generator := FloorGenerator.new()
	generator._load_props()
	var bench: Dictionary = generator._props["meeting_table"]
	var right := _built(generator, bench, "")
	var body := Building.without_stamp(right)
	var key := right.get_slice("\n", 1).trim_prefix(Building.STAMP).get_slice(" as ", 0)
	var other_packing := _nudged(body, "attribute_data", 0.25)
	equal(_built(generator, bench, right), "", "an unchanged scene")
	equal(_built(generator, bench, SceneStamp.stamped(other_packing, key)), "", "another computer's packing")
	equal(_built(generator, bench, other_packing), SceneStamp.stamped(other_packing, key), "packing without a stamp")
	equal(_built(generator, bench, SceneStamp.stamped(other_packing, "old")), SceneStamp.stamped(other_packing, key), "packing with an old stamp")
	equal(_built(generator, bench, _nudged(right, "attribute_data", 0.25)), right, "a lightmap edited by hand")
	equal(_built(generator, bench, _nudged(right, "vertex_data", 0.001)), right, "a vertex moved 1 mm by hand")
	equal(_built(generator, bench, _nudged(body, "vertex_data", 0.001)), right, "a moved vertex without a stamp")
	equal(_built(generator, bench, right.left(4096)), right, "a scene cut short")
	equal(_built(generator, bench, right.replace("\"Model\"", "\"Madel\"")), right, "a renamed node")
	var changed := bench.duplicate(true)
	changed.boxes[0].size[0] += 0.001
	var rebuilt := _built(generator, changed, right)
	check(not rebuilt.is_empty() and Building.without_stamp(rebuilt) != body, "changed data was missed")
	generator.fresh = true
	equal(_built(generator, bench, right), right, "a fresh build")
	check(generator.problems.is_empty(), "\n".join(generator.problems))


func test_stamps_follow_what_decides_a_scene() -> void:
	var path := Save.directory.path_join("part.gd")
	var code := "extends Node3D\n@export var size := 1.0\nfunc _ready() -> void:\n\tpass\n"
	var key := func(text: String) -> String:
		_write(path, text)
		return SceneStamp.new().key({"script": path, "material": "plaster"})
	var first: String = key.call(code)
	equal(key.call(code.replace("pass", "hide()")), first, "a script that only acts differently")
	check(key.call(code.replace("1.0", "2.0")) != first, "a changed default was missed")
	check(key.call(code.replace("Node3D", "Prop")) != first, "another base was missed")
	check(SceneStamp.new().key({"script": path, "material": "glass"}) != first, "another material was missed")


## Godot can crash after a picture is read on another thread and freed without being drawn.
func test_old_baked_light_is_not_read() -> void:
	var arcade := (load(Building.lit_path("arcade")) as PackedScene).instantiate()
	equal(Building.baked_key("arcade"), String(arcade.get_meta(&"bake_key")), "the key in the file")
	arcade.free()
	var keys := FloorManager._bake_keys
	var before: Variant = keys.get("lobby")
	var lit := Building.lit_path("lobby")
	var was_read := ResourceLoader.has_cached(lit)
	keys["lobby"] = "changed"
	var found := FloorManager._read("lobby")
	check(found.is_stale, "the lobby counts as changed")
	check(found.lightmap == null, "it does without its light")
	check(was_read or not ResourceLoader.has_cached(lit), "its light was read")
	found.holder.free()
	for piece: FloorManager.Piece in found.pieces:
		if is_instance_valid(piece.node):
			piece.node.free()
	if before == null:
		keys.erase("lobby")
	else:
		keys["lobby"] = before


## Light already baked must stay valid when only a scene's stamp changes.
func test_stamps_do_not_change_the_bake_key() -> void:
	var body := "[gd_scene format=4]\n\n[node name=\"A\" type=\"Node3D\"]\n"
	equal(Building.without_stamp(body), body, "text without a stamp")
	equal(Building.without_stamp(SceneStamp.stamped(body, "key")), body, "text with one")
	var text := ""
	for file: String in ["generated.tscn", "floor.tscn"]:
		text += FileAccess.get_file_as_string("res://floors/arcade/" + file)
	for found: RegExMatch in RegEx.create_from_string("type=\"PackedScene\".* path=\"(res://game/[^\"]+)\"").search_all(text):
		text += FileAccess.get_file_as_string(found.get_string(1))
	check(text.contains(Building.STAMP), "the arcade has no stamps")
	text = RegEx.create_from_string("(?m)^; built from .*\\n").sub(text, "", true)
	equal(Building.bake_key("arcade"), text.md5_text(), "the arcade's bake key")


## What the generator would write over `old`, or nothing if it leaves that alone.
func _built(generator: FloorGenerator, prop: Dictionary, old: String) -> String:
	var path := Save.directory.path_join("prop.tscn")
	_write(path, old)
	var result: Dictionary[String, String] = {}
	generator._build(result, path, ["bench", prop], generator._build_prop.bind("bench", prop))
	return result.get(path, "")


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


func test_baked_light_is_asked_for_by_an_id_it_has() -> void:
	for id: String in DirAccess.get_directories_at("res://floors"):
		if not FileAccess.file_exists(Building.lit_path(id)):
			continue
		for line: String in FileAccess.get_file_as_string(Building.lit_path(id)).split("\n"):
			if not line.begins_with("[ext_resource") or not "uid=\"" in line:
				continue
			var path := line.get_slice("path=\"", 1).get_slice("\"", 0)
			equal(ResourceUID.id_to_text(ResourceLoader.get_resource_uid(path)),
					line.get_slice("uid=\"", 1).get_slice("\"", 0), "%s: the id of %s" % [id, path])


## A sun that belongs to the sky has the sky's light drawn again for every reflection.
func test_every_sun_says_whether_it_is_in_the_sky() -> void:
	var folders: Array[String] = ["res://game", "res://floors"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			if inner != "generated":
				folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			var path := folder.path_join(file)
			if file.get_extension() == "gd":
				var text := FileAccess.get_file_as_string(path)
				check(text.count("DirectionalLight3D.new()") <= text.count(".sky_mode = "),
						"%s has a sun without a sky_mode" % path)
			elif file.get_extension() == "tscn" and file != "generated.tscn":
				for node: String in FileAccess.get_file_as_string(path).split("\n[node "):
					check(not "type=\"DirectionalLight3D\"" in node.get_slice("\n", 0) or "\nsky_mode = " in node,
							"%s has a sun without a sky_mode" % path)


## Until its first picture, a viewport shows leftovers of the graphics card's memory.
func test_every_picture_that_waits_starts_dark() -> void:
	const NEVER_SHOWN: Array[String] = ["cctv_recorder.gd", "disposable.gd", "shop_print.gd", "light.gd"] # Read as files, or drawn at once.
	var starts := RegEx.create_from_string("\\t([\\w.]+)(?:: SubViewport)? :?= SubViewport\\.new\\(\\)|\\tvar (\\w+) := SubViewport\\.new\\(\\)")
	var folders: Array[String] = ["res://game", "res://floors"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		if folder == "res://game/dev":
			continue
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() != "gd" or file in NEVER_SHOWN:
				continue
			var text := FileAccess.get_file_as_string(folder.path_join(file))
			for made: RegExMatch in starts.search_all(text):
				var view := made.get_string(1) + made.get_string(2)
				var after := text.substr(made.get_end())
				after = after.left(after.find("\n\n") if after.contains("\n\n") else after.length()) # What the same function does with it.
				if after.contains("%s.render_target_update_mode = SubViewport.UPDATE_DISABLED" % view) and not after.contains("%s.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER" % view):
					check(after.contains("SecondView.start_dark(%s)" % view) or after.contains("SecondView.like_the_screen(%s)" % view) or after.contains("SecondView.mirror(%s)" % view),
							"%s shows %s before its first picture, without SecondView.start_dark" % [folder.path_join(file), view])


## A second picture of the building with other smoothing than the screen's makes the game wait
## while the card is made ready for everything in it. A world of its own holds only a few things.
func test_everything_that_films_the_building_is_smoothed_like_the_screen() -> void:
	var folders: Array[String] = ["res://game", "res://floors"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		if folder == "res://game/dev":
			continue
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() != "gd":
				continue
			var text := FileAccess.get_file_as_string(folder.path_join(file))
			if text.contains("SubViewport.new()") and text.contains("Camera3D.new()"):
				check(text.contains("SecondView.like_the_screen(") or text.contains("SecondView.mirror(") or text.contains("msaa_3d = ") or text.contains("own_world_3d = true"),
						"%s films the building without SecondView.like_the_screen" % folder.path_join(file))


## Those draw themselves on the main thread while the reading thread still builds them,
## which crashed the game on the way to the arcade. SignWords is the way to do it.
func test_no_scene_holds_things_that_draw_themselves_while_being_read() -> void:
	var folders: Array[String] = ["res://game", "res://floors"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for name_: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(name_))
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn"):
				var text := FileAccess.get_file_as_string(folder.path_join(file))
				for type: String in ["Label3D", "Sprite3D", "AnimatedSprite3D"]:
					check(not text.contains('type="%s"' % type), "%s has a %s" % [folder.path_join(file), type])


## Godot compiles one script at a time, and static variables are filled while it does. A script that
## reads a scene then waits for whichever thread is reading that scene already, which may itself be
## waiting to compile a script in it. Then the floor never arrives. A function that calls load() is fine.
func test_no_script_reads_a_scene_while_it_is_compiled() -> void:
	var scene := "\"[^\"]+\\.(tscn|scn|glb|gltf)\""
	var early := RegEx.create_from_string("preload\\(\\s*%s|(?m)^static var [^\\n]*\\bload\\(\\s*%s" % [scene, scene])
	check(early.search("const CHAIR := preload(\"res://chair.glb\")") != null, "preload is found")
	check(early.search("static var _chair: PackedScene = load(\"res://chair.tscn\")") != null, "a static variable is found")
	check(early.search("func _ready() -> void:\n\tvar chair := load(\"res://chair.tscn\")") == null, "load in a function is fine")
	var folders: Array[String] = ["res://game", "res://floors"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "gd":
				var found := early.search(FileAccess.get_file_as_string(folder.path_join(file)))
				check(found == null, "%s reads a scene while it is compiled: %s" % [folder.path_join(file), found.get_string() if found != null else ""])


## Godot works out the light of a sky that reads TIME again in every frame.
func test_no_sky_reads_the_time() -> void:
	var folders: Array[String] = ["res://game", "res://floors", "res://art"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "gdshader":
				var text := FileAccess.get_file_as_string(folder.path_join(file))
				check(not text.contains("shader_type sky;") or not RegEx.create_from_string("\\bTIME\\b").search(text), "%s is a sky that reads TIME" % folder.path_join(file))


## Neighboring cells of noise meet at corners that each works out for itself. Where the hash isn't given
## the very same number, some graphics cards draw lines along the cells.
func test_corners_of_noise_are_whole_numbers() -> void:
	var step := "\\w+ \\+ (?:vec[23]\\([01](?:\\.0)?(?:, ?[01](?:\\.0)?)*\\)|[a-z]\\.[xy]{2,3})"
	var loose := RegEx.create_from_string("\\w*(?:hash|grain|rand|chance|dice|luck|speck)\\w*\\(%s\\)|hash\\(vec2\\(\\w+ \\+ 1\\.0,|= \\w+ \\+ vec[23]\\(float\\(" % step)
	for bad: String in ["hash(i + vec2(1, 0))", "grain(p + vec3(1.0, 0.0, 1.0))", "grain(p + e.xyy)", "hash(vec2(i + 1.0, seed))", "vec2 c = cell + vec2(float(x), float(y));"]:
		check(loose.search(bad) != null, "%s is found" % bad)
	for good: String in ["hash(floor(i + vec2(1, 0) + 0.5))", "vec2 c = floor(cell + vec2(float(x), float(y)) + 0.5);", "hash(cell + 7.0)"]:
		check(loose.search(good) == null, "%s is fine" % good)
	var folders: Array[String] = ["res://game", "res://floors", "res://art"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file: String in DirAccess.get_files_at(folder):
			if not file.get_extension() in ["gdshader", "gdshaderinc", "gd"]:
				continue
			var text := FileAccess.get_file_as_string(folder.path_join(file))
			if file.get_extension() == "gd" and not text.contains("shader_type"):
				continue
			var found := loose.search(text)
			check(found == null, "%s takes a corner of its noise without floor(... + 0.5): %s" % [folder.path_join(file), found.get_string() if found != null else ""])
