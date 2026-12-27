extends TestSuite
## The radio station's transmitter room and break room.

const PROPS := "Generated/Props/"


func test_radio_transmitter_starts_in_order() -> void:
	var transmitter := await _find("Transmitter")
	var air := RadioAir.on(transmitter)
	await physics_frames(3)
	check(air.carrier, "the station should start on the air")
	transmitter.call(&"throw_carrier")
	check(not air.carrier, "the carrier switch did nothing")
	check(not transmitter.get(&"plate") and not transmitter.get(&"filaments"), "it should shut down")
	transmitter.call(&"throw_plate") # Far too early.
	check(transmitter.get(&"tripped"), "plate volts on cold tubes should trip the breaker")
	check(Captions.showing(transmitter).contains("filaments were not warm"), "it does not say why it tripped")
	transmitter.call(&"throw_filaments")
	check(not transmitter.get(&"filaments"), "nothing works until the breaker is reset")
	check(Captions.showing(transmitter).contains("Reset the main breaker"), "it does not say what to do")
	transmitter.call(&"throw_breaker")
	await wait_until(func() -> bool: return float(transmitter.get(&"_heat")) < 0.5, 4.0, "the tubes to cool")
	transmitter.call(&"throw_filaments")
	check(not transmitter.call(&"is_warm"), "tubes take time to warm")
	await wait_until(func() -> bool: return transmitter.call(&"is_warm"), 11.0, "the READY lamp")
	transmitter.call(&"throw_plate")
	check(transmitter.get(&"plate"), "plate volts should hold")
	check(float(transmitter.call(&"match_quality")) < 0.88, "the antenna should need tuning again")
	var station := transmitter.get_node(^"Station") as PropStation
	station.use(game.player)
	var way := &"right" if float(transmitter.get(&"best")) > float(transmitter.get(&"tuning")) else &"left"
	Input.action_press(way)
	await wait_until(func() -> bool: return float(transmitter.call(&"match_quality")) > 0.95, 6.0, "the wheel to find the peak")
	Input.action_release(way)
	station.leave()
	var saved: Variant = transmitter.call(&"capture")
	transmitter.call(&"throw_carrier")
	check(air.carrier, "back on the air")
	transmitter.call(&"restore", saved)
	check(transmitter.get(&"plate"), "restore forgot the plate volts")


func test_radio_transmitter_takes_a_new_tube() -> void:
	var transmitter := await _find("Transmitter")
	var bench := _prop("TransmitterBench")
	var hands := Hands.of(game.player)
	(bench.get(&"_handles") as Array)[0].use(game.player)
	check(hands.item is RadioTube, "no tube in hand")
	bench.call(&"_on_test", game.player)
	check(hands.item is RadioTube, "testing should give the tube back")
	transmitter.call(&"_on_socket", game.player)
	equal(transmitter.get(&"socket"), "good", "tube in the socket")
	equal((hands.item as RadioTube).health(), "dead", "old tube in hand")
	await wait_until(func() -> bool: return float(transmitter.get(&"_four_heat")) > 0.95, 4.0, "the new tube to glow")
	(bench.get(&"_handles") as Array)[0].use(game.player)
	equal(hands.item, null, "in hand after putting the old tube down")
	equal(bench.call(&"capture")[0], "dead", "the rack should hold it now")


func test_radio_transmitter_shortwave_finds_signals() -> void:
	var radio := await _find("TransmitterReceiver") as ShortwaveRadio
	var station := radio.get_node(^"Station") as PropStation
	game.player.place(radio.to_global(Vector3(0, -0.74, 1.0)), 0.0)
	station.use(game.player)
	for one: Dictionary in RadioAir.data("shortwave").signals:
		check(one.has("items") or one.has("follow"), "%s has nothing to say" % one.id)
		radio.tune_to(one.band, one.at)
		equal(radio.frequency(), float(one.at), String(one.id) + " is off its band")
		if one.has("items"):
			check(not radio._program(one).is_empty(), String(one.id) + " has no program")
	radio.tune_to("19m", 15.31)
	await wait_until(func() -> bool: return radio.clarity > 0.7, 3.0, "the code to come in")
	equal(radio.signal_id, "morse", "signal")
	await wait_until(func() -> bool: return "morse" in radio.found, 5.0, "the log to be written")
	check(station.hint.begins_with("Written in the log."), "nothing says that it was written down")
	Input.action_press(&"left")
	await wait_until(func() -> bool: return radio.clarity < 0.05, 3.0, "tuning away")
	Input.action_release(&"left")
	# The station is there only while the carrier is on.
	var air := RadioAir.on(radio)
	for channel: int in RadioAir.Channel.size():
		air.stop(channel)
	air.set_carrier(false)
	radio.tune_to("vhf", 108.3)
	await get_tree().create_timer(0.6).timeout
	check(radio.clarity < 0.1, "108.3 should be empty with the carrier off")
	air.set_carrier(true)
	air.play(RadioAir.Channel.DECK_A, Sounds.stream("loop_radio_hold"), &"record", "test", radio.global_position)
	await wait_until(func() -> bool: return radio.clarity > 0.7, 3.0, "Halflight to come back with the carrier")
	var saved: Variant = JSON.parse_string(JSON.stringify(radio.capture()))
	radio.restore(saved)
	equal(radio.frequency(), 108.3, "the dial after a reload")
	station.leave()


