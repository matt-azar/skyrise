extends TestSuite
## Level 16, west side: Side Three, Plug & Sons and Say When.

const Records := preload("res://game/props/mall/west16/records.gd")
const Photos := preload("res://game/props/mall/west16/photos.gd")
const Works := preload("res://game/props/mall/west16/boombox_player.gd")


func test_records_are_flipped_played_and_put_back() -> void:
	await _arrive()
	var bin := _prop("RecordsBin3")
	var many: int = (bin.get(&"records") as Array).size()
	var before: int = bin.get(&"at")
	await _enter("RecordsBin3")
	await press(&"right")
	await press(&"right")
	equal(bin.get(&"at"), before + 2, "flipped to")
	var wanted: int = bin.call(&"current")
	await press(&"fire")
	_carries(&"record")
	equal(int(Hands.carried(game.player).data.record), wanted, "record taken")
	equal((bin.get(&"records") as Array).size(), many - 1, "records left")
	# The deck plays it, at the speed that was chosen, and gives it back.
	var deck := _prop("RecordsDeck")
	deck.call(&"_on_platter", game.player)
	equal(Hands.of(game.player).item, null, "in hand")
	equal(deck.get(&"record"), wanted, "record on")
	check(deck.get(&"playing"), "not playing")
	deck.call(&"put_on", Records.index_of("mezz"))
	var speaker := deck.get(&"_speaker") as AudioStreamPlayer3D
	await wait_until(func() -> bool: return speaker.playing, 5.0, "the music")
	check(speaker.stream == Sounds.stream("loop_mall_rec_mezz"), "the wrong music")
	var station := await _enter("RecordsDeck")
	await press(&"extra")
	check(speaker.pitch_scale > 1.3, "45 is no faster than 33")
	await press(&"right")
	await get_tree().create_timer(2.0).timeout
	check(speaker.playing, "it stopped after a skip")
	await press(&"fire")
	check(not deck.get(&"playing") and not speaker.playing, "still playing with the needle up")
	station.leave()
	deck.call(&"_on_platter", game.player)
	_carries(&"record")
	await _enter("RecordsBin3")
	equal(Hands.of(game.player).item, null, "in hand at the bin")
	equal((bin.get(&"records") as Array).size(), many, "records after one went back")


func test_the_plain_record_heard_the_shop() -> void:
	await _arrive()
	var found := 0
	for node: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
		if String(node.name).begins_with("RecordsBin") and Records.WHITE in (node.get(&"records") as Array):
			found += 1
	equal(found, 1, "bins with a plain record")
	Records.heard.clear()
	for i: int in 3:
		_prop("RecordsBin1").call(&"flip", 1)
	var deck := _prop("RecordsDeck")
	deck.call(&"put_on", Records.WHITE)
	# Steps, three flips, the music on and off, and nearer steps.
	equal((deck.get(&"_then") as Array).size(), 7 + 3 + 2 + 4, "things on the record")
	await wait_until(func() -> bool: return (deck.get(&"_then") as Array).size() < 14, 8.0, "the first steps")


func test_a_mixtape_plays_in_the_boombox() -> void:
	await _arrive()
	var screen := _prop("RecordsMixtape").get_node(^"Screen") as ScreenStation
	screen.use(game.player)
	equal(game.player.station, screen, "station")
	for id: String in ["toll", "leak", "kath"]:
		screen.call(&"pick", id)
	screen.call(&"pick", "kath") # Off again.
	screen.call(&"copy")
	await wait_until(func() -> bool: return not screen.get(&"_copying"), 8.0, "the copying")
	screen.call(&"take")
	_carries(&"mixtape")
	equal(Hands.carried(game.player).data.tracks, ["toll", "leak"], "songs on the tape")
	var boombox := _prop("PlugBoombox")
	var works: Node = boombox.get(&"works")
	boombox.call(&"_on_tape", game.player)
	equal(Hands.of(game.player).item, null, "in hand")
	equal(works.get(&"mode"), Works.Mode.TAPE, "after the tape went in")
	var music := works.get(&"_music") as AudioStreamPlayer3D
	await wait_until(func() -> bool: return music.playing, 2.0, "the tape")
	# Carried off, it goes on playing.
	boombox.call(&"_on_carry", game.player)
	_carries(&"boombox")
	await physics_frames(5)
	check(music.playing and works.is_inside_tree(), "it stopped when it was picked up")
	Hands.carried(game.player).on_use.call(game.player)
	equal(works.get(&"mode"), Works.Mode.OFF, "after one press")
	Hands.carried(game.player).on_use.call(game.player)
	equal(works.get(&"mode"), Works.Mode.RADIO, "after another")
	await physics_frames(3)
	boombox.call(&"_on_carry", game.player)
	equal(boombox.get(&"works"), works, "back on the shelf")
	# The dial finds a station.
	await _enter("PlugBoombox")
	works.set(&"frequency", 88.0)
	Input.action_press(&"right")
	await wait_until(func() -> bool: return works.call(&"station_now") == 0, 4.0, "89.1")
	Input.action_release(&"right")
	game.player.station.leave()


