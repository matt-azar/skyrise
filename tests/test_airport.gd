extends TestSuite
## Concourse D: the board, the carousel, the walkways and everything at the gates.


## Loads baggage claim (0) or the departures storey (1), and returns a prop by node name.
func _enter(prop: String, storey := 1) -> Node3D:
	if game == null:
		await start_game()
	if game.floors.floor_root == null or game.floors.floor_root.get_node_or_null("Generated/Props/Hub") == null:
		await game.floors.load_floor(40 + storey)
	game.elevator.place_at(40 + storey)
	var found := _find(prop)
	check(found != null, "no prop called " + prop)
	return found



func _find(prop: String) -> Node3D:
	return game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D


func _airport() -> Airport:
	return _find("Hub") as Airport


## Puts the player at a place given from a prop's origin, looking at another.
func _stand(prop: Node3D, at: Vector3, looking := Vector3.INF) -> void:
	game.player.place(prop.to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)
	if looking != Vector3.INF:
		await look_at_point(prop.to_global(looking))


func _used(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "%s has nothing called '%s'" % [prop.name, prompt])
	return null


func _hand() -> Held:
	return Hands.of(game.player).item


func test_board_fills_and_answers() -> void:
	var board := await _enter("Board") as AirportBoard
	await _stand(board, Vector3(0, 0, 5.0), Vector3(0, 1.8, 0))
	await wait_until(func() -> bool: return not board.rows.is_empty(), 10.0, "the board to wake")
	check(board.is_moving(), "no flaps moved")
	await wait_until(func() -> bool: return not board.is_moving(), 14.0, "the flaps to settle")
	check(board.text_of(0).contains(String(board.rows[0].to)), "row 1 says " + board.text_of(0))
	check(board.text_of(AirportBoard.FLIGHTS).begins_with("WELCOME TO CONCOURSE D"), "last line: " + board.text_of(AirportBoard.FLIGHTS))
	var info := _find("Info") as AirportInfo
	await _stand(info, Vector3(0, 0, 0.75), Vector3(0, 1.14, 0.02))
	await use(_used(info, "Ask the board"), "the keys")
	check(game.player.station != null, "the keys took nobody")
	for letter: String in "why?":
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = letter.unicode_at(0)
		info._on_pressed(key)
	equal(info.text, "WHY?", "typed")
	await wait_until(func() -> bool: return board.text_of(AirportBoard.FLIGHTS).strip_edges() == "WHY?", 9.0, "the question on the board")
	var enter := InputEventKey.new()
	enter.pressed = true
	enter.keycode = KEY_ENTER
	info._on_pressed(enter)
	await wait_until(func() -> bool: return board.text_of(AirportBoard.FLIGHTS).strip_edges() == "FOR OPERATIONAL REASONS.", 14.0, "the answer")
	game.player.station.leave()
	await clean_up()


func test_words_fit_the_board() -> void:
	var data := Airport.flights()
	for flight: Dictionary in data.departures:
		var fields := [flight.time, flight.to, flight.flight, flight.gate, flight.remark]
		for i: int in fields.size():
			check(String(fields[i]).length() <= AirportBoard.FIELDS[i], "'%s' is too long" % fields[i])
		for then: String in flight.then:
			check(then.length() <= AirportBoard.FIELDS[4], "'%s' is too long" % then)
	var lines: Array = [data.greeting] + data.usual_answers
	for rule: Array in data.answers:
		lines.append(rule[1])
	for ticket: Dictionary in data.tickets:
		lines.append("BAGS FROM %s ARE AT CAROUSEL 1" % ticket.to)
	for line: String in lines:
		check(line.length() <= AirportBoard.LINE, "'%s' is too long" % line)
		for letter: String in line:
			check(AirportBoard.LETTERS.contains(letter), "no flap for '%s'" % letter)


