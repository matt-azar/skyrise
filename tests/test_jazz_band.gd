extends TestSuite
## The band of the jazz club: its music, sitting in with it, singing, and the stage.


func _enter(prop := "") -> Node3D:
	if game == null:
		await start_game()
	if game.floors.level != 44:
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	if prop.is_empty():
		return null
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func _stand(x: float, z: float, y := 0.0) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 3.0, "the camera to come back")
	game.player.place(game.floors.floor_root.to_global(Vector3(x, y + 0.02, z)))
	await physics_frames(3)


func test_jazz_band_plays_a_tune_through() -> void:
	var band := await _enter("BandMusic") as LullBand
	check(not band.playing, "it played before anybody came")
	await _stand(0.0, 9.0)
	await wait_until(func() -> bool: return band.playing, 5.0, "the band to be playing in the hall")
	check(band.alone, "nobody asked it to")
	var beats: Array[int] = []
	var sections: Array[int] = []
	var over: Array[String] = []
	band.beat.connect(func(number: int) -> void: beats.append(number))
	band.chorus.connect(func(number: int) -> void: sections.append(number))
	band.ended.connect(func(which: String) -> void: over.append(which))
	band.play("the_lull")
	equal(band.about("the_lull").title, "The Lull", "title")
	equal(band.tunes().size(), 6, "tunes")
	await wait_until(func() -> bool: return band.beat_now() > 4.0, 30.0, "the second bar")
	var chord := band.chord_now()
	for part: StringName in LullBand.PARTS:
		var last := -1
		for step: int in 14:
			var note := band.scale_note(part, step)
			if part == &"drums":
				check(LullNotes.KIT.has(note), "no drum %d" % note)
			else:
				check(note % 12 in chord.scale, "%s: %d does not fit %s" % [part, note, chord.name])
				check(note > last or part == &"bass" or note == last and step > 9, "%s: step %d is not higher" % [part, step])
			last = note
	await wait_until(func() -> bool: return band.next_solo(&"trombone") >= 0.0 or band.next_solo(&"tenor") >= 0.0, 40.0, "a solo to be coming")
	band.clock = float(band.about("the_lull").seconds) - 0.5
	await wait_until(func() -> bool: return over.size() == 2, 20.0, "the end")
	equal(over[1], "the_lull", "what ended")
	check(beats.size() > 5 and sections.size() > 0, "beats %d, sections %d" % [beats.size(), sections.size()])
	check(not band.playing, "still playing")


func test_jazz_band_keeps_a_take_and_the_record_plays_it() -> void:
	var band := await _enter("BandMusic") as LullBand
	band.play("saints")
	band.sit_in(&"trumpet")
	equal(band.get(&"_speakers")[&"trumpet"].volume_db, LullBand.SILENT, "their own part")
	var heard: Array[int] = []
	var hear := func(_part: StringName, note: int, _force: float) -> void: heard.append(note)
	band.struck.connect(hear)
	for i: int in 12:
		var note := band.scale_note(&"trumpet", i % 5)
		band.sound_note(&"trumpet", note, 0.7)
		await physics_frames(12)
		band.let_go(&"trumpet", note)
	band.sound_note(&"tenor", 60, 0.5) # The arranger's desk does this, and it isn't theirs.
	band.let_go(&"tenor", 60)
	equal(heard.size(), 12, "notes")
	band.get_up()
	band.struck.disconnect(hear)
	var takes := JSON.parse_string(JSON.stringify(band.takes("saints"))) as Dictionary
	equal((takes.trumpet as Array).size(), 13, "notes kept")
	check(float(takes.trumpet[0][1]) > float(takes.trumpet[0][0]), "how long they had it")
	band.stop()
	for old: bool in [false, true]:
		var record := LullRecord.new()
		band.add_child(record)
		record.setup("saints", takes, old)
		record.play()
		await wait_until(func() -> bool: return record.get(&"_next")[&"trumpet"] == 13, 60.0, "the take to play")
		check(record.playing, "the record stopped")
		record.stop()
		record.queue_free()


