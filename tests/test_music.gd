extends TestSuite
## Pianos: every key has a recording, rolls hold real music, and keys and rolls
## make the right sounds.


func test_every_piano_key_has_a_recording() -> void:
	for kind: String in ["upright", "grand"]:
		var voice := PianoVoice.new()
		voice.kind = kind
		add_child(voice)
		for note: int in range(PianoVoice.LOW, PianoVoice.HIGH + 1):
			check(absi(voice.sample_for(note) - note) <= 4, "%s: %s has no recording near it" % [kind, PianoVoice.note_name(note)])
		voice.free()


func test_piano_rolls_are_whole() -> void:
	check(PianoRoll.ids().size() >= 5, "too few rolls")
	for id: String in PianoRoll.ids():
		var roll := PianoRoll.of(id)
		check(roll.title != "" and roll.composer != "" and roll.year > 1600 and roll.year < 1926, id + ": who wrote it")
		check(roll.seconds > 25.0 and roll.bars.size() > 7, id + ": too short")
		var last := 0.0
		var sounding: Dictionary[int, float] = {}
		for hole: Array in roll.notes:
			var note := int(hole[2])
			check(hole[0] >= last, id + ": out of order")
			check(hole[1] > 0.0 and hole[0] + hole[1] <= roll.seconds + 0.01, "%s: a note runs past the end at %.2f" % [id, hole[0]])
			check(note >= PianoVoice.LOW and note <= PianoVoice.HIGH, "%s: no key %d" % [id, note])
			check(hole[3] > 0.1 and hole[3] <= 1.0, id + ": force")
			check(hole[0] > sounding.get(note, -1.0), "%s: %s is struck while down at %.2f" % [id, PianoVoice.note_name(note), hole[0]])
			sounding[note] = hole[0] + hole[1]
			last = hole[0]
		for i: int in roll.bars.size() - 1:
			check(roll.bars[i + 1] > roll.bars[i], id + ": bars out of order")


func _piano(kind: String) -> Piano:
	var piano := (load("res://game/music/%s_piano.tscn" % kind) as PackedScene).instantiate() as Piano
	add_child(piano)
	return piano


func test_piano_keys_sound_and_stop() -> void:
	for kind: String in ["upright", "grand"]:
		var piano := _piano(kind)
		equal(Piano.near(piano), piano, "finding the piano")
		for note: int in [21, 60, 61, 108]:
			var place: Vector3 = piano.keys._places[note - 21]
			equal(piano.keys.note_at(Vector3(place.x, 0, -0.1)), note, "the key under the mouse")
		piano.seat._on_key(KEY_Z, true)
		piano.seat._on_key(KEY_E, true)
		check(piano.keys.is_down(48) and piano.keys.is_down(64), "Z and E play the wrong keys")
		equal(piano.strings.sounding(), 2, "strings sounding")
		await wait_until(func() -> bool: return piano.keys.depth(48) > 0.99, 2.0, "the key to go down")
		piano.seat._on_key(KEY_RIGHT, true)
		piano.seat._on_key(KEY_SPACE, true)
		piano.seat._on_key(KEY_Z, false) # Still the note it started.
		check(not piano.keys.is_down(48), "the key stuck")
		equal(piano.strings.sounding(), 2, "strings under the pedal")
		piano.seat._on_key(KEY_SPACE, false)
		equal(piano.strings.sounding(), 1, "strings after the pedal")
		piano.seat._finish()
		equal(piano.strings.sounding(), 0, "strings after standing up")
		await wait_until(func() -> bool: return piano.keys.depth(48) == 0.0, 2.0, "the key to come up")
		check(not piano.keys.is_processing(), "an idle keyboard still works")
		piano.free()


func test_piano_plays_a_roll_by_itself() -> void:
	var piano := _piano("upright")
	var ended: Array[String] = []
	piano.roll_ended.connect(func(id: String) -> void: ended.append(id))
	check(piano.play_roll("daisy_bell"), "no roll")
	await wait_until(func() -> bool: return piano.keys.is_down(79), 3.0, "the first note, G5")
	check(piano.strings.sounding() > 0, "the roll is silent")
	piano.clock = PianoRoll.of("daisy_bell").seconds - 0.2
	await wait_until(func() -> bool: return not piano.playing, 4.0, "the roll to end")
	equal(ended, ["daisy_bell"] as Array[String], "rolls ended")
	for note: int in range(PianoVoice.LOW, PianoVoice.HIGH + 1):
		check(not piano.keys.is_down(note), "a key is stuck down after the roll")
	var before := piano.roll_id
	piano.next_roll()
	check(piano.roll_id != before, "the roll did not change")
	var kept: Variant = piano.capture()
	piano.next_roll()
	piano.restore(kept)
	equal(piano.roll_id, kept.roll, "the roll after a save")
	check(not piano.play_roll("no_such_roll"), "a missing roll plays")
	piano.free()
