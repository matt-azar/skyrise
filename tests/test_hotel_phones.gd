extends TestSuite
## The hotel's telephones, its switchboard and the manager's safe.

const PROPS := "Generated/Props/"


func test_hotel_phones_ring_and_answer() -> void:
	await _start()
	var hotel := Hotel.of(game.floors.floor_root)
	var phone := _prop("PhonesOffice") as HotelTelephone
	var told: Array[StringName] = []
	hotel.news.connect(func(what: StringName, _about: Dictionary) -> void: told.append(what))
	hotel.tell(&"ring", {"to": "office", "from": "2402"})
	check(phone.is_ringing, "the telephone does not ring")
	await _stand_at(phone, 0.75)
	await use(_station(phone), "the telephone")
	check(phone.is_lifted and not phone.is_ringing, "picking up did not stop the ringing")
	await wait_until(func() -> bool: return phone.line.voice.line == "hotel_phones/pell_1", 4.0, "Mr. Pell")
	await wait_until(phone.line.is_asking, 9.0, "a question")
	await _key(KEY_1)
	await wait_until(func() -> bool: return phone.line.voice.line == "hotel_phones/pell_2", 4.0, "his reply")
	await press(&"extra")
	check(not phone.is_lifted and game.player.station == null, "still on the line")
	# Order something, then dial a room.
	phone.call(&"_pick_up")
	phone.line.cut()
	phone.call(&"_offer_dishes")
	(phone.get(&"_menu") as Array)[0].call()
	check(told.has(&"ordered"), "the kitchen never heard")
	var board := _prop("PhonesAnnunciator") as HotelAnnunciator
	check(board.dropped.has(HotelSwitchboard.jack_of("office")), "no flag dropped for the order")
	phone.line.cut()
	phone.call(&"_start_dialing")
	for digit: int in [2, 5, 1, 3]:
		phone.call(&"_dial", digit)
		await wait_until(func() -> bool: return not (phone.get(&"_tween") as Tween).is_running(), 3.0, "the dial")
	equal(phone.get(&"_calling"), "2513", "the room dialed")
	phone.call(&"_hang_up")


func test_hotel_phones_switchboard_shift() -> void:
	await _start()
	var board := _prop("PhonesBoard") as HotelSwitchboard
	var own := _prop("PhonesExchange") as HotelTelephone
	await _stand_at(board, 0.75)
	await use(_station(board), "the switchboard")
	board.pace = 40.0
	var rang := [false]
	Hotel.of(board).news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"ring" and about.to == "exchange":
			rang[0] = own.is_ringing or own.is_lifted)
	var wrong_once := true
	var deadline := Time.get_ticks_msec() + 60000
	while board.on_shift and Time.get_ticks_msec() < deadline:
		for one: HotelSwitchboard.Call in board.calls.duplicate():
			match one.state:
				HotelSwitchboard.WAITING:
					if board.get(&"_held") == null:
						board.act(one.from)
				HotelSwitchboard.ASKED:
					if board.get(&"_held") == null:
						board.act(one.from)
					if board.get(&"_held") == one:
						var to := HotelSwitchboard.jack_of("street" if wrong_once else String(one.facts.to))
						if board.call_at(to) == null:
							wrong_once = false
							board.act(to)
				HotelSwitchboard.PLUGGED:
					board.act(one.to)
				HotelSwitchboard.OVER:
					board.act(one.from)
		await get_tree().process_frame
	check(not board.on_shift, "the shift never ended, %d through" % board.put_through)
	equal(board.put_through, (HotelLine.data().calls as Array).size(), "calls put through")
	equal(board.long_way, 1, "calls sent the long way round")
	equal(int(Hotel.of(board).memory.exchange_best), board.long_way + board.rang_off, "the fewest mistakes")
	check((board.get(&"_card_words") as Label3D).text.contains("Fewest mistakes"), "the card doesn't name the best shift")
	check(rang[0], "the exchange's own telephone did not ring for the last call")
	await press(&"extra")
	equal(game.player.station, null, "station after leaving")


func test_hotel_phones_safe_opens() -> void:
	await _start()
	var safe := _prop("PhonesSafe") as HotelSafe
	await _stand_at(safe, 1.7)
	await use(safe.get(&"_cover") as Interactable, "the portrait")
	await wait_until(func() -> bool: return is_equal_approx((safe.get(&"_frame") as Node3D).rotation.y, deg_to_rad(-158.0)), 3.0, "the portrait")
	await physics_frames(3)
	await use(_station(safe), "the safe")
	equal(game.player.station, _station(safe), "station in use")
	for wanted: int in HotelSafe.NUMBERS:
		while safe.number != wanted:
			safe.turn(1)
		await press(&"interact")
	check(safe.is_open, "the safe stayed shut")
	await wait_until(func() -> bool: return is_equal_approx((safe.get(&"_hinge") as Node3D).rotation.y, deg_to_rad(-112.0)), 4.0, "the door")
	await physics_frames(20)
	await use(safe.find_child("TakeKey", true, false) as Interactable, "the key")
	check(Hands.has(safe, "room_key:master"), "no master key in hand")
	await use(safe.find_child("Letter", true, false) as Interactable, "the letter")
	await press(&"leave")
	var drawers := _prop("PhonesOfficeDesk") as HotelDrawers
	drawers.call(&"_slide", 0, true, true)
	await _stand_at(drawers, 0.95, -0.35)
	await use(drawers.find_children("*", "Document", true, false)[0] as Interactable, "the note in the drawer")
	check(game.player.station is Document, "the note was not picked up")


func _start() -> void:
	await start_on(22)


func _prop(id: String) -> Prop:
	return game.floors.floor_root.get_node(PROPS + id) as Prop


func _station(prop: Prop) -> PropStation:
	return prop.get_node(^"Station") as PropStation


## Stands in front of a prop, facing it.
func _stand_at(prop: Prop, away: float, side := 0.0) -> void:
	var at := prop.global_position + prop.global_basis.z * away + prop.global_basis.x * side
	at.y = game.floors.floor_root.global_position.y + 0.02
	game.player.place(at)
	await physics_frames(4)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