func test_walkway_carries_and_stops() -> void:
	var walkway := await _enter("WalkwayWestOn") as AirportWalkway
	await _stand(walkway, Vector3(-3.0, 0.05, 0))
	var from := walkway.to_local(game.player.global_position).x
	await physics_frames(60)
	var gone := walkway.to_local(game.player.global_position).x - from
	check(gone > 0.5, "carried %.2f m in a second" % gone)
	await wait_until(func() -> bool: return walkway.to_local(game.player.global_position).x > walkway.length / 2.0 - 0.6, 14.0, "the end of the walkway")
	await physics_frames(60)
	var end := walkway.to_local(game.player.global_position)
	check(end.x < walkway.length / 2.0 + 0.6 and absf(end.y) < 0.3, "left at %s" % end)
	Input.action_press(&"forward")
	game.player.yaw = walkway.global_rotation.y - PI / 2.0
	await physics_frames(50)
	Input.action_release(&"forward")
	check(walkway.to_local(game.player.global_position).x > walkway.length / 2.0 + 0.6, "stuck at the comb")
	walkway.toggle()
	await wait_until(func() -> bool: return walkway.speed == 0.0, 5.0, "the walkway to stop")
	check(not walkway.running, "still running")
	var kept: Variant = walkway.capture()
	walkway.toggle()
	walkway.restore(kept)
	check(not walkway.running and walkway.speed == 0.0, "forgot it was stopped")
	await clean_up()


## Every walkway can be walked onto from both ends.
func test_walkways_can_be_walked_onto() -> void:
	for id: String in ["WalkwayWestBack", "WalkwayWestOn", "WalkwayEastBack", "WalkwayEastOn"]:
		var walkway := await _enter(id) as AirportWalkway
		for side: float in [-1.0, 1.0]:
			walkway.running = false
			walkway.speed = 0.0
			await _stand(walkway, Vector3(side * (walkway.length / 2.0 + 1.0), 0, 0))
			game.player.yaw = walkway.global_rotation.y + side * PI / 2.0
			Input.action_press(&"forward")
			await physics_frames(55)
			Input.action_release(&"forward")
			check(absf(walkway.to_local(game.player.global_position).x) < walkway.length / 2.0 - 0.5, "%s: stopped at %s" % [id, walkway.to_local(game.player.global_position)])
	await clean_up()


func test_carousel_delivers() -> void:
	var carousel := await _enter("Carousel1", 0) as AirportCarousel
	await _stand(carousel, Vector3(-3.0, 0, 3.0))
	await wait_until(func() -> bool: return carousel.running, 12.0, "the buzzer and the belt")
	var first := carousel.find_children("*", "AirportCase", false, false)[0] as AirportCase
	await wait_until(func() -> bool: return first.visible and first.position.z > 1.6, 25.0, "the first case")
	await _stand(carousel, Vector3(-3.0, 0, first.position.z + 0.2))
	var grip := _used(carousel, "Lift off")
	grip.use(game.player)
	check(_hand() is AirportCase, "nothing lifted")
	var which := (_hand() as AirportCase).which()
	check(not carousel.is_riding(which), "it is in two places")
	# Open it on the floor.
	await _stand(carousel, Vector3(-4.6, 0, 3.0), Vector3(-5.6, 0, 3.0))
	var dropped := Hands.of(game.player).put_down()
	await physics_frames(50)
	var opened := AirportOpenCase.unpack(dropped)
	check(opened != null, "it did not open")
	await get_tree().create_timer(1.5).timeout
	check(opened.case.lid.rotation.x < -1.5, "the lid is shut")
	check(opened.find_children("*", "Interactable", true, false).size() >= 3, "too little in it")
	opened.close()
	await get_tree().create_timer(1.4).timeout
	var again: Hands.Dropped = null
	for child: Node in game.floors.floor_root.get_children():
		if child is Hands.Dropped:
			again = child
	check(again != null, "the case is gone after closing")
	Hands.of(game.player).take(again.item)
	again.queue_free()
	await _stand(carousel, Vector3(-2.7, 0, 3.0))
	_used(carousel, "Put").use(game.player)
	check(carousel.is_riding(which) and _hand() == null, "it did not go back on the belt")
	carousel.rest()
	check(not carousel.running, "the belt runs on")
	await clean_up()


