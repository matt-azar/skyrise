extends TestSuite
## The shared pieces floors are made of: scripts, notes, voices and props.


## A part for the props of each area, which the game that tests that area has mostly
## loaded already, and one for everything else.
func parts(test: String) -> Array[String]:
	var made: Array[String] = []
	if test == "test_every_script_loads":
		made.append("game_core")
		for area: String in DirAccess.get_directories_at("res://game/props"):
			if not _files_in("res://game/props/%s/" % area, ".gd").is_empty():
				made.append("props_" + area)
	return made


func test_every_script_loads(part: String) -> void:
	var files: Array[String] = []
	if part == "game_core":
		var areas := Array(DirAccess.get_directories_at("res://game/props"))
		files = _files_in("res://game/", ".gd").filter(func(path: String) -> bool:
			return path.trim_prefix("res://game/props/").get_slice("/", 0) not in areas)
	else:
		files = _files_in("res://game/props/%s/" % part.trim_prefix("props_"), ".gd")
	check(not files.is_empty(), "no scripts in " + part)
	for path: String in files:
		var script := load(path) as GDScript
		check(script != null and script.can_instantiate() or path.contains("/dev/"), path + " does not load")


func test_documents_fit() -> void:
	for file: String in DirAccess.get_files_at(Document.FOLDER):
		var notes := Building.read_json(Document.FOLDER + file)
		for id: String in notes:
			var note: Dictionary = notes[id]
			check(DocumentPage.STYLES.has(note.get("style", "plain")), "%s/%s: no such style" % [file, id])
			for number: int in (note.pages as Array).size():
				var page := DocumentPage.new(note, number)
				add_child(page)
				await get_tree().process_frame
				await get_tree().process_frame
				var room := page.size - Vector2.ONE * DocumentPage.MARGIN * 1.4
				var used := page.column.get_combined_minimum_size() + Vector2(0, DocumentPage.MARGIN)
				check(used.y <= room.y and used.x <= room.x, "%s/%s page %d needs %s of %s" % [
						file, id, number + 1, used, room])
				page.queue_free()


func test_voice_lines_are_recorded() -> void:
	for file: String in DirAccess.get_files_at(Voice.LINES):
		var name_only := file.get_basename()
		var lines: Dictionary = Building.read_json(Voice.LINES + file).lines
		for id: String in lines:
			check(bool(lines[id].get("silent", false)) or ResourceLoader.exists(Voice.RECORDINGS + name_only + "/" + id + ".ogg"),
					"run tools/audio/voices.py: %s/%s" % [name_only, id])


func test_notes_can_be_read() -> void:
	await start_game()
	var note := Document.new()
	note.text = "food_court/inspection"
	game.floors.floor_root.add_child(note)
	note.global_position = game.player.global_position + Vector3(0, 0.9, -0.9)
	await physics_frames(3)
	await use(note, "the note")
	equal(game.player.station, note, "station in use")
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")


func test_props_open_run_and_stop() -> void:
	await start_game()
	var cupboard := (load("res://game/props/hinged.gd") as GDScript).new() as Prop
	var tap := (load("res://game/props/tap.gd") as GDScript).new() as Prop
	var bin := (load("res://game/props/waste_bin.gd") as GDScript).new() as Prop
	for prop: Prop in [cupboard, tap, bin]:
		game.floors.floor_root.add_child(prop)
	_first_handle(cupboard).use(game.player)
	check(cupboard.get(&"is_open"), "the cupboard stayed shut")
	var saved: Variant = cupboard.call(&"capture")
	cupboard.call(&"restore", false)
	check(not cupboard.get(&"is_open"), "the cupboard stayed open")
	cupboard.call(&"restore", saved)
	check(cupboard.get(&"is_open"), "the cupboard forgot it was open")
	_first_handle(tap).use(game.player)
	check(tap.get(&"running"), "the tap is dry")
	_first_handle(tap).use(game.player)
	check(not tap.get(&"running"), "the tap still runs")
	Hands.of(game.player).take(Held.new(&"cup", "Cup"))
	await get_tree().process_frame
	_first_handle(bin).use(game.player)
	equal(Hands.of(game.player).item, null, "in hand after the bin")


func _first_handle(prop: Prop) -> Interactable:
	return prop.find_children("*", "Interactable", true, false)[0] as Interactable


func _files_in(folder: String, ending: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(ending):
			found.append(folder + file)
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_files_in(folder + inner + "/", ending))
	return found
