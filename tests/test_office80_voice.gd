extends TestSuite
## The telephones, switchboard, tapes, radio and intercom of the 1986 office.

const SCRIPTS := "res://game/props/office80/"
const MADE := "res://game/props/generated/office80_%s.tscn"

var _player: Player


func test_every_line_exists_and_is_used() -> void:
	var lines: Dictionary = Building.read_json("res://data/voices/office80_voice.json").lines
	var used: Dictionary = {}
	var book := Office80Calls.book()
	for number: String in book.extensions:
		_collect(book.extensions[number].calls, used)
	_collect([book.outside, book.wrong, book.rings, book.menu.values()], used)
	for kind: String in (book.deeds as Dictionary).keys() + ["read", "calls", "sit", "walk"]:
		used["ivy_did_" + kind] = true
	var board := Building.read_json("res://data/office80/switchboard.json")
	for call: Dictionary in board.calls + [board.last]:
		used[call.line] = true
		check(call.to in board.keys, "no key for " + String(call.line))
	_collect([board.wrong, "board_help", "own_1", "party_1", "holding_1", "stamp_end", "stamp_none", "stamp_erased", "stamp_kept", "stamp_back"], used)
	for i: int in 8:
		_collect(["stamp_%d" % i, "msg_%d" % i], used)
	for tape: Dictionary in (load(SCRIPTS + "office80_dictaphone.gd") as GDScript).get_script_constant_map().TAPES:
		_collect(tape.lines, used)
	for room: Dictionary in (load(SCRIPTS + "office80_intercom.gd") as GDScript).get_script_constant_map().ROOMS:
		used["room_" + String(room.id)] = true
		check(ResourceLoader.exists(Sounds.FOLDER + "office80_room_%s.ogg" % room.id), "no sound of " + String(room.id))
	for place: Dictionary in Building.read_json("res://data/office80/radio.json").stations:
		_collect(place.get("lines", []), used)
		check(not place.has("sound") or ResourceLoader.exists(Sounds.FOLDER + String(place.get("sound", "")) + ".ogg"), "a silent station")
	used.erase("chimes")
	for id: String in used:
		check(lines.has(id), "no voice line called " + id)
	for id: String in lines:
		check(used.has(id), "nobody says " + id)


func _collect(from: Variant, into: Dictionary) -> void:
	if from is String:
		into[from] = true
	elif from is Array:
		for part: Variant in from:
			_collect(part, into)


func test_every_sound_exists() -> void:
	var names := RegEx.create_from_string("(?:sound|loop|_hear|_heard|_play|stream)(?:\\.bind)?\\(\"([a-z0-9_]+)\"[,)]")
	var found := 0
	for file: String in DirAccess.get_files_at(SCRIPTS):
		if file.begins_with("office80_") and file.ends_with(".gd"):
			for call: RegExMatch in names.search_all(FileAccess.get_file_as_string(SCRIPTS + file)):
				found += 1
				check(ResourceLoader.exists(Sounds.FOLDER + call.get_string(1) + ".ogg"), "%s plays a missing sound, %s" % [file, call.get_string(1)])
	check(found > 30, "found only %d sounds" % found)


func test_dialing_finds_people() -> void:
	for dialed: Array in [["1", ""], ["11", ""], ["114", "114"], ["118", "own"], ["226", "226"], ["199", "wrong"], ["0", ""],
			["555", ""], ["5551234", "outside"], ["#", "wrong"]]:
		equal(Office80Calls.route(dialed[0], "118"), dialed[1], "dialing " + String(dialed[0]))
	equal(Office80Calls.route("0", "118", true), "0", "waiting after 0")
	equal(Office80Calls.route("9", "118", true), "9", "waiting after 9")
	equal(Office80Calls.route("22", "118", true), "wrong", "giving up")
	Office80Calls.forget()
	equal(Office80Calls.deed(), "walk", "doing nothing")
	Office80Calls.on_event(&"device_used", {"subject": "26/Props/TypewriterA/Station"})
	Office80Calls.on_event(&"device_used", {"subject": "26/Props/BrandtPhone/Station"})
	equal(Office80Calls.deed(), "type", "after typing and lifting a phone")
	Office80Calls.on_event(&"item_read", {"subject": "26/Props/Memo"})
	equal(Office80Calls.deed(), "read", "after reading")


