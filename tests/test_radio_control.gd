extends TestSuite
## The control room of the radio station: desk, decks, carts, microphone, log.

const PROPS := "Generated/Props/"


func test_the_desk_lets_channels_through() -> void:
	await _arrive()
	var air := RadioAir.on(game.player)
	var deck := _prop("ControlDeckA")
	var log_board := _prop("ControlLog")
	await wait_until(func() -> bool: return air.is_busy(RadioAir.Channel.DECK_A), 4.0, "the record that is already playing")
	equal(deck.get(&"slug"), "blue_hour_standing", "on the platter")
	check(log_board.get(&"ticks")[1] != "", "the log missed the record on the air")
	var button := _part("ControlConsole", "On2")
	game.player.place(air.global_position + Vector3(-0.5, 0.02, 1.65), PI)
	await physics_frames(2)
	await use(button, "the ON button")
	check(not air.is_open(RadioAir.Channel.DECK_A), "the button did nothing")
	await use(button, "the ON button again")
	check(air.is_open(RadioAir.Channel.DECK_A), "the button did not come back on")
	var desk := _station("ControlConsole")
	desk.use(game.player)
	await physics_frames(3)
	var before := air.faders[RadioAir.Channel.DECK_A]
	Input.action_press(&"back")
	await physics_frames(20)
	Input.action_release(&"back")
	check(air.faders[RadioAir.Channel.DECK_A] < before - 0.1, "the fader did not move")
	await press(&"left")
	await press(&"fire")
	check(air.switches[RadioAir.Channel.PHONE], "Space did not switch the channel on")
	await press(&"leave")


# At real speed: records keep the time of the sound.
func test_records_play_stop_and_turn_backward() -> void:
	await _arrive()
	var player := game.player
	var air := RadioAir.on(player)
	var deck := _prop("ControlDeckB")
	await physics_frames(5)
	player.place(air.global_position + Vector3(-1.1, 0.02, 1.5), PI / 2.0)
	Hands.of(player).take(RadioRecord.held("bossa_empty_pool"))
	await get_tree().create_timer(0.3).timeout
	await use(_part("ControlDeckB", "PutOn"), "the empty deck")
	equal(deck.get(&"slug"), "bossa_empty_pool", "on deck B")
	equal(Hands.of(player).item, null, "in hand")
	await use(_part("ControlDeckB", "Start"), "the start button")
	await use(_part("ControlDeckB", "Needle"), "the needle")
	await wait_until(func() -> bool: return air.is_busy(RadioAir.Channel.DECK_B), 4.0, "deck B to play")
	check(not air.is_open(RadioAir.Channel.DECK_B), "deck B went on the air by itself")
	await use(_part("ControlDeckB", "Speed"), "the speed switch")
	await wait_until(func() -> bool: return absf(air.speaker(RadioAir.Channel.DECK_B).pitch_scale - 1.35) < 0.01, 3.0, "45 to sound faster")
	await get_tree().create_timer(1.0).timeout
	var station := _station("ControlDeckB")
	station.use(player)
	await physics_frames(3)
	var place := float(deck.get(&"place"))
	Input.action_press(&"left")
	await get_tree().create_timer(1.4).timeout
	check(air.is_busy(RadioAir.Channel.DECK_B), "the record is silent under the hand")
	check((deck.get(&"_window") as PackedVector2Array).size() > 1000, "no music was read for the hand to play")
	Input.action_release(&"left")
	check(float(deck.get(&"rate")) < 0.0, "the record would not turn backward")
	check(float(deck.get(&"place")) < place, "the needle did not go back: %.2f then %.2f" % [place, deck.get(&"place")])
	await wait_until(func() -> bool: return bool(deck.get(&"_playing")), 3.0, "the motor to take over again")
	await press(&"leave")
	# The end of a record clicks, and says nothing.
	deck.set(&"place", 9999.0)
	await wait_until(func() -> bool: return not air.is_busy(RadioAir.Channel.DECK_B), 2.0, "the end of the record")
	check(deck.call(&"is_over"), "the record never ends")
	var saved: Dictionary = deck.call(&"capture")
	(deck as Object).call(&"take_off", player)
	check(Hands.has(player, "record"), "the record did not come off")
	deck.call(&"restore", saved)
	equal(deck.get(&"slug"), "bossa_empty_pool", "restored on deck B")