func test_plug_and_sons_works() -> void:
	await _arrive()
	var synth := _prop("PlugSynth")
	var station := await _enter("PlugSynth")
	for key: Key in [KEY_Z, KEY_C, KEY_B, KEY_UP, KEY_DOWN, KEY_Z]:
		await _key(key)
	equal(synth.get(&"voice"), 1, "sound chosen")
	equal(synth.get(&"beat"), 1, "beat chosen")
	equal((synth.get(&"_played") as Array).size(), 4, "notes remembered")
	await _key(KEY_SPACE)
	check(synth.get(&"repeating"), "not repeating")
	station.leave()
	var sums := _prop("PlugCalculator")
	station = await _enter("PlugCalculator")
	for key: Key in [KEY_5, KEY_7]:
		await _key(key)
	sums.call(&"press_key", "*")
	await _key(KEY_2)
	await _key(KEY_ENTER)
	equal(sums.call(&"reading"), "114", "57 times 2")
	for what: String in ["/", "0", "="]:
		sums.call(&"press_key", what)
	equal(sums.call(&"reading"), "NO", "divided by nothing")
	station.leave()
	var computer := _prop("PlugComputer")
	computer.call(&"enter", "HELLO")
	await wait_until(func() -> bool: return "HELLO. YOU ARE CUSTOMER 1." in (computer.get(&"said") as Array), 3.0, "an answer")
	# The remote works from another floor.
	var sets := _prop("PlugTvs")
	sets.call(&"_on_remote", game.player)
	_carries(&"tv_remote")
	var channel: int = sets.get(&"channel")
	game.player.place(Vector3(9.0, Building.elevation(16) + 0.05, 8.0), 0.0, 0.0)
	Hands.carried(game.player).on_use.call(game.player)
	check(sets.get(&"channel") != channel, "the channel did not change")
	Hands.of(game.player).discard()
	# The scale notices who stands on it.
	var scale := _prop("PlugScale")
	game.player.place(scale.global_position + Vector3.UP * 0.05, 0.0, 0.0)
	await wait_until(func() -> bool: return scale.get(&"stood"), 2.0, "the scale")
	game.player.place(scale.global_position + Vector3(0, 0.05, -1.2), 0.0, 0.0)
	await wait_until(func() -> bool: return not scale.get(&"stood"), 2.0, "the scale to notice nobody")


func test_the_phones_ring_and_reach_the_request_line() -> void:
	await _arrive()
	var phones := _prop("PlugPhones")
	game.player.place(phones.global_position + Vector3(0, 0.05, -1.2), PI, 0.0)
	phones.set(&"_until", 0.2)
	await wait_until(func() -> bool: return phones.get(&"ringing"), 3.0, "a call")
	var station := await _enter("PlugPhones")
	check(not phones.get(&"ringing"), "still ringing with somebody on it")
	check((phones.get(&"_voice") as Voice).is_speaking(), "nobody on the line")
	await press(&"fire")
	var deck := _prop("RecordsDeck")
	check(not deck.get(&"playing"), "the deck was already playing")
	for key: Key in [KEY_5, KEY_5, KEY_5, KEY_0, KEY_1, KEY_8, KEY_7]:
		await _key(key)
	await wait_until(func() -> bool: return deck.get(&"playing"), 6.0, "the request")
	station.leave()


func test_the_late_set_is_late() -> void:
	await _arrive()
	var late := _prop("PlugLate")
	var camcorder := _prop("PlugCamcorder")
	var lens: Transform3D = camcorder.call(&"lens")
	var spot := lens.origin - lens.basis.z * 3.0
	spot.y = Building.elevation(16) + 0.05
	game.player.place(spot, 0.0, 0.0)
	await wait_until(func() -> bool: return int(late.get(&"_taken")) >= 3, 5.0, "pictures")
	var figure := late.get(&"_figure") as Node3D
	check(figure != null and figure.visible, "nobody in the picture")
	check(not game.player.camera.get_cull_mask_value(6), "the player can see the figure")
	# Every third time somebody leaves the picture, it does not.
	late.set(&"_leavings", 1)
	game.player.place(lens.origin + lens.basis.z * 1.6 - Vector3(0, lens.origin.y - spot.y, 0), 0.0, 0.0)
	var taken: int = late.get(&"_taken")
	await wait_until(func() -> bool: return int(late.get(&"_taken")) >= taken + 2, 5.0, "more pictures")
	check(figure.visible, "it left too")
	await _enter("PlugCamcorder")
	Input.action_press(&"left")
	await get_tree().create_timer(0.4).timeout
	Input.action_release(&"left")
	check(float(camcorder.get(&"pan")) > 0.1, "the camcorder did not turn")
	game.player.station.leave()