## Each case can be opened and everything in it looked at.
func test_every_case_opens() -> void:
	await _enter("Carousel1", 0)
	for which: String in AirportCase.all():
		var player := game.player
		player.place(_airport().to_global(Vector3(-4, 0.02, 3.4)), PI)
		await physics_frames(2)
		Hands.of(player).take(AirportCase.new(which))
		var case := _hand() as AirportCase
		check(case.tag() != "" and case.title != "", which + " has no tag")
		(case.on_use as Callable).call(player)
		await get_tree().create_timer(1.3).timeout
		var open: AirportOpenCase = null
		for node: Node in game.floors.floor_root.find_children("*", "AirportOpenCase", true, false):
			open = node as AirportOpenCase
		check(open != null, which + " did not open")
		if open == null:
			continue
		var things := open.find_children("*", "Interactable", true, false)
		check(things.size() >= 2, "%s holds %d things" % [which, things.size()])
		for thing: Node in things:
			if is_instance_valid(thing) and (thing as Interactable).enabled and not (thing as Interactable).prompt.begins_with("Close the"):
				(thing as Interactable).use(player)
				await get_tree().process_frame
		if _hand() != null:
			Hands.of(player).discard()
		open.free()
	await clean_up()


func test_check_in_prints_and_the_bridge_turns() -> void:
	var desk := await _enter("CheckinDesk") as AirportCheckin
	await _stand(desk, Vector3(-0.5, 0, 0.9))
	desk.print_pass(1)
	await wait_until(func() -> bool: return _used_quiet(desk, "Take") != null, 6.0, "the pass")
	_used(desk, "Take").use(game.player)
	check(_hand() is AirportPass, "no pass in hand")
	var bridge := _find("Bridge") as AirportBridge
	check(bridge.door.locked, "the gate is open to anyone")
	var gate := _find("DeskD4") as AirportGateDesk
	await _stand(gate, Vector3(0, 0, 0.9))
	_used(gate, "Scan").use(game.player)
	check(not bridge.door.locked and bridge.door.is_open, "the pass did not open the gate")
	# In at the near end, on toward the far one.
	await get_tree().create_timer(0.8).timeout
	await _stand(bridge, Vector3(0, 0, 6.0))
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await wait_until(func() -> bool: return bridge.crossed, 8.0, "the middle of the bridge")
	Input.action_release(&"sprint")
	Input.action_release(&"forward")
	await physics_frames(2)
	var at := bridge.to_local(game.player.global_position)
	check(at.z > -0.05 and at.z < 2.0, "turned to %s" % at)
	check(absf(wrapf(game.player.yaw - PI, -PI, PI)) < 0.05, "facing %.2f" % game.player.yaw)
	# The door ahead is the one they came in by.
	bridge.door._handle.use(game.player)
	await get_tree().create_timer(0.9).timeout
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return _airport().times_flown() == 1, 12.0, "to arrive")
	Input.action_release(&"forward")
	await get_tree().create_timer(1.2).timeout
	check(bridge.door.locked and not bridge.door.is_open, "the gate stayed open")
	check((_find("Carousel1") as AirportCarousel).is_riding(AirportCase.YOURS), "their own case did not come")
	await clean_up()


