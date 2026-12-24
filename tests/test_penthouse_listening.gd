extends PenthouseSuite
## The listening room: records, needle, speeds, radio, cello and clockwork.


func test_play_a_record() -> void:
	var console := await enter("ListeningConsole")
	var rack := await enter("ListeningRack")
	var hands := Hands.of(game.player)
	equal(console.get("disc"), "all_alone", "what was left on the platter")
	equal((rack.get("slots") as Array).count(""), 1, "gaps in the rack")
	check(not console.call("is_playing"), "it should be quiet at first")

	await stand(console, Vector3(-0.2, 0, 0.75))
	look_at_point(console.to_global(Vector3(-0.38, 0.93, 0.06)))
	await wait_until(func() -> bool: return game.player.target != null, 2.0, "the platter")
	check(game.player.target != null and game.player.target.prompt == "Take the record off", "the platter is out of reach, found " + (game.player.target.prompt if game.player.target != null else "nothing"))
	game.player.target.use(game.player)
	equal(PenthouseRecords.carried(console), "all_alone", "the record in hand")
	equal(console.get("disc"), "", "the empty platter")

	await stand(rack, Vector3(-0.5, 0, 0.95) + Vector3.DOWN * rack.position.y)
	look_at_point(rack.to_global(Vector3(-0.555, 0.62, 0.05)))
	await physics_frames(4)
	check(game.player.target != null and game.player.target.prompt.begins_with("Swap for The Girl"), "a record on the wall is out of reach")
	game.player.target.use(game.player)
	equal(PenthouseRecords.carried(console), "flaxen_hair", "the record taken from the rack")
	hands.item.on_use.call(game.player)
	check(hands.item.data.over, "the sleeve did not turn over")

	console.call("_use_platter", game.player)
	equal(console.get("disc"), "flaxen_hair", "the record on the platter")
	check(hands.item == null, "the sleeve is still in hand")
	console.call("lower")
	await wait_until(func() -> bool: return console.call("seconds") > 0.4, 4.0, "the song to move on")
	check(console.call("is_playing"), "nothing plays")

	# The needle decides where in the song it is, and speed changes the pitch.
	console.set("place", 0.5)
	console.call("set_speed", 33)
	await get_tree().create_timer(1.2).timeout
	var speaker := console.get("_speaker") as AudioStreamPlayer3D
	check(absf(speaker.pitch_scale - 33.0 / 78.0) < 0.02, "33 turns should be slower: %f" % speaker.pitch_scale)
	console.set("place", 0.9999)
	await wait_until(func() -> bool: return (console.get("_crackle") as AudioStreamPlayer3D).playing, 3.0, "the last groove")

	var state: Dictionary = JSON.parse_string(JSON.stringify(console.call("capture")))
	console.call("start", false)
	console.call("lift")
	console.call("put_on", "tin_roof")
	console.call("restore", state)
	equal(console.get("disc"), "flaxen_hair", "the remembered record")
	check(console.get("needle_down") and int(console.get("rpm")) == 33, "the needle and speed were forgotten")


func test_station_steers_the_needle() -> void:
	var console := await enter("ListeningConsole")
	console.call("restore", {"disc": "reverie", "motor": true, "down": false, "rpm": 78, "place": 0.2})
	await stand(console, Vector3(-0.3, 0, 0.85))
	(console.get_node("Station") as PropStation).use(game.player)
	await physics_frames(5)
	Input.action_press(&"left")
	await get_tree().create_timer(0.6).timeout
	Input.action_release(&"left")
	check(float(console.get("place")) > 0.3, "the arm did not move in")
	press(&"fire")
	await physics_frames(3)
	check(console.get("needle_down"), "the needle did not go down")
	press(&"extra")
	await physics_frames(3)
	check(not console.get("motor"), "the motor did not stop")
	press(&"leave")
	await physics_frames(3)
	check(game.player.station == null, "still at the record player")


func test_lost_records_come_back() -> void:
	var rack := await enter("ListeningRack")
	var console := await enter("ListeningConsole")
	console.call("restore", {"disc": "", "motor": false, "down": false, "rpm": 78, "place": 0.0})
	rack.call("restore", ["", "", "", "", "", "", "", ""])
	rack.call("_find_lost")
	equal((rack.get("slots") as Array).count(""), 0, "records still missing")
	var cabinet := await enter("ListeningCabinetRecords")
	cabinet.call("_swing", 1, true)
	cabinet.call("_take", game.player)
	equal(PenthouseRecords.carried(rack), "the_room", "the unlabeled record")
	check(not cabinet.get("has_record"), "it is in two places")
	Hands.of(game.player).discard()
	rack.call("_find_lost")
	check(cabinet.get("has_record"), "the unlabeled record is gone for good")
	await get_tree().create_timer(1.0).timeout # Let the sounds finish.