func test_telephone_calls() -> void:
	var phone := _make("phone")
	var station := phone.get_node("Station") as PropStation
	var cue := phone.get_node("Cue") as Office80Cue
	station.use(_player)
	check(phone.get(&"is_lifted"), "the handset is still down")
	for turn: int in 3:
		cue.rush()
		for digit: String in ["1", "1", "4"]:
			phone.call(&"dial", digit)
		var said := cue.rush()
		check(said.size() >= 2 and said[0] == "walt_%da" % (turn + 1), "call %d to Records: %s" % [turn + 1, said])
		phone.call(&"hang_up")
	cue.rush()
	phone.call(&"connect_to", "114")
	equal(cue.rush().size(), 0, "lines on a busy line")
	phone.call(&"hang_up")
	phone.call(&"connect_to", "160")
	phone.call(&"_ask", 1)
	phone.call(&"dial", "3")
	equal(cue.rush(), PackedStringArray(["services_door1"]), "choice 3")
	phone.call(&"hang_up")
	phone.call(&"connect_to", "226")
	var ivy := cue.rush()
	equal(ivy.size(), 3, "lines from Ivy")
	station.leave()
	await get_tree().process_frame
	check(not phone.get(&"is_lifted"), "the handset is still up")
	phone.call(&"ring")
	check(phone.get(&"is_ringing"), "it does not ring")
	station.use(_player)
	check(not phone.get(&"is_ringing"), "it still rings")
	check(cue.rush()[0].begins_with("caller_"), "nobody called")
	station.leave()
	await get_tree().process_frame


func test_keys_can_be_clicked_and_picked() -> void:
	var phone := _make("phone")
	var station := phone.get_node("Station") as PropStation
	var keys := phone.get_node("Buttons") as Office80Buttons
	station.use(_player)
	(phone.get_node("Cue") as Office80Cue).rush()
	_player.set_process(false)
	_player.camera.make_current()
	_player.camera.global_transform = station.view.global_transform
	_player.camera.fov = station.field_of_view
	for digit: String in ["5", "0", "7"]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = _player.camera.unproject_position(keys.to_global(keys.middle(digit)))
		station._station_input(click)
	equal(phone.get(&"digits"), "507", "digits after clicking")
	keys.point_at("5")
	# Up the face is +y.
	for step: Array in [[Vector2.RIGHT, "6"], [Vector2.UP, "9"], [Vector2.LEFT, "8"], [Vector2.DOWN, "5"]]:
		keys.move(step[0])
		equal(keys.current, step[1], "highlighted key")
	station.leave()
	await get_tree().process_frame


func test_switchboard_shift() -> void:
	var board := _make("switchboard")
	var station := board.get_node("Station") as PropStation
	station.use(_player)
	var waiting: Dictionary = board.get(&"waiting")
	var wrong_once := false
	for i: int in 15:
		board.call(&"_ring_in")
		check(waiting.size() == 1, "call %d did not come in" % i)
		if waiting.is_empty():
			return
		var line: int = waiting.keys()[0]
		var to: String = waiting[line].to
		if not wrong_once:
			wrong_once = true
			board.call(&"take", line)
			board.call(&"connect_to", "141")
			equal(board.get(&"connected"), 0, "connected after a wrong key")
			check(waiting.has(line), "a wrongly connected caller was lost")
		board.call(&"take", line)
		board.call(&"connect_to", to)
		equal(board.get(&"connected"), i + 1, "connected calls")
	check(Facts.has("office80.board_done"), "the shift did not end")
	station.leave()
	await get_tree().process_frame


func test_answering_machine() -> void:
	var machine := _make("answering_machine")
	var cue := machine.get_node("Cue") as Office80Cue
	machine.call(&"_on_play", _player)
	var said := cue.rush()
	equal(said.size(), 17, "lines in all")
	equal(said[1], "msg_0", "the first message")
	equal(machine.get(&"heard"), 8, "messages heard")
	for i: int in 9:
		machine.call(&"_on_erase", _player)
	equal((machine.call(&"kept") as Array).size(), 1, "messages that cannot be erased")
	var saved: Variant = machine.call(&"capture")
	machine.call(&"_on_rewind", _player)
	equal((machine.call(&"kept") as Array).size(), 8, "messages after rewinding")
	machine.call(&"restore", saved)
	equal((machine.call(&"kept") as Array).size(), 1, "messages after loading")
	machine.call(&"_on_play", _player)
	check("msg_7" in cue.rush(), "the last message is gone")