func test_radio_transmitter_log_has_room() -> void:
	var radio := await _find("TransmitterReceiver") as ShortwaveRadio
	for one: Dictionary in RadioAir.data("shortwave").signals:
		radio.note_down(one.id)
	var data := (radio.get_node(^"Log") as Document).data
	for number: int in (data.pages as Array).size():
		var page := DocumentPage.new(data, number)
		add_child(page)
		await get_tree().process_frame
		await get_tree().process_frame
		var used := page.column.get_combined_minimum_size()
		check(used.y <= page.size.y - DocumentPage.MARGIN * 1.7 and used.x <= page.size.x - DocumentPage.MARGIN * 1.4,
				"log page %d needs %s of %s" % [number + 1, used, page.size])
		page.queue_free()
		await physics_frames(2)


func test_radio_transmitter_patch_bay() -> void:
	var rack := await _find("TransmitterRack")
	rack.call(&"touch", 7)
	rack.call(&"touch", 9)
	equal((rack.get(&"cords") as Array).size(), 1, "cords")
	equal(rack.get(&"_monitored"), "TONE", "the monitor should have the tone")
	await wait_until(func() -> bool: return (rack.get(&"_speaker") as AudioStreamPlayer3D).playing, 1.0, "the tone")
	rack.call(&"touch", 0)
	rack.call(&"touch", 15)
	rack.call(&"restore", JSON.parse_string(JSON.stringify(rack.call(&"capture"))))
	equal((rack.get(&"cords") as Array).size(), 2, "cords after a reload")
	rack.call(&"touch", 9)
	equal(rack.get(&"_monitored"), "", "the monitor should go quiet")
	rack.call(&"touch", 1)
	rack.call(&"touch", 9)
	equal(rack.get(&"_monitored"), "DECK B", "the monitor should have the deck")


func test_radio_transmitter_break_room_food() -> void:
	var maker := await _find("BreakCoffee")
	var player := game.player
	var hands := Hands.of(player)
	(_prop("BreakMugs").get(&"_handles") as Array)[3].use(player)
	check(hands.item is BreakMug, "no mug in hand")
	maker.call(&"start")
	check(maker.get(&"brewing"), "the pot is not brewing")
	maker.set(&"level", 0.99)
	await wait_until(func() -> bool: return not maker.get(&"brewing"), 2.0, "the pot to fill")
	maker.call(&"_on_pour", player)
	await wait_until(func() -> bool: return (hands.item as BreakMug).coffee > 0.9, 3.0, "a full mug")
	for i: int in 6:
		hands.item.on_use.call(player)
	equal(hands.item.verb, "", "an empty mug")
	hands.item.data["water"] = 1.0 # As the tap does.
	await get_tree().process_frame
	await get_tree().process_frame
	equal(hands.item.verb, "Drink", "a mug of water")
	hands.discard()
	var fridge := _prop("BreakFridge")
	fridge.call(&"_swing", true)
	(fridge.get(&"_picks") as Array)[0].use(player)
	check(hands.item != null and hands.item.data.owner == "TILLEY", "no lunch in hand")
	for i: int in 3:
		hands.item.on_use.call(player)
	equal(hands.item, null, "in hand after lunch")
	fridge.call(&"_swing", false)
	fridge.call(&"_swing", true)
	check((fridge.get(&"_eaten") as Array)[0], "the lunch was eaten")
	var machine := _prop("BreakVending")
	machine.call(&"buy", Vector2i(1, 0))
	await wait_until(func() -> bool: return not machine.get(&"busy"), 4.0, "the snack to fall")
	(machine.get(&"_take") as Interactable).use(player)
	check(hands.item != null and String(hands.item.id).begins_with("snack:"), "no snack in hand")


func test_radio_transmitter_break_room_things() -> void:
	var lockers := await _find("BreakLockers")
	for i: int in 6:
		lockers.call(&"_on_door", game.player, i)
	var open_ones: Array = lockers.get(&"open_ones")
	check(open_ones[0] and not open_ones[3], "locker 4 should stay shut and the rest open")
	var radio := _prop("BreakRadio")
	(radio.get(&"_handle") as Interactable).use(game.player)
	equal(radio.get(&"volume"), 1, "radio volume")
	var calendar := _prop("BreakCalendar")
	for i: int in 12:
		calendar.call(&"turn")
	equal(calendar.get(&"month"), 9, "a year has twelve pages")
	_prop("BreakCards").call(&"cut")
	check(Captions.showing(lockers).contains(" of "), "the card was not named")


func _find(id: String) -> Prop:
	await start_on(52)
	return _prop(id)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop
