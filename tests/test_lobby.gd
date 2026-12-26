extends TestSuite
## What there is to do in the lobby.


func test_mailboxes_open_and_remember() -> void:
	await start_game()
	var wall := _prop("Mailboxes")
	var opened := 0
	for id: String in Lobby.data().mailboxes:
		wall.call(&"set_open", int(id), true, true)
		opened += 1
	check(opened >= 20, "only %d mailboxes open" % opened)
	check(wall.find_children("*", "Document", true, false).size() >= 10, "too little mail to read")
	for id: String in Lobby.data().mailboxes:
		wall.call(&"set_open", int(id), false)
	await get_tree().create_timer(0.5).timeout
	equal(wall.find_children("*", "Document", true, false).size(), 0, "letters left behind shut doors")
	# One, the way a person would.
	game.player.place(wall.to_global(Vector3(-0.98, 0.02, 1.2)))
	await physics_frames(3)
	var door := _handle(wall, "Open box 119")
	await _aim_and_use(door)
	check(wall.call(&"is_open", 119), "box 119 stayed shut")
	await get_tree().create_timer(0.6).timeout
	var letter := wall.find_children("*", "Document", true, false)[0] as Document
	await _aim_and_use(letter)
	equal(game.player.station, letter, "reading the letter")
	await press(&"leave")
	await _reload()
	check(_prop("Mailboxes").call(&"is_open", 119), "the open box was forgotten")


func test_parcels_weigh_stamp_and_post() -> void:
	await start_game()
	var hands := Hands.of(game.player)
	var wall := _prop("Mailboxes")
	wall.call(&"set_open", 156, true)
	_use(_handle(wall, "Take parcel"))
	equal(hands.item.id, &"parcel", "in hand")
	var scale := _prop("ParcelScale")
	_use(_handle(scale, "Use the scale"))
	equal(hands.item, null, "in hand while weighing")
	await get_tree().create_timer(1.6).timeout
	check(absf(float(scale.call(&"pounds_shown")) - 1.4 * 2.20462) < 0.05, "the scale is wrong: %s" % scale.call(&"pounds_shown"))
	_use(_handle(scale, "Take parcel for halvorsen tate"))
	var stamp := _prop("RubberStamp")
	_use(_handle(stamp, "Stamp"))
	await get_tree().create_timer(1.0).timeout
	equal(hands.item.data.get("stamped"), "RECEIVED", "the stamp on the parcel")
	_use(_handle(_prop("MailSlot"), "Post something"))
	equal(hands.item, null, "in hand after posting")
	_use(_handle(stamp, "Change the stamp"))
	_use(_handle(stamp, "Stamp"))
	await get_tree().create_timer(1.0).timeout
	equal((stamp.get(&"marks") as Array).size(), 1, "marks on the sheet")
	await _reload()
	equal((_prop("RubberStamp").get(&"marks") as Array).size(), 1, "marks remembered")
	wall = _prop("Mailboxes")
	check(156 in (wall.get(&"taken") as Array), "the taken parcel came back")


func test_front_desk() -> void:
	await start_game()
	var player := game.player
	player.place(Vector3(6.1, 0.02, 8.3))
	await physics_frames(3)
	var bell := _prop("DeskBell")
	await _aim_and_use(_handle(bell, "Ring the bell"))
	equal(bell.get(&"rings"), 1, "rings")
	var book := _prop("VisitorBook")
	var station := _handle(book, "Sign the visitor book") as PropStation
	await _aim_and_use(station)
	equal(player.station, station, "station in use")
	for letter: String in "Matt E":
		_type(letter.unicode_at(0), OS.find_keycode_from_string(letter.to_upper()))
	await get_tree().process_frame
	equal(book.get(&"typing"), "Matt E", "typed")
	_type(0, KEY_BACKSPACE)
	_type(0, KEY_BACKSPACE)
	_type(0, KEY_ENTER)
	await get_tree().process_frame
	equal((book.get(&"signed") as Array).size(), 1, "names signed")
	equal(book.get(&"signed")[0][1], "Matt", "the name")
	await press(&"leave")
	_use(_handle(_prop("VisitorBadges"), "Take a visitor badge"))
	var hands := Hands.of(player)
	equal(hands.item.id, &"visitor_badge", "in hand")
	hands.item.on_use.call(player)
	equal(Facts.value("lobby.badge"), 41, "badge worn")
	await _reload()
	var lines: Array = _prop("VisitorBook").call(&"lines")
	equal(lines[-1][1], "Matt", "the last name in the book")
	equal(_prop("VisitorBadges").call(&"number"), 42, "the next badge")


