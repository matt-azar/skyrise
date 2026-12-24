extends TestSuite
## SkyOS, used the way a player does: with the mouse on the glass and keys.

const DESK := "Generated/Props/%s/Computer"

var _station: ScreenStation


func test_a_cubicle_computer_is_dark_until_used() -> void:
	await _start_upstairs()
	var station := _computer("CubicleComputers_2_3")
	equal(station.prompt, "Switch on computer", "prompt when off")
	equal(station.viewport, null, "viewport before use")
	check(not station.has_node(^"Glass"), "a dark computer has a lit screen")
	equal(station.get(&"profile"), "doyle", "who sits there")
	await _sit("CubicleComputers_2_3")
	check(station.viewport != null, "the screen did not come on")
	equal(_os().active.program.id, "notes", "first program")
	await _type("rent")
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	equal(Save.section("stations").get(station.station_key()), "rent", "the note")
	check(station.viewport != null, "the screen went dark by itself")
	equal(_os().process_mode, Node.PROCESS_MODE_DISABLED, "programs running with nobody there")
	equal(station.viewport.render_target_update_mode, SubViewport.UPDATE_ONCE, "drawing with nobody there")
	await game.floors.load_floor(1)
	await game.floors.load_floor(30)
	station = _computer("CubicleComputers_2_3")
	equal(station.viewport, null, "viewport after the floor was unloaded")
	await _sit("CubicleComputers_2_3")
	equal(_os().note(), "rent", "the note after coming back")


func test_switching_off_and_on() -> void:
	await _start_upstairs()
	await _sit("OfficeComputers_1_1")
	_os().open("calculator")
	await _click(_named("Start"))
	await _click(_named("SwitchOff"))
	await physics_frames(3)
	equal(game.player.station, null, "station after switching off")
	equal(_station.viewport, null, "viewport after switching off")
	equal(_station.prompt, "Switch on computer", "prompt after switching off")
	await _sit("OfficeComputers_1_1")
	equal(_os().active.program.id, "calculator", "last-used program")


func test_windows_move_close_and_come_back() -> void:
	await _start_upstairs()
	await _sit("OfficeComputers_1_2")
	var notes := _os().windows["notes"]
	var from := notes.position
	var grip := notes.global_position + Vector2(200, 18)
	await _mouse(grip, true)
	await _mouse(grip + Vector2(40, 60), true, false)
	await _mouse(grip + Vector2(40, 60), false)
	check(notes.position.distance_to(from + Vector2(40, 60)) < 3.0, "dragged from %s to %s" % [from, notes.position])
	await _click(_named("Files"))
	equal(_os().active.program.id, "files", "opened from the desktop")
	await _click(_os().windows["files"].find_child("Close", true, false) as Control)
	check(not _os().windows.has("files"), "Files did not close")
	await _click(notes.find_child("Hide", true, false) as Control)
	check(not notes.visible, "Notes did not hide")
	await _click(_os().get(&"_tabs").get_child(0) as Control)
	check(notes.visible, "Notes did not come back")
	await _type("ok")
	equal(_os().note(), "ok", "typed after coming back")


func test_old_and_strange_saves_load() -> void:
	await _start_upstairs()
	var key := _computer("CornerComputer").station_key()
	Save.section("stations")[key] = "an old note"
	var small := Marshalls.raw_to_base64(Image.create_empty(4, 4, false, Image.FORMAT_RGB8).save_png_to_buffer())
	Save.section("stations")[key + "/SkyOS"] = {"desk": {"last": "gone"}, "paint": {"picture": small}}
	await _sit("CornerComputer")
	var page := _os().active.program.find_child("Page", true, false) as TextEdit
	equal(page.text, "an old note", "the old note")
	equal((_os().open("paint").get(&"sheet") as Image).get_pixel(5, 5), Color.WHITE, "a sheet of the wrong size")


func test_mail_is_read_answered_and_kept() -> void:
	await _start_upstairs()
	await _sit("OfficeComputers_1_1")
	var mail := _os().open("mail")
	var read: Array = mail.memory().read
	equal(read.size(), 1, "letters read at first")
	await _key(KEY_DOWN)
	equal(read.size(), 2, "letters read after moving down")
	await _click(mail.find_child("Reply", true, false) as Control)
	await _type("yes")
	mail.call(&"_send")
	var sent: Array = mail.memory().sent
	equal(sent[0].body, "yes", "the answer")
	equal((mail.memory().coming as Array).size(), 1, "automatic answers on the way")
	var kept: Variant = JSON.parse_string(JSON.stringify(Save.data))
	equal(kept.stations[_station.station_key() + "/SkyOS"].mail.sent[0].body, "yes", "the answer in the save")


