extends TestSuite
## The lounge's jukebox and its records, the wall boxes and the little stage.


func test_every_record_can_be_played() -> void:
	var records := JukeboxCards.records()
	equal(records.size(), 13, "records")
	for record: Dictionary in records:
		var stream := Sounds.stream(Jukebox.SOUND + String(record.id))
		check(stream != null and not (stream as AudioStreamOggVorbis).loop, "%s is missing or repeats" % record.id)
		check(stream.get_length() > 85.0 and stream.get_length() < 165.0, "%s lasts %.0f s" % [record.id, stream.get_length()])
		check(FileAccess.get_file_as_bytes(Sounds.FOLDER + Jukebox.SOUND + String(record.id) + ".ogg").size() < 1200000, "%s is too big" % record.id)


func test_the_jukebox_fetches_plays_and_remembers() -> void:
	await start_game()
	var jukebox := _add("bowling_jukebox", Vector3(0, 0, -1.6)) as Jukebox
	var station := _station_of(jukebox)
	await _settle()
	await use(station, "the jukebox")
	check(station.in_use(), "the jukebox was not used")
	await press(&"back")
	await press(&"back")
	equal(jukebox.chosen, 2, "chosen after moving down twice")
	await press(&"right")
	equal(jukebox.chosen, 9, "chosen after moving across")
	await press(&"left")
	await press(&"fire")
	equal(jukebox.current, 2, "record being fetched")
	await press(&"back")
	await press(&"fire")
	equal(jukebox.queue, [3] as Array[int], "queue")
	check(not jukebox.select(3), "the same record was lined up twice running")
	await press(&"leave")
	check(await wait_until(jukebox.is_playing, 11.0, "the music"), "silence")
	equal(jukebox.doing, Jukebox.Doing.PLAY, "what it is doing")
	var saved: Variant = JSON.parse_string(JSON.stringify(jukebox.capture()))
	(saved as Dictionary)["at"] = 40.0
	jukebox.queue_free()
	var again := _add("bowling_jukebox", Vector3(0, 0, -1.6)) as Jukebox
	again.restore(saved)
	await physics_frames(3)
	equal(again.current, 2, "record after coming back")
	equal(again.queue, [3] as Array[int], "queue after coming back")
	check(again.is_playing() and (again.capture() as Dictionary).at >= 40.0, "the music did not go on where it was")


func test_the_jukebox_stops_and_goes_on() -> void:
	await start_game()
	var jukebox := _add("bowling_jukebox", Vector3(0, 0, -1.6)) as Jukebox
	jukebox.restore({"record": 5, "at": 3.0, "queue": [12], "chosen": 0})
	await physics_frames(3)
	check(jukebox.is_playing(), "nothing plays")
	jukebox.reject()
	check(not jukebox.is_playing(), "the music did not stop")
	await wait_until(func() -> bool: return jukebox.current == 12, 5.0, "the next record")
	equal(jukebox.queue.size(), 0, "records still waiting")


func test_left_alone_it_chooses() -> void:
	await start_game()
	var jukebox := (load("res://game/props/generated/bowling_jukebox.tscn") as PackedScene).instantiate() as Jukebox
	jukebox.patience_seconds = Vector2(1.0, 1.0)
	game.floors.floor_root.add_child(jukebox)
	jukebox.global_position = game.player.global_position + Vector3(0, 0, -4)
	await wait_until(func() -> bool: return jukebox.current >= 0, 4.0, "it to choose a record")


func test_wall_boxes_reach_the_jukebox() -> void:
	await start_game()
	var jukebox := _add("bowling_jukebox", Vector3(4, 0, -4)) as Jukebox
	var wall_box := _add("bowling_wall_box", Vector3(0, 0.9, -0.8))
	await _settle()
	await use(_station_of(wall_box), "the wall box")
	await press(&"right")
	equal(int(wall_box.get(&"chosen")), 4, "first record of the second page")
	await press(&"forward")
	equal(int(wall_box.get(&"chosen")), 3, "the record before it")
	await press(&"fire")
	equal(jukebox.current, 3, "record on the jukebox")


func test_the_player_can_step_on_to_the_stage() -> void:
	await start_game()
	var stage := _add("bowling_stage", Vector3(0, 0, -3.2))
	stage.global_position.y = game.player.global_position.y
	await physics_frames(10)
	game.player.place(stage.global_position + Vector3(0.4, 0.02, 2.2), 0.0, 0.0)
	Input.action_press(&"forward")
	await physics_frames(70)
	Input.action_release(&"forward")
	await physics_frames(20)
	var climbed := game.player.global_position.y - stage.global_position.y
	check(climbed > 0.15 and climbed < 0.25, "the player stands %.2f m up" % climbed)
	var switches := stage.find_children("*", "Interactable", true, false)
	(switches[0] as Interactable).use(game.player)
	equal(stage.call(&"capture"), false, "footlights after switching them off")


func test_the_microphone_answers() -> void:
	await start_game()
	var microphone := _add("bowling_microphone", Vector3(0, 0, -0.9))
	await _settle()
	await use(_station_of(microphone), "the microphone")
	check(microphone.get(&"switched_on"), "the microphone is off")
	await _press_key(KEY_4)
	equal(Captions.showing(microphone), "Is this on?", "what the player says")
	await wait_until(func() -> bool: return Captions.showing(microphone).contains("always on"), 4.0, "the answer")
	await press(&"extra")
	check(not microphone.get(&"switched_on"), "the microphone stayed on")


func test_the_drums_can_be_played() -> void:
	await start_game()
	var drums := _add("bowling_drums", Vector3(0, 0, -1.6))
	var station := _station_of(drums)
	await _settle()
	await use(station, "the drums")
	for action: StringName in [&"left", &"right", &"forward", &"back", &"extra", &"fire"]:
		var before := drums.find_children("*", "AudioStreamPlayer3D", false, false).size()
		await press(action)
		check(drums.find_children("*", "AudioStreamPlayer3D", true, false).size() >= before and drums.get_children().any(
				func(child: Node) -> bool: return child is AudioStreamPlayer3D), "no sound from " + action)
	await press(&"leave")
	check(not station.in_use(), "still at the drums")


## Puts a prop on the floor, this far from the player.
func _add(kind: String, away: Vector3) -> Prop:
	var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Prop
	game.floors.floor_root.add_child(prop)
	prop.global_position = game.player.global_position + away
	return prop


## Making a prop can take many frames' worth of time, so wait for the picture too.
func _settle() -> void:
	for i: int in 4:
		await get_tree().process_frame
	await physics_frames(3)


func _station_of(prop: Prop) -> PropStation:
	return prop.find_children("*", "PropStation", true, false)[0] as PropStation


func _press_key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