func test_radio_finds_stations() -> void:
	var radio := await enter("ListeningRadio")
	radio.call("_flip")
	radio.set("dial", 66.0)
	var voice := radio.get("_voice") as Voice
	await wait_until(func() -> bool: return voice.is_speaking(), 6.0, "the count")
	check(voice.line.begins_with("penthouse_listening/count"), "wrong station")
	radio.set("dial", 77.0)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not voice.is_speaking(), "the voice went on between stations")
	radio.call("_flip")
	await wait_until(func() -> bool: return not radio.is_processing(), 3.0, "the radio to go quiet")


func test_clockwork_and_cello() -> void:
	var metronome := await enter("ListeningMetronome")
	metronome.call("_set_going", true)
	await get_tree().create_timer(0.3).timeout
	check(metronome.get("ticking"), "the metronome does not go")
	metronome.set("spring", 0.05)
	await wait_until(func() -> bool: return not metronome.get("ticking"), 2.0, "the spring to run down")
	metronome.call("_wind", game.player)
	check(float(metronome.get("spring")) > 50.0, "winding did nothing")
	var box := await enter("ListeningMusicBox")
	box.call("_swing", true)
	check((box.get("_tune") as AudioStreamPlayer3D).playing, "the music box is silent")
	box.call("_swing", false)
	var cello := await enter("ListeningCello")
	for note: Array in [[1, 2], [1, 5], [2, 3], [2, 2], [2, 0]]:
		cello.set("_string", note[0])
		cello.set("_finger", note[1])
		cello.call("pluck")
	check(cello.get("_answering"), "nobody answered the first five notes")


func test_everything_in_reach() -> void:
	# Each: prop, where to stand, where to look, the start of the prompt.
	for spot: Array in [
		["ListeningConsole", Vector3(0.0, 0, 0.75), Vector3(0.14, 0.93, 0.13), "Stop the motor"],
		["ListeningConsole", Vector3(0.0, 0, 0.75), Vector3(0.26, 0.92, 0.13), "Speed"],
		["ListeningConsole", Vector3(-0.3, 0, 0.8), Vector3(-0.3, 0.82, 0.32), "Use the record player"],
		["ListeningCabinetRecords", Vector3(0.4, 0, 1.0), Vector3(0.4, 0.33, 0.22), "Open the door"],
		["ListeningRadio", Vector3(0, -0.65, 0.9), Vector3(0.05, 0.18, 0.14), "Tune the radio"],
		["ListeningRadio", Vector3(0, -0.65, 0.9), Vector3(-0.11, 0.09, 0.16), "Switch on"],
		["ListeningClock", Vector3(0, -0.65, 0.9), Vector3(0, 0.12, 0.08), "Wind the clock"],
		["ListeningMetronome", Vector3(0, -0.57, 0.8), Vector3(0, 0.07, 0.09), "Set it going"],
		["ListeningMetronome", Vector3(0, -0.57, 0.8), Vector3(0, 0.2, 0.08), "Adagio"],
		["ListeningMetronome", Vector3(0.8, -0.57, 0.3), Vector3(0.1, 0.06, 0), "Wind it"],
		["ListeningMusicBox", Vector3(0, -0.57, 0.9), Vector3(0, 0.07, 0.05), "Open the lid"],
		["ListeningCello", Vector3(0.1, 0, 1.1), Vector3(0, 0.25, 0.2), "Pluck the cello"],
		["ListeningStand", Vector3(0, 0, 0.8), Vector3(0, 1.17, 0.03), "Read the sheet music"],
		["ListeningCup", Vector3(-0.2, -0.57, -0.75), Vector3(0, 0.05, 0), "Take a sip"],
		["ListeningLampFloor", Vector3(0.5, 0, -0.5), Vector3(0, 1.4, 0), "Switch off"],
		["ListeningLampCouch", Vector3(0.6, -0.57, 0.3), Vector3(0, 0.3, 0), "Switch off"],
		["ListeningLog", Vector3(0.0, -0.421, -0.7), Vector3.ZERO, "Read"],
		["ListeningLetter", Vector3(0.0, -0.421, -0.7), Vector3.ZERO, "Read"],
		["ListeningCard", Vector3(0.0, -0.651, 0.8), Vector3.ZERO, "Read"],
	]:
		var prop := await enter(spot[0])
		if prop == null:
			continue
		await stand(prop, spot[1])
		await look_at_point(prop.to_global(spot[2]))
		await physics_frames(4)
		var target := game.player.target
		check(target != null and target.prompt.begins_with(spot[3]), "%s: wanted '%s', got '%s'" % [spot[0], spot[3], target.prompt if target != null else "nothing"])