func test_a_roll_of_film() -> void:
	await _arrive()
	Photos.forget()
	var rack := _prop("PhotoRack")
	(rack.find_children("*", "Interactable", true, false)[0] as Interactable).use(game.player)
	_carries(&"disposable_camera")
	var camera := Hands.carried(game.player)
	var works := camera.get_node(^"Works")
	for i: int in 3:
		await works.call(&"shoot", game.player)
	equal(works.call(&"left"), 9, "pictures left")
	# Four go into the machine.
	var lab := _prop("PhotoLab")
	lab.call(&"_on_slot", game.player)
	equal((lab.get(&"images") as Array).size(), 4, "pictures on the roll")
	equal(game.player.station, lab.get_node(^"Station"), "station")
	lab.set(&"_left", 0.1)
	await wait_until(func() -> bool: return lab.get(&"step") == 2, 3.0, "the bath")
	var warm: float = lab.get(&"warm")
	Input.action_press(&"right")
	await get_tree().create_timer(0.3).timeout
	Input.action_release(&"right")
	check(float(lab.get(&"warm")) > warm, "the color did not change")
	await press(&"fire")
	await wait_until(func() -> bool: return lab.get(&"step") == 4, 6.0, "the printing")
	await press(&"fire")
	_carries(&"photo_envelope")
	# The table shows them, and one goes on the wall and survives a restart.
	var table := _prop("PhotoTable")
	await _enter("PhotoTable")
	equal(table.call(&"count"), 4, "prints on the table")
	await press(&"right")
	equal(table.get(&"chosen"), 1, "print chosen")
	await press(&"fire")
	_carries(&"photo_print")
	var wall := _prop("PhotoWall")
	wall.call(&"_on_frame", game.player, 2)
	equal(Hands.of(game.player).item, null, "in hand")
	check((wall.get(&"hung") as Array)[2] != null, "nothing hung")
	var kept: Variant = JSON.parse_string(JSON.stringify(wall.call(&"capture")))
	Photos.forget()
	equal(Photos.last_roll().size(), 4, "prints read back")
	wall.call(&"restore", kept)
	check((wall.get(&"hung") as Array)[2] != null, "the picture fell off the wall")
	wall.call(&"_on_frame", game.player, 2)
	_carries(&"photo_print")
	Hands.of(game.player).discard()


func test_portraits_and_enlargements() -> void:
	await _arrive()
	var studio := _prop("PhotoStudio")
	var backdrop: int = studio.get(&"backdrop")
	await _enter("PhotoStudio")
	await press(&"right")
	await wait_until(func() -> bool: return studio.get(&"backdrop") != backdrop, 3.0, "the backdrop")
	await press(&"fire")
	await wait_until(func() -> bool: return Hands.has(game.player, &"photo_print"), 6.0, "the portrait")
	equal(game.player.station, null, "station afterwards")
	Hands.of(game.player).discard()
	var bench := _prop("PhotoEnlarger")
	await _enter("PhotoEnlarger")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return float(bench.get(&"light")) > 0.6, 4.0, "light on the paper")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return bench.get(&"step") == 1, 2.0, "the tray")
	bench.set(&"light", 3.0)
	bench.set(&"developed", 1.0)
	await press(&"fire")
	_carries(&"photo_print")
	var print_: Dictionary = Hands.carried(game.player).data["print"]
	check(absf(float(print_.dark)) < 0.15 and print_.grey == 1.0, "not a good black and white print: %s" % print_.dark)
	Hands.of(game.player).discard()
	var waiting := _prop("PhotoEnvelopes")
	await _enter("PhotoEnvelopes")
	await press(&"right")
	await press(&"fire")
	check(waiting.get(&"at") == 1 and waiting.get(&"is_open"), "the second envelope is not open")
	game.player.station.leave()
	check(not waiting.get(&"is_open"), "left open")


## Uses every handle in the three shops twice, in case one has a mistake.
func test_every_handle_can_be_used() -> void:
	await _arrive()
	var uses := 0
	for round_number: int in 2:
		for prop: Node in game.floors.floor_root.get_node(^"Generated/Props").get_children():
			var id := String(prop.name)
			if not (id.begins_with("Records") or id.begins_with("Plug") or id.begins_with("Photo")) or id.begins_with("PhotoBooth"):
				continue
			for node: Node in prop.find_children("*", "Interactable", true, false):
				if not is_instance_valid(node) or node is ActivityStation or node is Seat or not (node as Interactable).enabled:
					continue
				(node as Interactable).use(game.player)
				uses += 1
		await get_tree().create_timer(1.5).timeout
	check(uses > 50, "only %d handles" % uses)


func _arrive() -> void:
	await start_game()
	await ride_to(16)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(NodePath("Generated/Props/" + id)) as Prop


func _enter(id: String) -> PropStation:
	var station := _prop(id).get_node(^"Station") as PropStation
	station.use(game.player)
	equal(game.player.station, station, "station in use")
	await physics_frames(3)
	return station


func _carries(id: StringName) -> void:
	var held := Hands.of(game.player).item
	check(held != null and held.id == id, "not carrying %s" % id)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
