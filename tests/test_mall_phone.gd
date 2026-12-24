extends TestSuite
## The Blip kiosk on level 15: its demo phone and faceplates.

const Kiosk := preload("res://game/props/mall/phone_kiosk.gd")


func test_mall_phone_messages_and_ringtones() -> void:
	var kiosk := await _arrive()
	check(not kiosk.is_processing(), "works while nobody uses it")
	var station := await _enter(kiosk)
	equal(kiosk.mode, Kiosk.Mode.MENU, "opens on the menu")
	await press(&"fire")
	await press(&"back")
	await press(&"fire")
	equal(kiosk.mode, Kiosk.Mode.MESSAGE, "a message")
	equal(kiosk.chosen, 1, "the second one")
	for i: int in 2:
		await _backspace()
	await press(&"forward")
	await press(&"fire")
	equal(kiosk.mode, Kiosk.Mode.TUNES, "ringtones")
	for i: int in Kiosk.TUNES.size():
		await press(&"fire")
		check(kiosk.is_ringing(), "%s is silent" % Kiosk.TUNES[i][0])
		await press(&"back")
		check(not kiosk.is_ringing(), "%s goes on" % Kiosk.TUNES[i][0])
	await press(&"fire")
	station.leave()
	check(not kiosk.is_ringing(), "rings with nobody there")
	equal(kiosk.mode, Kiosk.Mode.IDLE, "after leaving")
	for message: Array in Kiosk.MESSAGES:
		for line: String in String(message[1]).split("\n"):
			check(line.length() <= 15, "too long for the screen: " + line)
			for letter: String in line:
				check(letter == " " or PixelFont.DOTS.has(letter), "the phone has no " + letter)


func test_mall_phone_trail() -> void:
	var kiosk := await _arrive()
	var station := await _enter(kiosk)
	await press(&"back")
	await press(&"fire")
	equal(kiosk.mode, Kiosk.Mode.GAME, "the game")
	check(kiosk.is_processing(), "the game stands still")
	await wait_until(func() -> bool: return kiosk.trail[0] != Vector2i(6, 6), 3.0, "a step")
	kiosk.set_process(false)
	kiosk.call(&"_start")
	kiosk.crumb = Vector2i(7, 6)
	kiosk.step()
	equal(kiosk.score, 1, "score")
	equal(kiosk.trail.size(), 5, "length")
	check(not kiosk.crumb in kiosk.trail, "a crumb under the trail")
	kiosk.crumb = Vector2i.ZERO
	await press(&"left") # Straight back is not a turn.
	kiosk.step()
	equal(kiosk.trail[0], Vector2i(8, 6), "went on")
	for turn: StringName in [&"back", &"left"]:
		await press(turn)
	kiosk.step()
	kiosk.step()
	equal(kiosk.trail[0], Vector2i(7, 7), "two turns")
	await press(&"forward")
	kiosk.step()
	equal(kiosk.mode, Kiosk.Mode.OVER, "ran into itself")
	equal(kiosk.best, 1, "best")
	check(not kiosk.is_processing(), "runs on after the end")
	await press(&"fire")
	equal(kiosk.mode, Kiosk.Mode.GAME, "again")
	equal(kiosk.score, 0, "new score")
	station.leave()
	check(not kiosk.is_processing(), "runs with nobody there")


func test_mall_phone_plates_are_remembered() -> void:
	var kiosk := await _arrive()
	var handles := kiosk.find_children("*", "Interactable", true, false).filter(
			func(node: Node) -> bool: return not node is PropStation)
	equal(handles.size(), Kiosk.PLATES.size(), "faceplates")
	var front := kiosk.get(&"_front") as MeshInstance3D
	var before := front.material_override
	(handles[2] as Interactable).use(game.player)
	equal(kiosk.plate, 2, "plate")
	check(front.material_override != before, "same color")
	kiosk.best = 9
	game.store()
	Save.reset()
	await start_game(false)
	await ride_to(15)
	kiosk = _kiosk()
	equal(kiosk.plate, 2, "plate after loading")
	equal(kiosk.best, 9, "best after loading")
	check(not (kiosk.get(&"_plates") as Array)[2].visible, "the worn plate is still on the rack")


func _arrive() -> Kiosk:
	await start_game()
	await ride_to(15)
	return _kiosk()


func _kiosk() -> Kiosk:
	return game.floors.floor_root.get_node(^"Generated/Props/S1PhoneKiosk") as Kiosk


func _enter(kiosk: Kiosk) -> PropStation:
	var station := kiosk.get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await physics_frames(3)
	return station


func _backspace() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_BACKSPACE
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