func _used_quiet(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).enabled and (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	return null


## Nobody can be shut in the bridge, even without a pass.
func test_the_bridge_lets_people_out() -> void:
	var bridge := await _enter("Bridge") as AirportBridge
	await _stand(bridge, Vector3(0, 0, 6.6), Vector3(0, 1.2, 7.9))
	check(bridge.door.locked, "not locked")
	bridge.door._handle.use(game.player)
	check(bridge.door.is_open, "shut in")
	await clean_up()


func test_checkpoint() -> void:
	var xray := await _enter("Xray") as AirportXray
	await _stand(xray, Vector3(-0.6, 0, 1.2))
	Hands.of(game.player).take(AirportCase.new("tan"))
	xray._start(game.player)
	check(xray.is_busy() and _hand() == null, "the belt did not take the case")
	await wait_until(func() -> bool: return not xray.is_busy(), 12.0, "the belt")
	_used(xray, "Take").use(game.player)
	check(_hand() is AirportCase, "the case is still inside")
	Hands.of(game.player).discard()
	xray._start(game.player)
	check(xray.is_busy(), "it does not run empty")
	var detector := _find("Detector") as AirportDetector
	check(detector.photograph() == null, "a photograph of nobody yet")
	await _stand(detector, Vector3(0, 0, 0.9))
	game.player.yaw = detector.global_rotation.y
	Input.action_press(&"forward")
	await physics_frames(50)
	Input.action_release(&"forward")
	equal(detector.passes, 1, "times through")
	check(detector.photograph() != null, "no photograph")
	await clean_up()


func test_scale_sends_cases_down() -> void:
	var desk := await _enter("CheckinDesk") as AirportCheckin
	await _stand(desk, Vector3(0.95, 0, 1.9))
	Hands.of(game.player).take(AirportCase.new("yours"))
	desk._weigh(game.player)
	await get_tree().create_timer(2.0).timeout
	equal(desk._readout.text, "%.1f" % float(AirportCase.all()["yours"].kg), "the scale")
	desk._send_down(game.player)
	await wait_until(func() -> bool: return (_find("Carousel1") as AirportCarousel).is_riding("yours"), 6.0, "the case downstairs")
	await clean_up()


func test_lost_and_found() -> void:
	var lost := await _enter("LostCounter", 0) as AirportLost
	await _stand(lost, Vector3(0, 0, 1.0), Vector3(0.6, 1.06, 0))
	lost.report(0)
	await get_tree().create_timer(4.6).timeout
	equal(lost.wanted, 0, "it was found while watched")
	await _stand(lost, Vector3(0, 0, 1.0), Vector3(0, 1.4, 6))
	await wait_until(func() -> bool: return lost.wanted < 0, 4.0, "the umbrella")
	_used(lost, "Take").use(game.player)
	check(_hand() != null, "nothing found")
	await clean_up()


func test_things_at_the_gates() -> void:
	var vending := await _enter("Vending") as AirportVending
	await _stand(vending, Vector3(0, 0, 1.2))
	for i: int in AirportVending.GOODS.size():
		vending.vend(i)
		await wait_until(func() -> bool: return vending._waiting != null, 4.0, AirportVending.GOODS[i][1])
		vending._reach_in(game.player)
		check(_hand() != null, "no " + AirportVending.GOODS[i][1])
		if _hand() != null and _hand().on_use.is_valid():
			_hand().on_use.call(game.player)
		Hands.of(game.player).discard()
	_airport().plugged = false
	var fountain := _find("Fountain") as AirportFountain
	await _stand(fountain, Vector3(0, 0, 0.9))
	for basin: Node in fountain.find_children("*", "Interactable", true, false):
		(basin as Interactable).use(game.player)
	var scope := _find("Scope") as AirportScope
	await _stand(scope, Vector3(0, 0, 0.7))
	_used(scope, "").use(game.player)
	check(game.player.station != null, "the telescope took nobody")
	await get_tree().create_timer(0.8).timeout
	game.player.station.leave()
	var phone := _find("PhoneUp") as AirportPhone
	await _stand(phone, Vector3(0, -1.35, 0.8))
	phone.ring("phone_paged")
	_used(phone, "Answer").use(game.player)
	check(phone.lifted and not phone.ringing, "the phone rings on")
	phone.hang_up()
	var pay := _find("PayPhones_1_1") as AirportPhone
	await _stand(pay, Vector3(0, -1.32, 0.8))
	_used(pay, "Pick up").use(game.player)
	pay.dial(0)
	await get_tree().create_timer(1.8).timeout
	await _stand(pay, Vector3(0, -1.32, 4.0))
	await physics_frames(3)
	check(not pay.lifted, "the receiver followed them")
	var gate := _find("DeskD1") as AirportGateDesk
	gate.speak(1)
	await wait_until(func() -> bool: return _airport().is_announcing(), 5.0, "the announcement")
	await clean_up()


func test_rooms_keep_their_state() -> void:
	var quiet := await _enter("QuietRoom") as AirportQuiet
	quiet.restore(0)
	equal(quiet.capture(), 0, "the window's weather")
	await _stand(quiet, Vector3(0, 0, 0))
	await get_tree().create_timer(1.6).timeout
	check(_airport().hush > 0.5, "it is not quiet: %.2f" % _airport().hush)
	_airport().book(2)
	_airport().memory["flown"] = 1
	(_find("WalkwayEastOn") as AirportWalkway).toggle()
	var smoking := _find("SmokingAir") as AirportSmoking
	smoking.switch_fan()
	check(smoking.is_clearing(), "the fan does nothing")
	await game.floors.load_floor(1)
	await game.floors.load_floor(41)
	equal(_airport().times_flown(), 1, "flights after coming back")
	equal(String(_airport().booking().to), "SOMEWHERE WARM", "the booking")
	equal((_find("QuietRoom") as AirportQuiet).sky, 0, "the window")
	check(not (_find("WalkwayEastOn") as AirportWalkway).running, "the walkway started again")
	await clean_up()


func test_crew_room() -> void:
	var boxes := await _enter("CrewMail") as AirportMailboxes
	check(boxes.find_children("*", "Interactable", true, false).size() >= 6, "too little mail")
	var tape := _find("CrewTape") as AirportTape
	await _stand(tape, Vector3(0, -0.9, 0.9))
	tape._play_track(1)
	await wait_until(func() -> bool: return _airport().is_announcing(), 5.0, "the tape")
	check(AirportClocks.time_on(4, 60) < AirportClocks.time_on(4, 0), "the last clock runs like the others")
	check(AirportClocks.time_on(0, 60) > AirportClocks.time_on(0, 0), "New York has stopped")
	await clean_up()


## A cup appears beside where the player sat, but only once they have looked away.
func test_company() -> void:
	var company := await _enter("Company") as AirportCompany
	var seats := _find("SeatsA_1_1")
	var seat := seats.find_children("*", "Seat", true, false)[0] as Seat
	game.player.sit(seat)
	await settle()
	check(company._last == seat, "nobody noticed them sit")
	game.player.stand()
	await _stand(company, Vector3(0, 0, -5.0), Vector3(10, 1.5, -5))
	company._wait = 0.1
	await wait_until(func() -> bool: return company._cup.enabled, 4.0, "the cup")
	company._cup.use(game.player)
	check(_hand() != null, "no coffee")
	await clean_up()


func test_somebody_meets_you() -> void:
	var circle := await _enter("ClaimMeeting", 0) as AirportMeeting
	await _stand(circle, Vector3.ZERO)
	circle._waited = AirportMeeting.PATIENCE - 0.1
	await wait_until(func() -> bool: return circle.met, 3.0, "company")
	await get_tree().create_timer(2.0).timeout
	await clean_up()


## Down the stairs and up again on foot.
func test_stairs_join_the_storeys() -> void:
	await _enter("Board")
	game.player.place(_airport().to_global(Vector3(-14, 4.02, -11.8)), PI)
	await physics_frames(5)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y < _airport().global_position.y + 0.1, 14.0, "the foot of the stairs")
	await physics_frames(10)
	Input.action_release(&"forward")
	equal(game.floors.level, 40, "level at the foot")
	game.player.yaw = 0.0
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.y > _airport().global_position.y + 3.95, 14.0, "the top of the stairs")
	Input.action_release(&"forward")
	equal(game.floors.level, 41, "level at the top")
	await clean_up()