func test_jazz_band_stops_for_a_raid() -> void:
	var band := await _enter("BandMusic") as LullBand
	var club := Lull.of(band)
	band.play("nobody_blues")
	await physics_frames(10)
	club.throw_lever()
	await wait_until(func() -> bool: return club.hiding, 3.0, "the raid")
	check(not band.playing, "the band played on through a raid")
	band.play("the_lull")
	await physics_frames(2)
	equal(band.get(&"_speakers")[&"drums"].volume_db, LullBand.SILENT, "drums at a recital")
	check(band.get(&"_speakers")[&"piano"].volume_db > -30.0, "no piano at the recital")
	await wait_until(func() -> bool: return not club.get(&"_throwing"), 6.0, "the lights")
	club.throw_lever()
	await wait_until(func() -> bool: return not club.hiding and not club.get(&"_throwing"), 6.0, "the lights again")
	check(not band.playing or band.tune != "the_lull", "the recital went on")
	band.stop()


func _key(code: Key, down: bool, shift := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	event.shift_pressed = shift
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _tap(code: Key, shift := false) -> void:
	await _key(code, true, shift)
	await physics_frames(3)
	await _key(code, false, shift)


## Where a player stands to reach each chair, on the plan.
const REACH: Dictionary[String, Vector2] = {
	"Trumpet": Vector2(5.3, 11.6), "Tenor": Vector2(5.3, 12.6), "Clarinet": Vector2(5.3, 13.45), "Trombone": Vector2(5.35, 14.0),
	"Guitar": Vector2(5.8, 13.2), "Bass": Vector2(5.95, 9.9), "Drums": Vector2(5.45, 10.9), "Piano": Vector2(5.75, 8.0),
}


func test_jazz_band_every_chair_plays() -> void:
	var band := await _enter("BandMusic") as LullBand
	var club := Lull.of(band)
	band.play("royal_garden_blues")
	for place: String in REACH:
		var prop := await _enter("Band" + place)
		var station := prop.get_node(^"Station") as PropStation
		await _stand(REACH[place].x, REACH[place].y, 0.6)
		await use(station, place)
		equal(game.player.station, station, place + " in use")
		var part := StringName(place.to_lower())
		equal(band.sitting, part, "their part")
		equal(band.get(&"_speakers")[part].volume_db, LullBand.SILENT, place + " still played by nobody")
		var heard: Array[int] = []
		var hear := func(_part: StringName, note: int, _force: float) -> void: heard.append(note)
		band.struck.connect(hear)
		var keys: Array[Key] = [KEY_Z, KEY_X, KEY_A, KEY_D, KEY_Q]
		for code: Key in keys:
			await _tap(code)
		check(heard.size() == keys.size(), "%s: %d notes from %d keys" % [place, heard.size(), keys.size()])
		if part not in [&"drums", &"bass"]:
			check(heard[-1] > heard[0], place + " does not rise from Z to Q")
		heard.clear()
		await _tap(KEY_ENTER)
		await wait_until(func() -> bool: return heard.size() >= 4, 8.0, "a lick on " + place)
		await _tap(KEY_TAB)
		heard.clear()
		if part == &"drums":
			await wait_until(func() -> bool: return heard.count(51) > 3, 8.0, "the ride to keep time")
		else:
			await _tap(KEY_Q)
			check(heard.size() > 0 and heard[-1] % 12 == 0, place + ": Q is not a C when keys are real notes")
		await _tap(KEY_TAB)
		await press(&"leave")
		equal(band.sitting, &"", "their part after getting up")
		band.struck.disconnect(hear)
		if not band.playing:
			band.play("saints")
	check(club.has_marked("sat_in"), "sitting in was not chalked up")
	check(club.has_marked("every_chair"), "every chair was not chalked up")
	equal((club.memory.band.chairs as Dictionary).size(), 8, "chairs saved")
	var saved := JSON.parse_string(JSON.stringify(club.capture())) as Dictionary
	club.restore(saved)
	check(not band.takes("royal_garden_blues").is_empty(), "takes after a save")
	band.stop()


func test_jazz_band_claps_for_a_solo() -> void:
	var band := await _enter("BandMusic") as LullBand
	var prop := await _enter("BandTenor")
	await _stand(REACH.Tenor.x, REACH.Tenor.y, 0.6)
	await use(prop.get_node(^"Station") as PropStation, "the tenor")
	var solos: Array[StringName] = []
	band.soloed.connect(func(part: StringName) -> void: solos.append(part))
	band.play("royal_garden_blues")
	check(band.next_solo(&"tenor") > 100.0, "the solo comes at once")
	check(band.wave(), "nobody saw them wave")
	check(band.next_solo(&"tenor") < 20.0, "waving brought no solo")
	band.clock = LullTunes.seconds_at(band.about(band.tune), 31.0 * 4.0)
	await wait_until(func() -> bool: return band.next_solo(&"tenor") == 0.0, 10.0, "the solo")
	equal(band.leader_now(), &"tenor", "who has it")
	for i: int in 8:
		await _tap(LullBandPlaying.ROWS[1][i], i % 3 == 0)
	band.clock = LullTunes.seconds_at(band.about(band.tune), 43.0 * 4.0 + 2.0)
	await wait_until(func() -> bool: return solos.size() == 1, 10.0, "the end of the solo")
	check(Lull.of(band).has_marked("solo"), "the solo was not chalked up")
	await press(&"leave")
	band.stop()


func test_jazz_band_singing() -> void:
	var band := await _enter("BandMusic") as LullBand
	var stand := await _enter("BandMicrophone") as LullBandMicrophone
	for tune: String in band.tunes():
		var fits := 0
		for line: Array in band.about(tune).words:
			check(LullTunes.text_of(line).length() < 64, "too long for the card: " + LullTunes.text_of(line))
			fits += line.size()
		check(fits >= LullBandMicrophone.ENOUGH, tune + " has too few words to count as a song")
	await _stand(4.2, 9.95, 0.6)
	await use(stand.get_node(^"Station") as PropStation, "the microphone")
	await _tap(KEY_4)
	await wait_until(func() -> bool: return band.playing, 8.0, "the count")
	equal(band.tune, "saints", "the fourth on the list")
	await _key(KEY_F, true)
	await wait_until(func() -> bool: return stand.sung.size() >= LullBandMicrophone.ENOUGH, 60.0, "a song to be sung by holding a key")
	await _key(KEY_F, false)
	check(Lull.of(band).has_marked("song"), "the song was not chalked up")
	await _tap(KEY_TAB)
	check(stand.humming, "not humming")
	await _tap(KEY_G)
	await press(&"leave")
	equal(band.sitting, &"", "who is singing")
	band.stop()


func test_jazz_band_leader_calls_the_tunes() -> void:
	var band := await _enter("BandMusic") as LullBand
	var leader := await _enter("BandLeader") as LullBandLeader
	await _stand(2.6, 11.75)
	await use(leader.get(&"_handles")["the_lull"] as Interactable, "the last but one on the list")
	check(band.counting, "nobody counted")
	await wait_until(func() -> bool: return band.playing, 8.0, "the count")
	equal(band.tune, "the_lull", "what they play")
	await use(leader.get(&"_stop") as Interactable, "enough")
	check(not band.playing, "the band did not stop")
	var amplifier := await _enter("BandAmplifier") as LullBandAmplifier
	await _stand(6.75, 12.95, 0.6)
	await use(amplifier.get(&"_handle") as Interactable, "the amplifier")
	check(not band.amplified, "the guitar is as loud as ever")
	amplifier.restore(true)
	check(band.amplified, "the amplifier forgot")