func test_calculator() -> void:
	await _start_upstairs()
	await _sit("OfficeComputers_1_3")
	var machine := _os().open("calculator")
	for sum: Array in [["12+30=", "42"], ["C7/2=", "3.5"], ["C2+3*4=", "20"], ["C5+2===", "11"], ["C1/0=", "Error"],
			["C.1+.2=", "0.3"], ["C50%", "0.5"], ["C9-10=", "-1"]]:
		await _type(sum[0])
		equal(machine.get(&"shown"), sum[1], sum[0])


func test_wet_floor_can_be_won_and_lost() -> void:
	await _start_upstairs()
	await _sit("CubicleComputers_1_1")
	var play := _os().open("wet_floor")
	for go: int in 5:
		play.call(&"start", "Small")
		play.call(&"step", go * 9)
		check(not (play.get(&"wet") as Dictionary).has(go * 9), "the first step was wet")
		equal((play.get(&"wet") as Dictionary).size(), 10, "wet tiles")
	for tile: int in 72:
		if not (play.get(&"wet") as Dictionary).has(tile) and not (play.get(&"opened") as Dictionary).has(tile):
			play.call(&"step", tile)
	equal(play.get(&"state"), 3, "state once every dry tile is open")
	check(play.memory().has("best_Small"), "no best time")
	play.call(&"start", "Large")
	play.call(&"step", 0)
	play.call(&"step", (play.get(&"wet") as Dictionary).keys()[0])
	equal(play.get(&"state"), 2, "state after a wet tile")


func test_patience_keeps_every_card() -> void:
	await _start_upstairs()
	await _sit("CubicleComputers_1_2")
	var play := _os().open("patience")
	equal((play.get(&"stock") as Array).size(), 24, "cards left to turn")
	var start_of_game := str(play.get(&"stock"))
	for i: int in 30:
		await _key(KEY_SPACE)
	equal(_count_cards(play), 52, "cards after turning")
	for i: int in 30:
		play.call(&"undo")
	equal(str(play.get(&"stock")), start_of_game, "the pile after undoing it all")
	# A game one card from the end, finished by dragging the last king home.
	var homes: Array = [range(0, 13), range(13, 26), range(26, 39), range(39, 51)]
	play.set(&"stock", [])
	play.set(&"waste", [])
	play.set(&"homes", homes)
	play.set(&"columns", [[], [], [51], [], [], [], []])
	play.set(&"face_down", [0, 0, 0, 0, 0, 0, 0])
	var table := (play.find_child("Table", true, false) as Control).global_position
	var from := table + (play.call(&"_in_column", 2, 0) as Vector2) + Vector2(40, 40)
	var to := table + (play.call(&"_place", 6, 14.0) as Vector2) + Vector2(45, 50)
	await _mouse(from, true)
	await _mouse(to, true, false)
	await _mouse(to, false)
	check(play.get(&"is_won"), "the last card did not end the game")
	equal(int(play.memory().won), 1, "games won")


func test_paint_is_remembered() -> void:
	await _start_upstairs()
	await _sit("CubicleComputers_1_3")
	var paint := _os().open("paint")
	var sheet := paint.find_child("Sheet", true, false) as Control
	await physics_frames(3)
	var middle := sheet.get_global_rect().get_center()
	await _mouse(middle, true)
	await _mouse(middle + Vector2(60, 0), true, false)
	await _mouse(middle + Vector2(60, 0), false)
	var ink := Color("#1b2030")
	check((paint.get(&"sheet") as Image).get_pixel(370, 220).is_equal_approx(ink), "the brush left no mark")
	_os().close("paint")
	paint = _os().open("paint")
	check((paint.get(&"sheet") as Image).get_pixel(370, 220).is_equal_approx(ink), "the picture was forgotten")


func test_security_desk_shows_live_cameras() -> void:
	await start_game()
	await _sit("SecurityComputer")
	var program := _os().active.program
	equal(program.id, "cameras", "first program at the security desk")
	var cameras: Array[SecurityCamera] = program.get(&"cameras")
	equal(cameras.size(), 7, "cameras, with the elevator's")
	var room := {"Front doors": "hall", "Elevators": "hall", "Mail room": "mail_room", "West wing": "west_wing",
			"East wing": "east_wing", "Service hall": "service_hall", "Elevator car": ""}
	var picker := ScenePicker.new(game)
	for camera: SecurityCamera in cameras:
		equal(picker.room_at(camera.lens().origin), room[camera.feed], "room of the camera called " + camera.feed)
	equal(_station.find_children("Eye*", "SubViewport", true, false).size(), 7, "views while watching")
	await _click(program.find_child("Camera4", true, false) as Control)
	equal(program.get(&"chosen"), 3, "the enlarged camera")
	var before := cameras[3].lens()
	Input.action_press(&"left")
	await physics_frames(20)
	Input.action_release(&"left")
	check(not cameras[3].lens().is_equal_approx(before), "the camera did not turn")
	await _key(KEY_BACKSPACE)
	equal(program.get(&"chosen"), -1, "back to the grid")
	# The odd thing happens once.
	program.set(&"_watched", 30.0)
	await wait_until(func() -> bool: return Facts.has("skyos.stray_chair"), 2.0, "the chair")
	program.set(&"_watched", 40.0)
	await wait_until(func() -> bool: return not _station.has_node(^"Stray"), 2.0, "the chair to go")
	await press(&"leave")
	await physics_frames(3)
	equal(_station.find_children("Eye*", "SubViewport", true, false).size(), 0, "views after leaving")


