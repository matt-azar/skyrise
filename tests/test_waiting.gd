extends TestSuite
## Level 74, the Bureau of Pending Matters: the line, the forms, the windows, the
## things to do meanwhile, and the corridor that goes on.

const LEVEL := 74


func _enter() -> void:
	await start_game()
	await ride_to(LEVEL)


func _bureau() -> WaitingBureau:
	return WaitingBureau.of(game.player)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node("Generated/Props/" + id) as Prop


func _window(number: int) -> WaitingWindow:
	return _prop("Window%d" % number) as WaitingWindow


func _parts(node: Node) -> Array[Interactable]:
	var found: Array[Interactable] = []
	for part: Node in node.find_children("*", "Interactable", true, false):
		found.append(part as Interactable)
	return found


## Uses the part of a prop with this prompt.
func _use(id: String, prompt: String) -> void:
	for part: Interactable in _parts(_prop(id)):
		if part.prompt == prompt:
			part.use(game.player)
			await settle()
			return
	check(false, "%s has nothing called %s: %s" % [id, prompt, _parts(_prop(id)).map(func(part: Interactable) -> String: return part.prompt)])


func _key(code: Key, letter := "") -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		if not letter.is_empty():
			event.unicode = letter.unicode_at(0)
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _type(text: String) -> void:
	for letter: String in text:
		await _key(KEY_NONE, letter)
	await _key(KEY_ENTER)


func _save() -> void:
	game.floors.capture()
	check(Save.write(), "it saves")


func _go(x: float, z: float, yaw := PI) -> void:
	game.player.place(game.floors.floor_root.to_global(Vector3(x, 0.02, z)), yaw, 0.0)
	await settle()


func _stand_at(number: int) -> void:
	await _go(18.0 - 4.0 * number, 9.4)


## Steps up, and waits until the clerk has finished.
func _speak_at(number: int) -> void:
	await _stand_at(number)
	_window(number)._on_used(game.player)
	await settle()
	await _hear_out(number)


func _hear_out(number: int) -> void:
	await wait_until(func() -> bool:
		if _window(number).is_talking() and not _window(number)._busy:
			_window(number)._skip()
		return not _window(number).is_talking() and not _window(number)._busy, 20.0, "window %d to finish" % number)


func _fill(answers: Array) -> void:
	await press(&"use_held")
	check(game.player.station is WaitingReader, "F opens the folder")
	for answer: Variant in answers:
		if answer is int:
			await _key(KEY_1 + int(answer) as Key)
		else:
			await _type(answer)
	await press(&"leave")
	await settle()
	check(game.player.station == null, "the folder closes")


