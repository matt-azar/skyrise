extends TestSuite
## Dev mode: pointing at things and leaving notes.


func test_note_records_what_it_points_at() -> void:
	await start_game()
	var notes := game.get_node(^"DevNotes") as DevNotes
	game.player.place(Vector3(6.5, 0.02, 9.5))
	# A light mesh with no collision, on a prop from the data.
	var desk := game.floors.floor_root.get_node(^"Generated/Props/FrontDesk") as Node3D
	for shape: Mesh in [null, ArrayMesh.new()]: # Parts a script has not shaped yet.
		var empty := MeshInstance3D.new()
		empty.mesh = shape
		desk.add_child(empty)
	await look_at_point(desk.global_position + Vector3(0, 0.6, 0.4))
	await _key(KEY_N)
	equal(notes.mode, DevNotes.Mode.POINTING, "mode after N")
	await physics_frames(8)
	equal(notes.chosen().title, "Front Desk", "thing under the crosshair")
	await press(&"interact")
	await wait_until(func() -> bool: return notes.text.has_focus(), 2.0, "the text box")
	check(get_tree().paused, "the game should wait while a note is written")
	await _type("nicer")
	await _key(KEY_ENTER)
	check(not get_tree().paused, "the game should go on after saving")
	equal(notes.mode, DevNotes.Mode.OFF, "mode after saving")
	equal(game.player.station, null, "a click while pointing must not use anything")
	var saved := notes.store.all()
	equal(saved.size(), 1, "notes")
	var note := saved[0]
	equal(note.text, "nicer", "text")
	equal(note.target.source, "data/floors/lobby.json", "source")
	equal(note.target.id, "front_desk", "data id")
	equal(note.target.room, "hall", "room")
	equal(int(note.level), 1, "level")

	# The same note can be found again, changed and deleted.
	await _key(KEY_N)
	await press(&"interact")
	await wait_until(func() -> bool: return notes.text.has_focus(), 2.0, "the text box again")
	equal(notes.text.text, "nicer", "text when edited")
	await _type("!")
	await _key(KEY_ENTER)
	equal(notes.store.all().size(), 1, "notes after an edit")
	equal(notes.store.all()[0].text, "nicer!", "text after an edit")
	await _key(KEY_N)
	await press(&"interact")
	notes.delete()
	equal(notes.store.open_on(1).size(), 0, "open notes after deleting")


func test_everything_can_be_pointed_at() -> void:
	await start_game()
	await game.floors.load_floor(30)
	game.elevator.place_at(30)
	var picker := ScenePicker.new(game)
	var up := Vector3.UP * Building.elevation(30)
	var eye := up + Vector3(0.3, 1.67, 2.6)
	_expect(picker, eye, Vector3.UP, "Reception: Ceiling", "data/floors/office.json")
	_expect(picker, eye, Vector3.DOWN, "Reception: Floor", "data/floors/office.json")
	_expect(picker, eye, Vector3(0, -0.1, -1), "Elevator: Landing Door", "game/core/elevator.gd")
	# Rugs count too, so this looks at bare carpet.
	_expect(picker, up + Vector3(12.5, 1.67, -9), Vector3(0, -0.9, -0.5), "Office", "data/floors/office.json")
	# A repeated prop says which copy it is.
	var cubicle := game.floors.floor_root.get_node(^"Generated/Props/Cubicles_2_3") as Node3D
	var hits := picker.pick(cubicle.global_position + Vector3(0, 2.5, 0), Vector3.DOWN)
	equal(hits[0].about.get("copy"), "2, 3", "copy")
	# Through the glass there is a city, and above it the sky.
	hits = picker.pick(up + Vector3(19, 1.67, 3.5), Vector3(1, -0.1, 0))
	check(hits.any(func(hit: ScenePicker.Hit) -> bool: return hit.about.kind == "city"),
			"no city behind the window")
	check(hits[0].about.source == "data/floors/office.json", "the window should come first")
	equal(picker.pick(Vector3(0, 900, 0), Vector3.UP).size(), 0, "hits in the sky")


func test_notes_at_a_computer_do_not_type_into_it() -> void:
	await start_game()
	var computer := game.floors.floor_root.find_children("*", "Area3D", true, false).filter(
			func(node: Node) -> bool: return node is ScreenStation)[0] as ScreenStation
	computer.use(game.player)
	await physics_frames(40)
	var notes := game.get_node(^"DevNotes") as DevNotes
	await _key(KEY_F1)
	equal(notes.mode, DevNotes.Mode.POINTING, "mode after F1")
	await press(&"leave")
	equal(notes.mode, DevNotes.Mode.OFF, "mode after Esc")
	equal(game.player.station, computer, "Esc while pointing should not leave the computer")
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")


func _expect(picker: ScenePicker, from: Vector3, way: Vector3, title: String, source: String) -> void:
	var hits := picker.pick(from, way.normalized())
	if hits.is_empty():
		check(false, "nothing where %s should be" % title)
		return
	check(hits[0].title.begins_with(title), "found %s, wanted %s" % [hits[0].title, title])
	equal(hits[0].about.source, source, "source of " + title)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _type(words: String) -> void:
	for letter: String in words:
		var event := InputEventKey.new()
		event.pressed = true
		event.unicode = letter.unicode_at(0)
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
