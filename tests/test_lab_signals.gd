extends LabSuite
## The signals room of the secret lab: hearing, taping, decoding and answering, and the
## computer and the smaller things round it.


func _net() -> LabSignals:
	return LabSignals.of(game)


## Holds a key down for the station in use.
func _hold(action: StringName, until: Callable, what: String) -> void:
	Input.action_press(action)
	await wait_until(until, 25.0, what)
	Input.action_release(action)


## Steps away, and waits for the camera to come back to the player's eyes.
func _leave() -> void:
	await press(&"leave")
	await wait_until(func() -> bool: return game.player._station_blend <= 0.0, 3.0, "the camera to come back")


func _type(text: String) -> void:
	for letter: String in text:
		await _key(letter.unicode_at(0), letter.to_upper().unicode_at(0) as Key)


func _key(unicode: int, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## The whole activity, the way a player does it.
func test_lab_signals_first_message_from_sky_to_stamp() -> void:
	var antenna := await enter("SignalsAntenna")
	var receiver := await enter("SignalsReceiver") as LabSignalsReceiver
	var net := _net()
	var news: Array = []
	lab().news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"signal":
			news.append(about.sent))
	await stand(antenna, Vector3(0, 0, 1.0))
	await use(antenna.get_node(^"Station") as Interactable, "the antenna")
	await _hold(&"left", func() -> bool: return net.bearing <= 128.5, "the antenna to turn")
	await _hold(&"back", func() -> bool: return net.height <= 47.5, "the antenna to tip")
	equal(net.target(), "count", "what the antenna is on")
	await press(&"extra")
	check(receiver.desk.in_use(), "Q does not go to the receiver")
	await _hold(&"left", func() -> bool: return net.frequency <= 1420.6, "the first tuning")
	check(net.presence > 0.9 and net.clarity < 0.3, "wide open, it should be there but not clear: %.2f %.2f" % [net.presence, net.clarity])
	for i: int in 4:
		await press(&"forward")
	equal(LabSignals.BANDS[net.band], 50, "the bandwidth")
	await _hold(&"left", func() -> bool: return net.frequency <= 1420.41, "the fine tuning")
	check(net.clarity > 0.9, "tuned in, it should be clear: %.2f" % net.clarity)
	await press(&"fire")
	await wait_until(func() -> bool: return net.tapes.has("count"), 10.0, "the tape")
	await _leave()

	var recorder := await enter("SignalsRecorder")
	await stand(recorder, Vector3(0.1, 0, 1.0))
	await use(recorder.find_child("Take", true, false) as Interactable, "the reel")
	equal(LabSignalsReel.carried(game), "count", "the reel in hand")
	var drive := await enter("SignalsDrive1")
	await stand(drive, Vector3(0, 0, 1.1))
	await use(drive.get_node(^"Load") as Interactable, "drive 1")
	equal(net.loaded, "count", "the tape on the drive")
	check(Hands.of(game.player).item == null, "the reel is still in hand")

	var desk := await enter("SignalsDesk") as LabSignalsDesk
	await stand(desk, Vector3(0.5, 0, 1.0))
	await use(desk.get_node(^"Picture") as Interactable, "the picture tube")
	for i: int in 9:
		await press(&"left")
	equal(net.width, 17, "the width")
	await wait_until(func() -> bool: return "count" in net.seen, 6.0, "the picture to be seen")
	await press(&"fire")
	await _leave()
	var printer := await enter("SignalsPrinter") as LabSignalsPrinter
	await stand(printer, Vector3(0, 0, 1.1))
	await wait_until(func() -> bool: return not printer.is_printing(), 8.0, "the printer")
	await use(printer.get_node(^"Tear") as Interactable, "the page")
	var page: Array = Hands.of(game.player).item.data["page"].lines
	equal(page[-1], "ONE, TWO, THREE, FOUR.", "what the page says")
	equal(String(page[2]).count("*"), 17, "the top row of the picture")
	Hands.of(game.player).discard()

	var answer := await enter("SignalsAnswer")
	await stand(answer, Vector3(0, 0, 1.0))
	await use(answer.get_node(^"Station") as Interactable, "the answer panel")
	await press(&"fire")
	await press(&"right")
	await press(&"fire")
	equal(net.pattern.count("1"), 2, "lamps lit")
	for i: int in 7:
		await press(&"right")
	equal((answer as LabSignalsAnswer).button_here(), "send", "right of the last lamp")
	await press(&"fire")
	equal(net.waiting, "count", "where the answer went")
	check(not lab().has_stamp("signal"), "stamped before it was answered")
	await wait_until(func() -> bool: return lab().has_stamp("signal"), 12.0, "an answer")
	equal(news, [true, false], "the news")
	check(net.tapes.has("count+") and net.answered_to == ["count"], "no tape of the answer")
	await _leave()