func test_a_matter_from_a_number_to_the_drawer() -> void:
	await _enter()
	var player := game.player
	var bureau := _bureau()
	equal(bureau.advice(), "PLEASE TAKE A NUMBER", "the board")
	await _use("Dispenser", "Take a number")
	var number: int = bureau.memory.number
	equal(number, WaitingBureau._wrap(bureau.serving + 3), "three are ahead")
	check(Hands.has(self, "waiting_ticket"), "there is a paper number")
	bureau.call_number(number, 7)
	equal(bureau.serving_at, 3, "the board sends them to window 3")
	await wait_until(func() -> bool: return _window(3).raised > 0.95, 8.0, "the shutter")
	await _speak_at(3)
	await _use("Window3", "Take your folder")
	check(Hands.has(self, "waiting_folder"), "the folder is in hand")
	await _speak_at(3)
	equal(bureau.step(), "form", "a blank form isn't enough")
	await _fill(["A fence on Garfield Street", 2, 2, "Someone"])
	equal(bureau.memory.answers["1"], {"0": "A fence on Garfield Street", "1": "One to ten years", "2": "It has a deadline", "3": "Someone"}, "form 1")
	await _speak_at(3)
	equal(bureau.step(), "photo", "window 3 is done")
	check(Hands.has(self, "waiting_folder"), "the folder comes back")
	await _go(18.75, -7.6, PI / 2.0)
	await _use("Camera", "Take a photograph")
	await wait_until(func() -> bool: return bureau.memory.get("photo", false), 12.0, "the photograph")
	check("ft" in String(bureau.memory.height), "they stood on the feet: " + str(bureau.memory.height))
	await _speak_at(6)
	equal(bureau.step(), "stamps", "window 6 wants stamps")
	await _speak_at(6)
	equal(bureau.step(), "stamps", "and has them all wrong")
	var stamps := _prop("Stamps")
	for i: int in 3:
		stamps.call(&"press", i, i)
		await wait_until(func() -> bool: return not stamps.get(&"_busy"), 6.0, "a stamp")
	check(bureau.has_stamps(), "three stamps are on the sheet")
	await _go(6.2, 8.9)
	await _use("Plant1", "Use the plant as a witness")
	check(not bureau.memory.get("witness", false), "plastic can't witness")
	await _use("Plant6", "Use the plant as a witness")
	await wait_until(func() -> bool: return bureau.memory.get("witness", false), 6.0, "the living witness")
	await _speak_at(6)
	equal(bureau.step(), "again", "another number")
	await _use("Dispenser", "Take a number")
	equal(int(bureau.memory.number), WaitingBureau._wrap(bureau.serving - 1), "it is the one before")
	bureau.call_next()
	equal(bureau.step(), "questions", "they go back one")
	await _speak_at(2)
	await _fill([0, 1, 2, "rain", 0, 1])
	check(bureau.is_filled("2"), "form 2 is filled")
	await _speak_at(2)
	equal(bureau.step(), "phone", "somebody will telephone")
	var phone := _prop("Phone2") as WaitingPhone
	check(phone.is_ringing, "the telephones ring")
	await _go(0, -3.0, 0.0)
	await _use("Phone2", "Answer the telephone")
	check(not phone.is_ringing, "it stops when it is lifted")
	for i: int in 2:
		await wait_until(func() -> bool: return not phone._answers.is_empty(), 20.0, "question %d" % (i + 1))
		await _key(KEY_2)
	equal(bureau.step(), "fee", "window 5 is content")
	await press(&"leave")
	await _speak_at(1)
	check(bureau.memory.get("billed", false), "the fee is nothing")
	await _speak_at(1)
	equal(bureau.step(), "custody", "nothing was paid")
	await _stand_at(4)
	_window(4)._on_used(player)
	await wait_until(func() -> bool:
		if _window(4).is_talking():
			_window(4)._skip()
		return not _window(4)._answers.is_empty(), 10.0, "the choice")
	await settle()
	await _key(KEY_3)
	await wait_until(func() -> bool: return not _window(4)._answers.is_empty(), 20.0, "the choice again")
	await settle()
	await _key(KEY_1)
	equal(bureau.step(), "held", "it is left here")
	await _hear_out(4)
	await wait_until(func() -> bool: return bureau.is_quiet, 15.0, "the hall to rest")
	for i: int in range(1, 9):
		check(_window(i)._wanted > 0.9, "window %d stays open" % i)
	var bank := _prop("DrawersW2") as WaitingDrawers
	check("A fence on Garfield Street" in bank.slip_in(WaitingDrawers.MINE.z * WaitingDrawers.COLUMNS + WaitingDrawers.MINE.y), "it is in the drawer")
	_save()
	await start_game(false)
	await ride_to(LEVEL)
	equal(_bureau().step(), "held", "it is still held")
	await _speak_at(4)
	equal(_bureau().step(), "kept", "and can be asked for")
	check(_window(4)._waiting_item != null, "with a receipt")


