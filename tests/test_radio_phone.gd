extends TestSuite
## The radio station's call-in line.

const DESK := ^"Generated/Props/PhoneDesk"


func test_radio_phone_book() -> void:
	var book := RadioCallers.new()
	check(book.all.size() >= 12, "only %d callers" % book.all.size())
	for caller: Dictionary in book.all:
		var nodes: Dictionary = caller.nodes
		var seen: Array[String] = ["start"]
		var ends := 0
		for id: String in seen: # Grows while it runs.
			var node: Dictionary = nodes.get(id, {})
			check(not node.is_empty(), "%s has no node %s" % [caller.id, id])
			for says: Variant in node.get("says", []):
				var line := String(says) if says is String else String(says.say)
				check(not Voice.text_of("radio_calls/" + line).is_empty(), "no line " + line)
			var ways: Array = (node.get("answers", []) as Array).map(func(one: Dictionary) -> String:
				if one.has("echo"):
					check(not Voice.text_of("radio_calls/" + String(one.echo)).is_empty(), "no line " + String(one.echo))
				return one.to)
			if node.has("to"):
				ways.append(node.to)
			if ways.is_empty():
				ends += 1
				check(node.has("log"), "%s ends at %s without a log note" % [caller.id, id])
			for way: String in ways:
				if way not in seen:
					seen.append(way)
		equal(seen.size(), nodes.size(), "nodes of %s that can be reached" % caller.id)
		check(ends > 0, "%s never ends" % caller.id)
	# Everybody gets a turn before anyone repeats.
	var met: Array[String] = []
	var total := book.all.filter(func(caller: Dictionary) -> bool: return not caller.has("line")).size()
	for turn: int in total:
		var caller := book.next("record" if turn % 2 == 0 else "", [])
		check(caller.id not in met, "%s called twice" % caller.id)
		met.append(caller.id)
		book.close(caller, 0, "", true)
	check(book.heard.is_empty(), "a new round should start")
	check(book.four_is_due(), "line 4 never lights")
	var again := RadioCallers.new()
	again.restore(JSON.parse_string(JSON.stringify(book.capture())))
	equal(again.finished, total, "finished calls after loading")
	equal(again.next("weather", []).after.has("weather"), true, "the weather brings the right people")


func test_radio_phone_call() -> void:
	var desk := await _go()
	var station := desk.get_node(^"Station") as PropStation
	desk.ring(0, "fenn")
	check(desk.is_ringing(0), "line 1 is dark")
	station.use(game.player)
	await _key(KEY_1)
	equal(desk.active, 0, "line in use")
	await _run_to_choice(desk)
	await _key(KEY_1)
	equal(desk.lines[0].node, "start", "still at the start while they think")
	await _run_to_choice(desk)
	equal(desk.lines[0].node, "me", "node after an answer")
	# Hold, and somebody else.
	await _key(KEY_H)
	equal(desk.active, -1, "line in use on hold")
	desk.ring(1, "roy")
	await _key(KEY_2)
	equal(desk.active, 1, "second line")
	# Walking away keeps them waiting. Hanging up does not.
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")
	equal(desk.lines[1].lamp, RadioCallDesk.Lamp.HELD, "line 2 after walking away")
	station.use(game.player)
	await _key(KEY_2)
	await press(&"extra")
	equal(desk.lines[1].lamp, RadioCallDesk.Lamp.OFF, "line 2 after hanging up")
	check("roy" not in desk.callers.heard, "a call cut off does not count")
	await _key(KEY_1)
	for turn: int in 2:
		await _run_to_choice(desk)
		await _key(KEY_2)
		desk._take_step()
	while desk.active >= 0:
		_skip(desk)
		await get_tree().process_frame
	check("fenn" in desk.callers.heard, "the finished call was forgotten")
	check(Facts.has("radio_call:fenn"), "no fact about the call")
	equal(desk.callers.entries.size(), 2, "calls in the log")
	await press(&"leave")
	desk.play_back()
	check(desk._playing_back, "the tape has nothing on it")
	desk.play_back()
	var log_page := desk.get_node(^"Log") as Document
	check(str(log_page.data.pages).contains("Fenn"), "the log leaves Fenn out")


func test_radio_phone_on_air_and_line_four() -> void:
	var desk := await _go()
	var air := RadioAir.on(desk)
	var told: Array[String] = []
	air.aired.connect(func(kind: StringName, id: String) -> void: told.append("%s %s" % [kind, id]))
	air.set_switch(RadioAir.Channel.PHONE, true)
	desk.ring(2, "watchman")
	desk.pick_up(2)
	await wait_until(func() -> bool: return "call radio_calls/watchman_1" in told, 4.0, "the call to go out")
	check(air.is_busy(RadioAir.Channel.PHONE), "nothing on the phone channel")
	desk.hang_up()
	check(not air.voice(RadioAir.Channel.PHONE).is_speaking(), "still talking after hanging up")
	# Line 4: nobody, until the transmitter is off.
	desk.pick_up(3)
	equal(desk.active, -1, "line 4 with the station on")
	air.set_carrier(false)
	desk.callers.remember("ivy_echo_night")
	desk.pick_up(3)
	equal(desk.active, 3, "line 4 in the dark")
	for turn: int in 2:
		await _run_to_choice(desk)
		desk._answer(0)
		desk._take_step()
	await _run_to_choice(desk)
	check("radio_calls/ivy_echo_where" in _heard and "radio_calls/ivy_echo_night" in _heard, "nothing came back on the line")
	check("radio_calls/ivy_6" in _heard and "radio_calls/ivy_7" not in _heard, "a wrong description of the room")
	desk._answer(1)
	desk._take_step()
	while desk.active >= 0:
		_skip(desk)
		await get_tree().process_frame
	equal(desk.callers.four_calls, 1, "calls on line 4")
	desk._slide_drawer(true, true)
	desk.set_lamp(false)
	desk.restore(JSON.parse_string(JSON.stringify(desk.capture())))
	check(desk.drawer_open and not desk.lamp_on, "the desk forgot itself")


var _heard: Array[String] = []


func _go() -> RadioCallDesk:
	_heard.clear()
	await start_game()
	await ride_to(52)
	var desk := game.floors.floor_root.get_node(DESK) as RadioCallDesk
	desk._ring.stop()
	desk._ring.paused = true
	game.player.place(desk.to_global(Vector3(0.7, 0.02, 0.95)), PI / 2.0)
	await physics_frames(3)
	return desk


## Jumps over whatever is being said.
func _skip(desk: RadioCallDesk) -> void:
	if not desk._speaking.is_empty():
		_heard.append(desk._speaking)
		desk._handset.quiet()
		desk._air.voice(RadioAir.Channel.PHONE).quiet()
		desk._on_said(desk._speaking)
	elif not desk._beat.is_stopped():
		desk._beat.stop()
		desk._take_step()


func _run_to_choice(desk: RadioCallDesk) -> void:
	for turn: int in 200:
		if desk.active < 0 or not desk._choices.is_empty():
			return
		_skip(desk)
		await get_tree().process_frame
	check(false, "the call never got to a choice")


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