func test_clocks_tell_the_time() -> void:
	await start_game()
	var clock := _prop("MailClock")
	clock.call(&"show_time", {"hour": 15, "minute": 0, "second": 0})
	var minute := clock.find_child("wall_clock_minute_hand", true, false) as Node3D
	var hours := clock.find_child("wall_clock_hours_hand", true, false) as Node3D
	var up := Vector2.from_angle(deg_to_rad(33.0) + minute.rotation.z)
	var right := Vector2.from_angle(deg_to_rad(143.2) + hours.rotation.z)
	check(up.distance_to(Vector2(0, 1)) < 0.01, "the minute hand is not up")
	check(right.distance_to(Vector2(1, 0)) < 0.01, "the hour hand is not at three")
	var world := load("res://game/props/lobby/world_clocks.gd") as GDScript
	var noon_utc := 1782993600.0 # July 2, 2026, 12:00.
	equal(world.call(&"seconds_at", {"hours": -5, "summer": "america"}, noon_utc) / 3600.0, 8.0, "New York in July")
	equal(world.call(&"seconds_at", {"hours": 0, "summer": "europe"}, noon_utc) / 3600.0, 13.0, "London in July")
	equal(world.call(&"seconds_at", {"hours": 9, "summer": ""}, noon_utc) / 3600.0, 21.0, "Tokyo in July")
	equal(world.call(&"seconds_at", {"hours": -5, "summer": "america"}, noon_utc + 180 * 86400.0) / 3600.0, 7.0, "New York in December")


func test_fire_alarm_rings_and_stops() -> void:
	await start_game()
	var alarm := _prop("FireAlarm")
	var bell := _prop("FireBellHall")
	game.player.place(alarm.to_global(Vector3(0, -1.23, 0.9)))
	await physics_frames(3)
	var lever := _handle(alarm, "Pull fire alarm")
	await _aim_and_use(lever)
	check(alarm.get(&"ringing"), "no alarm")
	check(bell.is_processing(), "the bell is silent")
	check((bell.find_children("*", "AudioStreamPlayer3D", true, false)[0] as AudioStreamPlayer3D).playing, "the bell makes no sound")
	_use(lever)
	check(not alarm.get(&"ringing") and not bell.is_processing(), "the second pull did not stop it")
	_use(lever)
	alarm.set(&"_left", 0.05)
	await get_tree().create_timer(0.3).timeout
	check(not alarm.get(&"ringing") and not alarm.is_processing(), "it did not stop by itself")


func test_weight_and_fortune() -> void:
	await start_game()
	var machine := _prop("WeighingMachine")
	var station := _handle(machine, "Step on the scale") as PropStation
	_use(station)
	equal(machine.call(&"pounds"), 163, "the first weight")
	await get_tree().process_frame
	await get_tree().process_frame
	await press(&"fire")
	await wait_until(func() -> bool: return Hands.has(machine, "fortune"), 4.0, "a fortune")
	equal(game.player.station, null, "still on the scale")
	Hands.of(game.player).discard()
	_use(station)
	equal(machine.call(&"pounds"), 163, "the second weight")
	station.leave()