func test_content_is_complete() -> void:
	var people := SkyOS.read("profiles")
	var floors := {}
	for id: String in people:
		var place := String(people[id].get("at", ""))
		if place.is_empty():
			continue
		var floor_id := place.get_slice("/", 0)
		if not floors.has(floor_id):
			floors[floor_id] = (load("res://floors/%s/generated.tscn" % floor_id) as PackedScene).instantiate()
		check((floors[floor_id] as Node).has_node("Props/" + place.get_slice("/", 1)), "%s has no computer at %s" % [id, place])
		check(SkyOS.shared_with("mail", id).size() > 4, id + " has little mail")
		check(not SkyOS.shared_with("files", id).is_empty(), id + " has no files")
	for floor_id: String in floors:
		(floors[floor_id] as Node).free()
	var groups: Array = people.keys() + ["everyone"]
	for id: String in people:
		groups.append_array([people[id].get("team", ""), people[id].get("company", "")])
	var names: Dictionary[String, bool] = {}
	for file: String in ["mail", "files", "photos"]:
		var content := SkyOS.read(file)
		for group: String in content:
			check(group in groups or group == "away", "%s: nobody reads %s" % [file, group])
			if file == "photos":
				for photo: Dictionary in content[group]:
					names[photo.file] = true
			elif file == "files":
				for entry: Dictionary in content[group]:
					check(entry.has("text") or entry.has("table") or entry.has("photo"), entry.name + " is empty")
	for id: String in names:
		check(ResourceLoader.exists("res://art/skyos/%s.jpg" % id), "no photo called " + id)
	for id: String in SkyOS.read("programs"):
		check(ResourceLoader.exists("res://game/skyos/programs/%s.gd" % id), "no program called " + id)


func test_every_program_opens_for_everybody() -> void:
	await _start_upstairs()
	await _sit("CubicleComputers_3_8")
	equal(_os().profile.name, "Desk 24", "name")
	for id: String in _os().programs():
		check(_os().open(id) != null, id + " did not open")
		await physics_frames(2)
	equal(_os().windows.size(), _os().programs().size(), "windows")
	var files := _os().windows["files"].program
	for folder: int in (files.get(&"_folders") as Array).size():
		files.call(&"_open_folder", folder)
		for index: int in (files.get(&"_inside") as Array).size():
			files.call(&"_open_file", index)
	for id: String in _os().windows.keys():
		_os().close(id)
	equal(_os().active, null, "active window once all are closed")


func _start_upstairs() -> void:
	await start_game()
	await game.floors.load_floor(30)
	game.elevator.place_at(30)


func _computer(prop: String) -> ScreenStation:
	return game.floors.floor_root.get_node(DESK % prop) as ScreenStation


func _sit(prop: String) -> void:
	_station = _computer(prop)
	_station.use(game.player)
	await wait_until(func() -> bool: return _os() != null and _os().get(&"_splash") == null, 5.0, "the start-up screen")


func _os() -> SkyOS:
	return _station.get(&"os") as SkyOS


func _named(id: String) -> Control:
	return _os().find_child(id, true, false) as Control


func _click(on: Control) -> void:
	var at := on.get_global_rect().get_center()
	await _mouse(at, true)
	await _mouse(at, false)


## Moves the mouse to a point on the computer's screen, and presses or lets go.
func _mouse(at: Vector2, down: bool, changes := true) -> void:
	var on_glass := (at / Vector2(_station.pixels) - Vector2(0.5, 0.5)) * Vector2(1, -1) * _station.screen_size
	var there := _station.to_global(Vector3(on_glass.x, on_glass.y, 0))
	var view := get_viewport()
	var position := view.get_screen_transform() * view.get_camera_3d().unproject_position(there)
	var moved := InputEventMouseMotion.new()
	moved.position = position
	moved.global_position = position
	moved.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0 as MouseButtonMask
	Input.parse_input_event(moved)
	if changes:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.global_position = position
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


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


func _count_cards(play: SkyProgram) -> int:
	var count := (play.get(&"stock") as Array).size() + (play.get(&"waste") as Array).size()
	for pile: Array in (play.get(&"homes") as Array) + (play.get(&"columns") as Array):
		count += pile.size()
	return count
