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