func test_kiosk() -> void:
	await start_game()
	var kiosk := _prop("NewsKiosk")
	var hands := Hands.of(game.player)
	game.player.place(kiosk.to_global(Vector3(0.2, 0.02, 1.0)))
	await physics_frames(3)
	await _aim_and_use(kiosk.get_node(^"Newspaper") as Interactable)
	equal(game.player.station, kiosk.get_node(^"Newspaper"), "reading the paper")
	await press(&"leave")
	_use(_handle(kiosk, "Pour a coffee"))
	await wait_until(func() -> bool: return Hands.has(kiosk, "paper_cup"), 4.0, "coffee")
	for i: int in 3:
		hands.item.on_use.call(game.player)
	equal(hands.item.title, "Paper cup", "after three sips")
	hands.discard()
	_use(_handle(kiosk, "Spin the postcards"))
	_use(_handle(kiosk, "Take a postcard"))
	equal(hands.item.id, &"postcard", "in hand")
	_use(_handle(_prop("MailSlot"), "Post something"))
	equal(Facts.value("lobby.mailed"), 1, "cards mailed")
	_prop("Mailboxes").call(&"set_open", 137, true)
	equal(_prop("Mailboxes").find_children("*", "Document", true, false).size(), 1, "the card that came back")
	_use(_handle(kiosk, "Ring the register"))
	equal(kiosk.find_children("*", "Document", true, false).size(), 2, "papers with the drawer open")


func test_polisher_drives_through_doors() -> void:
	await start_game()
	var machine := _prop("FloorPolisher")
	var station := _handle(machine, "Ride the floor polisher") as PropStation
	machine.global_position = Vector3(-5.5, 0, -10)
	machine.rotation.y = -PI / 2.0
	await physics_frames(2)
	_use(station)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return machine.global_position.x < -10.0, 12.0, "the ride through the mail room door")
	Input.action_release(&"forward")
	check((machine.get(&"_sheen") as FloorSheen).size() > 10, "no shine on the floor")
	check(absf(machine.global_position.y) < 0.05, "it left the floor")
	station.leave()
	await physics_frames(30)
	var away := game.player.global_position - machine.global_position
	check(Vector2(away.x, away.z).length() > 0.6 and absf(away.y) < 0.1, "climbed off to %s" % away)
	check(not machine.is_physics_processing() and not machine.is_processing(), "it still works while parked")
	# It never blocks the elevator.
	machine.global_position = Vector3(0, 0, 5)
	machine.rotation.y = PI
	await physics_frames(2)
	_use(station)
	Input.action_press(&"forward")
	await get_tree().create_timer(3.0).timeout
	Input.action_release(&"forward")
	check(machine.global_position.z > 2.9, "it drove into the elevator: %s" % machine.global_position)
	station.leave()
	var parked := machine.global_position
	await _reload()
	check(_prop("FloorPolisher").global_position.distance_to(parked) < 0.05, "it was moved while nobody looked")


func test_service_hall() -> void:
	await start_game()
	var player := game.player
	var hands := Hands.of(player)
	var bucket := _prop("MopBucket")
	_use(_handle(bucket, "Use mop and bucket"))
	equal(hands.item.id, &"mop", "in hand")
	player.place(Vector3(0, 0.02, -9), 0.0)
	await physics_frames(3)
	hands.item.on_use.call(player)
	equal(hands.item.data.wet, 4, "strokes left")
	check((bucket.get(&"_sheen") as FloorSheen).size() > 0, "the floor is dry")
	_use(_handle(bucket, "Use mop and bucket")) # Dip it, then put it back.
	_use(_handle(bucket, "Use mop and bucket"))
	equal(hands.item, null, "in hand after putting the mop back")
	var carton := _prop("Stock1")
	player.place(carton.global_position * Vector3(1, 0, 1) + Vector3(0, 0.02, 1.3))
	await physics_frames(3)
	await _aim_and_use(carton.find_children("*", "Interactable", true, false)[0] as Interactable)
	equal(hands.item.id, &"carton", "in hand")
	hands.item.on_use.call(player)
	hands.item.on_use.call(player)
	equal(hands.item.id, &"bulbs", "taken out of the box")
	hands.discard()
	var warning := _prop("WetFloorSign")
	_use(_handle(warning, "Move the sign"))
	player.place(Vector3(0, 0.02, -9), 0.0)
	await physics_frames(3)
	hands.item.on_use.call(player)
	equal(hands.item, null, "in hand after standing the sign")
	check(warning.visible and warning.global_position.distance_to(Vector3(0, 0, -10.1)) < 0.1, "the sign is at %s" % warning.global_position)
	await _reload()
	check(_prop("WetFloorSign").global_position.distance_to(Vector3(0, 0, -10.1)) < 0.1, "the sign went home")