func test_the_clerks_can_skip_all_of_it() -> void:
	await _enter()
	var bureau := _bureau()
	await _go(0, 12.6, 0.0)
	await _use("Console", "Run the numbers")
	await _key(KEY_9)
	equal(bureau.step(), "custody", "straight to window four")
	check(game.player.station == null, "and up from the desk")
	await _stand_at(4)
	_window(4)._on_used(game.player)
	await wait_until(func() -> bool:
		if _window(4).is_talking():
			_window(4)._skip()
		return not _window(4)._answers.is_empty(), 10.0, "the choice")
	await settle()
	await _key(KEY_2)
	equal(bureau.step(), "kept", "it can be kept")


func test_calling_your_own_number() -> void:
	await _enter()
	var bureau := _bureau()
	await _use("Dispenser", "Take a number")
	await _go(0, 12.6, 0.0)
	await _use("Console", "Run the numbers")
	for i: int in 3:
		await press(&"forward")
	await get_tree().create_timer(0.3).timeout
	await press(&"fire")
	equal(bureau.step(), "form", "their number was called, by them")


func test_windows_shutters_and_idle_clerks() -> void:
	await _enter()
	await _stand_at(8)
	await _use("Window8", "Press the button")
	check(_window(8).is_talking(), "somebody answers")
	await _go(-14, 12.2, 0.0)
	await _use("Window8", "Raise the shutter")
	await wait_until(func() -> bool: return _window(8).raised > 0.95, 8.0, "the lever")
	await _use("Window8", "Lower the shutter")
	await wait_until(func() -> bool: return _window(8).raised < 0.05, 8.0, "the lever back")
	for i: int in range(1, 9):
		_window(i).idle()
		await settle()


func test_the_line_can_be_walked_or_opened() -> void:
	await _enter()
	await _use("Rope1", "Unclip the belt")
	check(not _prop("Rope1").get(&"is_clipped"), "it is open")
	check((_prop("Rope1").get(&"_wall") as CollisionShape3D).disabled, "and lets people through")
	_save()
	await start_game(false)
	await ride_to(LEVEL)
	check(not _prop("Rope1").get(&"is_clipped"), "it stays open")
	await _use("Rope1", "Clip the belt")
	check(_prop("Rope1").get(&"is_clipped"), "and closes")


func test_things_to_do_while_waiting() -> void:
	await _enter()
	await _use("Television", "Pull the cord")
	equal(_prop("Television").get(&"channel"), 2, "channel two")
	for i: int in 3:
		await _use("Television", "Pull the cord")
	equal(_prop("Television").get(&"channel"), 1, "and round again")
	await _use("Ledge", "Try the pen")
	equal(_prop("Ledge").get(&"tries"), 1, "the pen works")
	await _go(10.6, 0.7, 0.0)
	await _use("Beads", "Play with the beads")
	check(game.player.station != null, "the beads")
	Input.action_press(&"right")
	await physics_frames(40)
	Input.action_release(&"right")
	await press(&"leave")
	await _go(9.4, -7.6, PI / 2.0)
	await _use("Eyes", "Look into the machine")
	for i: int in 12:
		await _key(KEY_ENTER)
	await press(&"leave")
	await _go(0.5, 12.2, 0.0)
	await _use("Rolodex", "Look through the cards")
	await press(&"right")
	await press(&"leave")
	await _use("Personnel", _parts(_prop("Personnel"))[0].prompt)
	await _use("Radiator", _parts(_prop("Radiator"))[0].prompt)
	await _use("Files13", _parts(_prop("Files13"))[0].prompt)
	await _use("RecordLamp", _parts(_prop("RecordLamp"))[0].prompt)


func test_every_lost_thing_can_be_picked_up() -> void:
	await _enter()
	for i: int in range(1, 13):
		await _go(12, -12.0, 0.0)
		var part := _parts(_prop("Lost%d" % i))[0]
		part.use(game.player)
		await settle()
		check(Hands.carried(self) != null and String(Hands.carried(self).id).begins_with("waiting_lost"), "lost thing %d is in hand" % i)
		await press(&"use_held")
		await press(&"use_held")


func test_the_file_on_the_visitor() -> void:
	await _enter()
	await _go(-0.2, -9.4, 0.0)
	await _use("Record", "Read the file")
	check(game.player.station is WaitingReader, "it opens")
	for i: int in 3:
		await press(&"right")
	await press(&"leave")
	await settle()
	check(game.player.station == null, "and closes")


func test_a_suggestion_is_answered_next_time() -> void:
	await _enter()
	await _go(10.2, -4.2, 0.0)
	await _use("Suggestions", "Make a suggestion")
	await _type("More chairs")
	await wait_until(func() -> bool: return game.player.station == null, 6.0, "the slip to drop")
	_save()
	await start_game(false)
	await ride_to(LEVEL)
	equal(_prop("Suggestions").get(&"_asked"), "More chairs", "the card")
	check(not String(_prop("Suggestions").get(&"_reply")).is_empty(), "has an answer")


func test_plants_drink_and_grow() -> void:
	await _enter()
	var cup := Held.new(&"cup", "Cup", Vector3.ONE * 0.08)
	cup.data = {"water": 1.0}
	Hands.of(game.player).take(cup)
	await settle()
	await _use("Plant6", "Water it")
	equal(float(cup.data.water), 0.0, "the cup is empty")
	_save()
	await start_game(false)
	await ride_to(LEVEL)
	equal(int(_bureau().memory.get("leaves", 0)), 1, "there is a new leaf")


func test_drawers_and_urn() -> void:
	await _enter()
	var bank := _prop("DrawersS1") as WaitingDrawers
	bank.open(20)
	await settle()
	check(not bank.slip_in(20).is_empty(), "there is a slip")
	bank.open(20)
	for part: Interactable in _parts(_prop("Urn")):
		part.use(game.player)
		await settle()
	await wait_until(func() -> bool: return Hands.carried(self) != null, 5.0, "the cup to fill")
	equal(int(Hands.carried(self).data.coffee), 3, "coffee")
	await press(&"use_held")
	equal(int(Hands.carried(self).data.coffee), 2, "some of it")


func test_the_corridor_goes_on_and_lets_go() -> void:
	await _enter()
	var corridor := _prop("Corridor") as WaitingCorridor
	var player := game.player
	await _go(-18.0, -6.4, -PI / 2.0)
	equal(corridor.shift, 0, "it starts at the beginning")
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await wait_until(func() -> bool: return corridor.shift >= 6, 60.0, "six doors to go by")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	await settle()
	check(player.global_position.x < WaitingCorridor.LINE + 0.6, "they are still near the way in")
	equal(corridor._numbers[3].text, str((1 + corridor.shift) * 2 + 1), "the numbers have moved up")
	player.yaw = PI / 2.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return player.global_position.x < -17.9, 15.0, "the way out to be close")
	Input.action_release(&"forward")
	await _go(-18.0, -3.5)
	await wait_until(func() -> bool: return corridor.shift == 0, 5.0, "the numbers to begin again")


func test_four_doors_open() -> void:
	await _enter()
	var corridor := _prop("Corridor") as WaitingCorridor
	var player := game.player
	for n: int in WaitingCorridor.ROOMS:
		await _go(-10.8, -6.4, 0.0)
		corridor.carry_back(player, n - 2 - corridor.shift)
		await _go(-10.8, -6.4, 0.0)
		check(corridor.open_number(n, player), "door %d opens" % n)
		await wait_until(func() -> bool: return corridor._doors[1].tween == null or not corridor._doors[1].tween.is_running(), 4.0, "the door")
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return player.global_position.z < -8.6, 5.0, "walking into room %d" % n)
		Input.action_release(&"forward")
		var room := corridor.room_of(n)
		check(room.visible, "the room is lit")
		for part: Interactable in _parts(room):
			if part is Seat:
				continue
			part.use(player)
			await settle()
		for part: Interactable in _parts(room):
			if part is Seat:
				part.use(player)
				await settle()
				check(player.seat == part, "sitting in room %d" % n)
				player.stand()
				await settle()
	corridor._handles[1].use(player)
	corridor._handles[1].use(player)
	await settle()