func test_lab_signals_pictures_and_noise() -> void:
	await enter("SignalsReceiver")
	var net := _net()
	for source: Dictionary in net.sources():
		net.steer(Vector2(float(source.bearing) - net.bearing, float(source.height) - net.height))
		net.tune(float(source.frequency) - net.frequency)
		net.set_band(4)
		check(net.clarity > 0.7, "%s cannot be heard: %.2f" % [source.id, net.clarity])
		for reply: bool in ([false] if source.get("silent", false) else [false, true]):
			net._keep_tape(source.id, reply, net.bits_of(source, reply), 1.0)
			net.load_tape(String(source.id) + ("+" if reply else ""))
			var right := net.right_width()
			check(right >= 8 and right <= 40, "%s: the width dial does not reach %d" % [source.id, right])
			equal(net.pulses().length() % right, 0, "%s: pulses left over" % source.id)
			check(net.pulses().count("1") > 12, "%s: an empty picture" % source.id)
	# Nothing there: still a tape, and an answer that nobody answers.
	net.steer(Vector2(90 - net.bearing, 90))
	net.listen()
	check(net.hearing.is_empty(), "something is heard in empty sky")
	net.start_tape()
	await wait_until(func() -> bool: return net.tapes.has("noise"), 10.0, "a tape of nothing")
	check(net.send(), "cannot send to empty sky")
	equal(net.waiting, "", "empty sky will answer")


func test_lab_signals_steps_come_back_late() -> void:
	await enter("SignalsReceiver")
	var net := _net()
	var steps := net.source("steps")
	net.steer(Vector2(float(steps.bearing) - net.bearing, float(steps.height) - net.height))
	net.tune(float(steps.frequency) - net.frequency)
	net.set_band(4)
	await stand_on(-14.3, 6.8)
	await get_tree().create_timer(0.5).timeout
	var heard: Array[float] = []
	var before := net.clock
	net.changed.connect(func(what: StringName) -> void:
		if what == &"step":
			heard.append(net.clock - before))
	net._steps = [{"when": net.clock - 20.0, "x": -14.3, "z": 6.8}]
	var walked := net._trail.size()
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return net._trail.size() >= walked + 3, 5.0, "some steps")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return heard.size() >= 3, 8.0, "the steps again")
	check(heard[0] > LabSignals.LATE - 0.1, "they came back too soon: %.1f" % heard[0])
	var plan := net.bits_of(steps, false)
	equal(plan.length(), LabSignals.PLAN.x * LabSignals.PLAN.y, "dots in the plan")
	check(net.bits_of(steps, true).count("1") > plan.count("1"), "nobody else walks in the answer")