func test_a_full_hour_is_signed() -> void:
	await _arrive()
	var player := game.player
	var air := RadioAir.on(player)
	var log_board := _prop("ControlLog")
	await wait_until(func() -> bool: return log_board.get(&"ticks")[1] != "", 4.0, "the first record")
	var mic := _prop("ControlMic")
	mic.call(&"speak", 0)
	await get_tree().create_timer(0.5).timeout
	equal(log_board.get(&"ticks")[0], "", "a closed microphone was logged")
	air.set_switch(RadioAir.Channel.MIC, true)
	check(bool(_prop("ControlOnAirDoor").get(&"lit")), "the ON AIR light stayed dark")
	await physics_frames(3)
	check(log_board.get(&"ticks")[0] != "", "the station ID was not logged")
	_prop("ControlCarts").call(&"press", 6)
	await physics_frames(4)
	check(log_board.get(&"ticks")[4] != "", "the sponsor was not logged")
	_prop("ControlCarts").call(&"press", 2)
	await physics_frames(4)
	check(air.is_busy(RadioAir.Channel.CART), "the applause cart is silent")
	air.aired.emit(&"voice", "radio_mic/signoff_1")
	equal(log_board.get(&"ticks")[7], "", "signed off early")
	for thing: Array in [["voice", "radio_mic/weather_1"], ["record", "both_lanes"], ["bulletin", "x"], ["call", "x"], ["voice", "radio_mic/signoff_1"]]:
		air.aired.emit(StringName(thing[0]), thing[1])
	equal(log_board.get(&"hours"), 1, "hours finished")
	equal(log_board.get(&"clean"), 1, "clean hours")
	await wait_until(func() -> bool: return Facts.has("radio.hours"), 13.0, "somebody to sign it")


func test_small_things_of_the_control_room() -> void:
	await _arrive()
	var player := game.player
	var air := RadioAir.on(player)
	equal((load("res://game/props/radio/air_mic.gd") as GDScript).call(&"spoken_time", {"hour": 23, "minute": 50}), "11_3", "ten to twelve")
	equal((load("res://game/props/radio/air_mic.gd") as GDScript).call(&"spoken_time", {"hour": 0, "minute": 2}), "0_0", "just after midnight")
	player.place(air.global_position + Vector3(3.9, 0.02, -2.6), 0.0)
	await use(_part("ControlCartShelf", "Take1"), "a cart on the shelf")
	check(Hands.has(player, "cart"), "no cart in hand")
	player.place(air.global_position + Vector3(-1.0, 0.02, 1.7), PI)
	await use(_part("ControlCarts", "Spare"), "the spare deck")
	await use(_part("ControlCarts", "Spare"), "the loaded spare deck")
	check(air.is_busy(RadioAir.Channel.CART), "the carried cart is silent")
	var phones := _prop("ControlHeadphones")
	player.place(air.global_position + Vector3(1.2, 0.02, 0.2))
	phones.call(&"wear", true)
	await physics_frames(3)
	check(phones.get(&"worn"), "the headphones came off")
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(RadioAir.bus_of(3))) > 5.0, "the cue is no louder")
	player.place(air.global_position + Vector3(5, 0.02, -2.0))
	await physics_frames(5)
	check(not phones.get(&"worn"), "the cord has no end")
	equal(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(RadioAir.bus_of(3))), 0.0, "cue volume afterward")
	for id: String in ["ControlMug", "ControlRack"]:
		(_prop(id).find_children("*", "Interactable", true, false)[0] as Interactable).use(player)
	var chair := _prop("ControlChair").find_children("*", "Seat", true, false)[0] as Seat
	chair.use(player)
	player.yaw += 1.0
	await physics_frames(40)
	check(absf((_prop("ControlChair").get(&"_top") as Node3D).rotation.y) > 0.4, "the chair does not turn")
	player.stand()


func _arrive() -> void:
	await start_game()
	await ride_to(52)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop


func _part(prop: String, id: String) -> Interactable:
	return _prop(prop).find_child(id, true, false) as Interactable


func _station(prop: String) -> PropStation:
	return _prop(prop).get_node(^"Station") as PropStation