func test_dictation_tapes() -> void:
	var machine := _make("dictaphone")
	var cue := machine.get_node("Cue") as Office80Cue
	for i: int in 5:
		machine.call(&"_choose", i)
		equal(machine.get(&"loaded"), i, "tape in the machine")
		check(cue.rush().size() >= 3, "tape %d is short" % i)
	check(Facts.has("office80.brandt_tape"), "nobody heard the date")
	check(Voice.text_of("office80_voice/tape_5b").contains("October seventeenth"), "the tape does not name the date")
	machine.call(&"_choose", 4)
	equal(machine.get(&"loaded"), -1, "after taking the tape out")
	machine.call(&"restore", 2)
	equal(machine.get(&"loaded"), 2, "after loading")


func test_radio_and_intercom() -> void:
	var radio := _make("boombox")
	var script := radio.get_script() as GDScript
	for place: Dictionary in Building.read_json("res://data/office80/radio.json").stations:
		var ends: Array = Building.read_json("res://data/office80/radio.json").bands[place.band]
		var needle := inverse_lerp(float(ends[0]), float(ends[1]), float(place.at))
		equal((script.call(&"receive", place.band, needle) as Dictionary).get("clear", 0.0), 1.0, "%s %s" % [place.band, place.at])
	check((script.call(&"receive", "FM", 0.5) as Dictionary).is_empty(), "a station where there is none")
	radio.call(&"_power")
	check((radio.get(&"_music") as AudioStreamPlayer3D).playing, "no music")
	radio.call(&"_turn_needle", 0.3)
	check((radio.get(&"_static") as AudioStreamPlayer3D).playing, "no static between stations")
	radio.call(&"_choose", "AM")
	radio.set(&"dial", inverse_lerp(540.0, 1700.0, 860.0))
	radio.call(&"tune")
	check("dot_1" in (radio.get_node("Cue") as Office80Cue).rush(), "the talk show is off the air")
	radio.call(&"_power")
	check(not (radio.get(&"_music") as AudioStreamPlayer3D).playing, "it plays while off")
	var intercom := _make("intercom")
	intercom.call(&"press", 2)
	equal((intercom.get_node("Cue") as Office80Cue).rush(), PackedStringArray(["room_typing"]), "from the typing pool")
	equal(intercom.get(&"listening"), -1, "after it hangs up")


func test_handles_can_be_pointed_at() -> void:
	var from: Dictionary[String, Vector3] = {"answering_machine": Vector3(0.05, 0.8, 0.5), "dictaphone": Vector3(0.0, 0.8, 0.5),
			"intercom": Vector3(0.1, 0.3, 0.9), "wall_clock": Vector3(0, -0.4, 1.2), "phone": Vector3(0, 0.8, 0.5),
			"boombox": Vector3(0, 0.8, 0.6), "switchboard": Vector3(0, 0.8, 0.6)}
	for kind: String in from:
		var prop := _make(kind)
		prop.position = Vector3(0, 40, 0)
		await physics_frames(2)
		for node: Node in prop.find_children("*", "Area3D", true, false):
			var goal := (node as Interactable).global_position
			var eye := prop.position + from[kind]
			var query := PhysicsRayQueryParameters3D.create(eye, eye + (goal - eye) * 1.3, 1 | Interactable.LAYER)
			query.collide_with_areas = true
			var hit := get_viewport().world_3d.direct_space_state.intersect_ray(query)
			equal(hit.get("collider"), node, "%s: pointing at %s" % [kind, (node as Interactable).prompt])
		prop.free()


func _make(kind: String) -> Prop:
	Facts.restore({})
	if _player == null:
		_player = (load("res://game/core/player.tscn") as PackedScene).instantiate() as Player
		add_child(_player)
		_player.set_physics_process(false)
	var prop := (load(MADE % kind) as PackedScene).instantiate() as Prop
	add_child(prop)
	return prop