func test_lab_signals_computer_runs_cards() -> void:
	var punch := await enter("SignalsPunch") as LabSignalsPunch
	await stand(punch, Vector3(-0.55, 0, 0.75))
	await use(punch.get_node(^"Station") as Interactable, "the key punch")
	await _type("factors 221")
	equal(punch.typing, "FACTORS 221", "what was typed")
	await _key(0, KEY_ENTER)
	equal(LabSignalsCard.carried(game), "FACTORS 221", "the card in hand")
	var reader := await enter("SignalsReader") as LabSignalsReader
	await stand(reader, Vector3(0, 0, 0.95))
	await use(reader.get_node(^"Slot") as Interactable, "the card reader")
	var printer := await enter("SignalsPrinter") as LabSignalsPrinter
	await wait_until(func() -> bool: return printer.is_printing(), 6.0, "the printer to start")
	await wait_until(func() -> bool: return not printer.is_printing(), 10.0, "the printer to finish")
	check("\n".join(printer._lines).contains("WIDTH 17"), "221 is not 17 wide")
	var kept: Variant = JSON.parse_string(JSON.stringify(printer.capture()))
	printer.restore({"lines": []})
	printer.restore(kept)
	check("\n".join(printer._lines).contains("WIDTH 13"), "the page is not remembered")
	for card: Array in LabSignalsPrograms.CARDS + [["TIMES 7", ""], ["ADD 2 2", ""], ["PIE", ""], ["", ""]]:
		var lines := LabSignalsPrograms.run(card[0])
		check(lines.size() > 2 and lines.size() < LabSignalsPrinter.ROWS - 1, "%s prints %d lines" % [card[0], lines.size()])
		for line: String in lines:
			check(line.length() <= LabSignalsPrinter.COLUMNS, "%s prints too wide: %s" % [card[0], line])
	check("\n".join(LabSignalsPrograms.run("ADD 2 2")).ends_with("4"), "two and two")
	check("\n".join(LabSignalsPrograms.run("CALENDAR 11 1962")).contains("  *14"), "the 14th is not marked")
	var tray := await enter("SignalsTray")
	await stand(tray, Vector3(0, -0.74, 0.8))
	await use(tray.find_child("Card1", true, false) as Interactable, "a card in the tray")
	check(not LabSignalsCard.carried(game).is_empty(), "no card from the tray")


func test_lab_signals_switches_and_teleprinter() -> void:
	var desk := await enter("SignalsDesk") as LabSignalsDesk
	await stand(desk, Vector3(-0.5, 0, 1.0))
	await use(desk.get_node(^"Console") as Interactable, "the switches")
	await _key(0, KEY_6)
	await _key(0, KEY_8)
	await press(&"fire")
	await press(&"fire")
	equal(desk.total, 10, "five and five")
	var kept: Variant = JSON.parse_string(JSON.stringify(desk.capture()))
	await press(&"extra")
	equal(desk.total, 0, "cleared")
	desk.restore(kept)
	equal(desk.total, 10, "the total from a save")
	await _leave()
	var tele := await enter("SignalsTeleprinter") as LabSignalsTeleprinter
	await stand(tele, Vector3(0.15, 0, 0.9))
	await use(tele.get_node(^"Station") as Interactable, "the teleprinter")
	await _type("who is there")
	await _key(0, KEY_ENTER)
	await wait_until(func() -> bool: return "\n".join(tele._lines).contains("NOBODY IS HERE"), 8.0, "the roof to answer")
	await _leave()