func test_street_doors_only_rattle() -> void:
	await start_game()
	var doors := _prop("EntranceDoors")
	game.player.place(Vector3(1.8, 0.02, 13.6))
	await physics_frames(3)
	var station := _handle(doors, "Try the doors") as PropStation
	await _look(Vector3(2.0, 1.2, 14.85), station)
	await press(&"interact")
	await get_tree().create_timer(2.2).timeout
	check(game.player.camera.global_position.z > 14.7, "no look at the street")
	await press(&"leave")
	check(game.player.global_position.z < 14.5, "the player got out")
	check(not doors.is_processing(), "the doors keep working")


func test_the_lobby_rests() -> void:
	await start_game()
	await get_tree().create_timer(0.3).timeout
	for node: Node in game.floors.floor_root.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script != null and script.resource_path.begins_with("res://game/props/lobby/"):
			check(not node.is_processing() and not node.is_physics_processing(), "%s works while idle" % node.name)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _handle(prop: Prop, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt == prompt:
			return node as Interactable
	check(false, "%s has no \"%s\"" % [prop.name, prompt])
	return null


func _use(thing: Interactable) -> void:
	thing.use(game.player)


## Looks at the middle of something's shape, where a person would.
func _aim_and_use(thing: Interactable) -> void:
	var shape := thing.find_children("*", "CollisionShape3D", false, false)[0] as Node3D
	await _look(shape.global_position, thing)
	await press(&"interact")


## The camera can lag behind on a slow first frame, so this gives it time.
func _look(at: Vector3, thing: Interactable) -> void:
	await look_at_point(at)
	await wait_until(func() -> bool: return game.player.target == thing, 1.5, "looking at \"%s\"" % thing.prompt)


func _type(letter: int, code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.unicode = letter
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _reload() -> void:
	await game.floors.load_floor(30)
	await game.floors.load_floor(1)
	await physics_frames(2)


func test_things_left_behind() -> void:
	await start_game()
	var hands := Hands.of(game.player)
	var root := game.floors.floor_root
	var seen := 0
	for node: Node in root.find_children("*", "StaticBody3D", true, false):
		var left := node as LeftBehind
		if left == null:
			continue
		seen += 1
		var grip := left.find_children("*", "Interactable", false, false)[0] as Interactable
		check(grip.prompt.begins_with("Pick up "), "%s has no prompt" % left.thing)
		_use(grip)
		check(hands.item != null and left.is_ancestor_of(grip) and not grip.enabled, "%s was not taken" % left.thing)
		if hands.item != null and hands.item.on_use.is_valid() and left.thing not in ["suitcase", "book"]:
			hands.item.on_use.call(game.player)
		await get_tree().process_frame
	equal(seen, LeftBehind.LOOKS.size(), "things left on both storeys")
	hands.discard()


func test_lost_skates() -> void:
	await start_game()
	var skates := _prop("LeftSkates") as LostSkates
	game.player.place(skates.global_position + Vector3(-1.5, 0.05, 0.5))
	await physics_frames(3)
	_use(_handle(skates, "Put on roller skates"))
	await physics_frames(10)
	check(is_instance_valid(skates.roll), "the skates came off by themselves")
	skates.roll.end()
	_handle(skates, "Put on roller skates")


func test_night_radio() -> void:
	await start_game()
	var radio := _prop("LeftRadio")
	for prompt: String in ["Switch on the radio", "Turn the knob", "Switch off the radio", "Switch on the radio"]:
		_use(_handle(radio, prompt))


func test_left_suitcase_opens() -> void:
	await start_game()
	var hands := Hands.of(game.player)
	_use(_handle(_prop("LeftSuitcase"), "Pick up tan suitcase"))
	hands.item.on_use.call(game.player)
	await get_tree().create_timer(2.0).timeout
	check(not game.floors.floor_root.find_children("OpenCase*", "", true, false).is_empty(), "the suitcase stayed shut")


func test_harpoon_can_be_reached() -> void:
	await start_game()
	game.player.place(Vector3(5.45, 0.02, -13.4))
	await physics_frames(3)
	await _aim_and_use(_handle(_prop("LeftHarpoon"), "Pick up harpoon"))
	equal(Hands.of(game.player).item.id, &"harpoon", "in hand")
	Hands.of(game.player).put_down()