func test_lab_signals_things_work() -> void:
	var frame := await enter("SignalsFrameB") as LabSignalsFrame
	await stand(frame, Vector3(0.2, 0, 1.3))
	await use(frame.find_child("Door", true, false) as Interactable, "the cabinet")
	check(frame.is_open, "the cabinet is shut")
	await get_tree().create_timer(0.9).timeout
	await use(frame.get_node(^"Lunch") as Interactable, "lunch")
	check(Hands.has(game, "lab_lunch"), "no lunch")
	Hands.of(game.player).item.on_use.call(game.player)
	var spare := await enter("SignalsDrive3")
	await stand(spare, Vector3(0, 0, 1.1))
	await use(spare.get_node(^"Load") as Interactable, "drive 3")
	check((spare as LabSignalsDrive)._left > 0.0, "drive 3 does not spin")
	var radio := await enter("SignalsRadio")
	await stand(radio, Vector3(0.1, -0.7, 0.95))
	await use(radio.get_node(^"Power") as Interactable, "the radio")
	await use(radio.get_node(^"Dial") as Interactable, "its dial")
	equal(radio.call(&"capture"), {"on": true, "tuned": 1}, "the radio")
	var lamp := await enter("SignalsSide")
	await stand(lamp, Vector3(-0.1, 0, 0.95))
	await use(lamp.get_node(^"Tea") as Interactable, "the tea")
	await use(lamp.get_node(^"Lamp") as Interactable, "the lamp")
	equal(lamp.call(&"capture"), {"on": false, "tea": false}, "the lamp and the tea")
	var globe := await enter("SignalsGlobe")
	await stand(globe, Vector3(0.4, 0, 0.85))
	await use(globe.get_node(^"Spin") as Interactable, "the globe")
	await use(globe.get_node(^"Chain") as Interactable, "its chain")
	await get_tree().create_timer(0.3).timeout
	check(bool(globe.call(&"capture").lit) and float(globe.call(&"capture").turn) > 0.0, "the globe")
	var dictation := await enter("SignalsDictation")
	await stand(dictation, Vector3(0, -0.75, 0.95))
	await use(dictation.find_children("*", "Interactable", false, false)[0] as Interactable, "the dictation")
	equal(dictation.call(&"capture"), 1, "which belt")
	var receiver := await enter("SignalsReceiver") as LabSignalsReceiver
	await stand(receiver, Vector3(0.62, 0, 1.0))
	await use(receiver.get_node(^"Headphones") as Interactable, "the headphones")
	check(receiver.worn, "the headphones are not on")
	await use(receiver.find_child("Loudspeaker", true, false) as Interactable, "the loudspeaker")
	check(not _net().speaker_on, "the loudspeaker is on")
	await stand_on(-11.5, 5.0)
	await wait_until(func() -> bool: return not receiver.worn, 2.0, "the cord to run out")
	equal(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sounds.ROOM_BUS)), 0.0, "the room is still muffled")
	var plates := await enter("SignalsWork") as LabSignalsPlates
	await stand(plates, Vector3(-0.36, 0, 0.95))
	await use(plates.get_node(^"Blink") as Interactable, "the plates")
	await wait_until(func() -> bool: return plates._plates[1].visible, 2.0, "the other plate")
	await wait_until(func() -> bool: return bool(plates.capture()), 12.0, "the plates to stop")
	var antenna := await enter("SignalsAntenna")
	await stand(antenna, Vector3(0, 0, 1.0))
	_net().steer(Vector2(-50, -40))
	await use(antenna.find_child("Stow", true, false) as Interactable, "the stow button")
	await wait_until(func() -> bool: return absf(_net().bearing - 180.0) < 0.1 and absf(_net().height - 84.0) < 0.1, 6.0, "the antenna to stow")


func test_lab_signals_are_remembered() -> void:
	await enter("SignalsReceiver")
	var net := _net()
	net._keep_tape("lamp", false, net.bits_of(net.source("lamp"), false), 1.0)
	net.load_tape("lamp")
	net.set_width(19)
	net.see()
	net.steer(Vector2(-7, -21))
	net.toggle(2, 3)
	net.waiting = "lamp"
	net._reply_in = 5.0
	var state: Variant = JSON.parse_string(JSON.stringify(net.capture()))
	net.restore({})
	equal(net.pulses(), "", "an empty save still has a tape")
	net.restore(state)
	equal(net.right_width(), 19, "the tape from a save")
	check(net.stands_up() and net.pattern.count("1") == 1, "the picture and the lamps from a save")
	await wait_until(func() -> bool: return "lamp" in net.answered_to, 12.0, "an answer that was on its way when the player left")
	var library := await enter("SignalsLibrary") as LabSignalsLibrary
	await stand(library, Vector3(0, 0, 1.0))
	await wait_until(func() -> bool: return library._pegs[1].visible, 2.0, "the answer's reel to hang in the library")
	check(not library._pegs[0].visible, "the loaded reel hangs in the library too")
	await use(library.get_node(^"Reel2") as Interactable, "a reel in the library")
	equal(LabSignalsReel.carried(game), "lamp+", "the reel from the library")
