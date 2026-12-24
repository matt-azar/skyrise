extends LabSuite
## The secret lab's front office, airlock and passages, used the way a visitor would.


func _find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, prompt])
	return null


func _key(code: Key, letter := 0) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.unicode = letter
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func test_lab_front_weighing_from_empty_pan_to_stamp() -> void:
	var bench := await enter("FrontBalance") as LabFrontBalance
	await stand(bench, Vector3(0, 0, 0.85))
	await use(_find(bench, "Weigh"), "the balance")
	bench.toggle(bench.index_of("duck"))
	await wait_until(func() -> bool: return bench.load_on(false) == 57, 3.0, "the duck to land")
	await wait_until(func() -> bool: return bench.angle > deg_to_rad(6.0), 6.0, "the left pan to sink")
	check(not bench.write_down(), "wrote down a thing that does not balance")
	for grams: String in ["50", "5", "2"]:
		bench.toggle(bench.index_of(grams))
	await wait_until(func() -> bool: return bench.is_level, 30.0, "57 grams to settle")
	check(absf(bench.angle) < LabFrontBalance.MARK, "level at %.1f degrees" % rad_to_deg(bench.angle))
	await _key(KEY_R)
	equal(bench.ledger.entries.size(), 1, "entries in the ledger")
	equal(bench.ledger.entries[0], ["Duck, rubber", 57, false], "the entry")
	check(lab().has_stamp("weights"), "no stamp for weighing")
	# One gram too many shows, but does not tip it all the way.
	bench.toggle(bench.index_of("1"))
	await get_tree().create_timer(12.0).timeout
	check(bench.angle < -LabFrontBalance.MARK and bench.angle > -deg_to_rad(3.0), "one gram moved it %.2f degrees" % rad_to_deg(bench.angle))
	check(not bench.is_level, "level with a gram too many")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bench.capture()))
	bench.toggle(bench.index_of("duck"))
	bench.ledger.entries = []
	bench.restore(saved)
	equal(bench.thing_on(), "duck", "on the pan after restoring")
	equal(bench.load_on(true), 58, "grams on the right after restoring")
	equal(bench.ledger.entries.size(), 1, "entries after restoring")
	await press(&"leave")
	equal(game.player.station, null, "station after leaving")


func test_lab_front_paperweight_loses_a_gram_each_time() -> void:
	var bench := await enter("FrontBalance") as LabFrontBalance
	bench.toggle(bench.index_of("paperweight"))
	for grams: String in ["200", "10", "2"]:
		bench.toggle(bench.index_of(grams))
	bench.toggle(bench.index_of("2", 1))
	await wait_until(func() -> bool: return bench.is_level, 40.0, "214 grams to settle")
	check(bench.write_down(), "it was not written down")
	await wait_until(func() -> bool: return absf(bench.angle) > LabFrontBalance.MARK, 10.0, "the balance to notice")
	check(not bench.is_level, "it still balances")
	bench.toggle(bench.index_of("2"))
	bench.toggle(bench.index_of("1"))
	await wait_until(func() -> bool: return bench.is_level, 40.0, "213 grams to settle")
	bench.write_down()
	equal(bench.ledger.entries.map(func(entry: Array) -> int: return entry[1]), [214, 213], "weights in the ledger")


func test_lab_front_balance_by_mouse_and_keys() -> void:
	var bench := await enter("FrontBalance") as LabFrontBalance
	await stand(bench, Vector3(0, 0, 0.85))
	await use(_find(bench, "Weigh"), "the balance")
	await get_tree().create_timer(1.0).timeout
	var frame := game.get_viewport().get_visible_rect().size
	for item: LabFrontBalance.Item in bench._items:
		var at := game.player.camera.unproject_position(item.node.global_position)
		var off := (at - frame / 2.0) / (frame.y / 2.0) # The window here isn't as wide as a screen.
		check(absf(off.x) < 1.74 and absf(off.y) < 0.97, "%s is out of sight at %s" % [item.title, off])
	var lead := bench._items[bench.index_of("lead")]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.player.camera.unproject_position(lead.node.global_position + Vector3.UP * 0.014)
	bench._on_pressed(click)
	equal(bench.thing_on(), "lead", "after a click")
	await press(&"right")
	await press(&"interact")
	equal(bench.thing_on(), "feathers", "after one step right and a press")
	check(not lead.is_on, "two things on one pan")
	await press(&"leave")


func test_lab_front_cabinet_opens_by_hand_and_by_itself() -> void:
	var cabinet := await enter("FrontCabinet") as LabFrontCabinet
	check(not cabinet.door.is_open, "it starts open")
	await stand(cabinet, Vector3(0.1, 0, 1.3))
	await use(cabinet.door._handle, "the cabinet")
	check(cabinet.door.is_open, "it did not open")
	await get_tree().create_timer(2.0).timeout
	Input.action_press(&"forward")
	game.player.yaw = PI / 2.0
	game.player.pitch = 0.0
	await wait_until(func() -> bool: return game.player.global_position.x < -5.2, 5.0, "walking through the gap")
	Input.action_release(&"forward")
	cabinet.door.close(true)
	await stand_on(-5.4, 5.6)
	await use(cabinet.door._handle, "the cabinet from behind")
	check(cabinet.door.is_open, "no way out from behind")
	cabinet.door.restore({})
	check(not cabinet.door.is_open and not cabinet.door.was_opened, "restoring nothing")
	await stand_on(0, 2.6)
	await wait_until(func() -> bool: return cabinet.door.is_open, 45.0, "it to open by itself")
	cabinet.door.close(true)
	await get_tree().create_timer(45.0).timeout
	check(not cabinet.door.is_open, "it opened again after it was shut")


func test_lab_front_cabinet_never_shuts_on_anybody() -> void:
	var cabinet := await enter("FrontCabinet") as LabFrontCabinet
	cabinet.door.open(null, true)
	await stand(cabinet, Vector3(0, 0, 0.1))
	cabinet.door.close()
	await get_tree().create_timer(2.5).timeout
	equal(cabinet.door._hinge.collision_layer, 0, "solid with somebody in it")
	Input.action_press(&"forward")
	game.player.yaw = -PI / 2.0
	await wait_until(func() -> bool: return cabinet.to_local(game.player.global_position).z > 1.0, 4.0, "walking out")
	Input.action_release(&"forward")
	await wait_until(func() -> bool: return cabinet.door._hinge.collision_layer == 1, 3.0, "it to be solid again")


func test_lab_front_office_things() -> void:
	var counter := await enter("FrontCounter")
	await stand(counter, Vector3(-0.5, 0, 0.85))
	await use(_find(counter, "Ring"), "the bell")
	equal(counter.get(&"rung"), 1, "rings")
	await wait_until(func() -> bool: return not Captions.showing(counter).is_empty(), 4.0, "an answer")
	await stand(counter, Vector3(0.7, 0, 0.85))
	await use(_find(counter, "Stamp"), "the stamp")
	await wait_until(func() -> bool: return counter.get(&"stamps") == 1, 2.0, "the stamp")
	var files := await enter("FrontFilesB")
	await stand(files, Vector3(0.0, 0, 1.3))
	var drawer := files.get(&"_handles")[3] as Interactable
	await use(drawer, "the bottom drawer")
	equal(files.call(&"capture"), [false, false, false, true], "drawers")
	await get_tree().create_timer(0.6).timeout
	await use(files.find_children("*", "Document", true, false)[0] as Document, "the complaints")
	await press(&"leave")
	files.call(&"restore", [true, false, false, false])
	equal(files.call(&"capture"), [true, false, false, false], "drawers after restoring")
	var desk := await enter("FrontDesk")
	await stand(desk, Vector3(0.0, 0, 1.5))
	await use(desk.get(&"_handles")[3] as Interactable, "the desk's drawer")
	check(desk.get(&"open")[3], "the desk's drawer stayed shut")
	var fan := await enter("FrontFan")
	_find(fan, "Turn on").use(game.player)
	check(fan.get(&"on"), "the fan is off")
	_find(fan, "Turn off").use(game.player)
	var second := await enter("FrontSecond")
	await stand(second, Vector3(0, -1.5, 1.2))
	await wait_until(func() -> bool: return int(second.get(&"counted")) > 2, 8.0, "seconds")
	await use(_find(second, "Stop"), "the second")
	var counted: int = second.get(&"counted")
	await get_tree().create_timer(3.0).timeout
	equal(second.get(&"counted"), counted, "seconds while stopped")


func test_lab_front_typewriter_and_measures() -> void:
	var machine := await enter("FrontTypewriter")
	await stand_on(2.3, 6.05)
	_find(machine, "Use").use(game.player)
	await _key(KEY_H, "h".unicode_at(0))
	await _key(KEY_I, "i".unicode_at(0))
	await _key(KEY_ENTER)
	equal(machine.call(&"capture"), ["hi", ""], "typed")
	await press(&"leave")
	machine.call(&"restore", ["one", "two"])
	equal((machine.get(&"_sheet") as Label3D).text, "one\ntwo", "on the paper")
	var shelf := await enter("FrontMeasures")
	await stand(shelf, Vector3(0.45, 0, 0.9))
	await use(_find(shelf, "Tap: one peck"), "the peck")
	equal(Captions.showing(shelf), "One peck.", "its name")


func test_lab_front_yardstick_measures() -> void:
	var case := await enter("FrontYardstick")
	await stand(case, Vector3(0, -1.6, 1.2))
	await use(_find(case, "Take down"), "the yardstick")
	check(Hands.has(case, "yardstick"), "not in hand")
	game.player.pitch = 0.0
	await physics_frames(3)
	await press(Hands.USE)
	check(Captions.showing(case).ends_with("away."), "it measured nothing: " + Captions.showing(case))
	await settle()
	await use(_find(case, "Put the yardstick"), "its brackets")
	check(not Hands.has(case, "yardstick"), "still in hand")


func test_lab_front_card_and_board() -> void:
	var board := await enter("FrontBoard") as LabFrontBoard
	await stand(board, Vector3(-0.2, -1.55, 1.0))
	SecretLab.stamp(board, "spin")
	await use(_find(board, "Take the clearance"), "the card")
	var held := Hands.carried(board)
	check(held != null and held.id == LabFrontCard.ID, "no card in hand")
	var card := held.find_children("*", "LabFrontCard", true, false)[0] as LabFrontCard
	equal(card.count(), 1, "stamps on the card")
	SecretLab.stamp(board, "film")
	equal(card.count(), 2, "stamps on the card in hand")
	var lit := board.lamps.filter(func(lamp: MeshInstance3D) -> bool: return lamp.get_surface_override_material(0) == Blocks.material(LabFrontBoard.LIT))
	equal(lit.size(), 2, "lamps")
	await press(Hands.USE)
	equal(held.verb, "Put it away", "after looking at it")
	for id: String in SecretLab.STAMPS:
		SecretLab.stamp(board, id)
	check(board._big.get_surface_override_material(0) == Blocks.material(LabFrontBoard.CLEAR), "not cleared")
	await get_tree().create_timer(0.5).timeout
	await use(board._slot, "the slot")
	equal(Hands.carried(board), null, "in hand after putting it back")


func test_lab_front_shower_asks_for_a_turn() -> void:
	var arch := await enter("FrontShower")
	await stand(arch, Vector3(0.3, 0, 1.4))
	await use(_find(arch, "Press"), "the button")
	check(arch.get(&"is_running"), "nothing came")
	await stand(arch, Vector3.ZERO)
	var voice := arch.get(&"_voice") as Voice
	await wait_until(func() -> bool: return voice.line == "lab_front/decon_turn", 6.0, "being asked to turn")
	game.player.yaw += PI
	await wait_until(func() -> bool: return voice.line == "lab_front/decon_turned", 6.0, "thanks")
	await wait_until(func() -> bool: return not arch.get(&"is_running"), 8.0, "the end")
	check(not (arch.get(&"_hiss") as AudioStreamPlayer3D).playing, "it still hisses")


func test_lab_front_suit_goes_on_and_off() -> void:
	var rail := await enter("FrontSuits")
	await stand(rail, Vector3(0.5, 0, 1.3))
	await use(rail.get(&"_handles")[3] as Interactable, "a suit")
	equal(rail.get(&"worn"), 3, "suit worn")
	check(game.player.camera.has_node(^"Hood"), "no hood")
	await get_tree().create_timer(0.6).timeout
	await press(&"extra")
	equal(rail.get(&"worn"), -1, "suit after Q")
	await settle()
	check(not game.player.camera.has_node(^"Hood"), "the hood stayed on")
	rail.call(&"wear", 4, game.player)
	await game.floors.load_floor(1)
	game.elevator.place_at(1)
	await settle()
	check(game.player.camera.get_node_or_null(^"Hood") == null, "the hood left the floor")


func test_lab_front_alarm_is_heard_and_stops() -> void:
	var box := await enter("FrontAlarm")
	var beacon := await enter("FrontBeaconWest")
	var address := await enter("FrontAddress") as LabFrontAddress
	var heard: Array = []
	lab().news.connect(func(what: StringName, about: Dictionary) -> void: heard.append([what, about.get("on")]))
	await stand(box, Vector3(0, -1.4, 1.0))
	await use(_find(box, "Test"), "the lever")
	equal(heard, [[&"alarm", true]], "news")
	check(beacon.get(&"is_on") and address._klaxon.playing, "nobody noticed the alarm")
	await wait_until(func() -> bool: return not box.get(&"is_on"), 17.0, "it to stop by itself")
	equal(heard.size(), 2, "news after it stopped")
	check(not beacon.get(&"is_on") and not address._klaxon.playing, "it goes on")


func test_lab_front_voices_wait_for_the_player() -> void:
	var address := await enter("FrontAddress") as LabFrontAddress
	await stand_on(-9, -5)
	lab().tell(&"flight", {"away": true})
	lab().tell(&"flight", {"away": false})
	equal(address.waiting, ["pa_back"] as Array[String], "news waiting")
	await stand(address, Vector3(0, -1.5, 1.1))
	await wait_until(func() -> bool: return address._voice.line == "lab_front/pa_back", 5.0, "the news")
	await use(_find(address, "Play music"), "the music button")
	check(address.is_music and address._music.playing, "no music")
	await use(_find(address, "Speak"), "the speaking button")
	await wait_until(func() -> bool: return address._voice.line == "lab_front/pa_echo", 6.0, "the answer")
	address.restore({"music": false})
	check(not address._music.playing, "music after restoring")
	var button := await enter("FrontButton")
	await stand(button, Vector3(0, -1.4, 1.0))
	await use(_find(button, "Do not"), "the button")
	equal(address._voice.line, "lab_front/pa_button_1", "thanks for pressing it")


func test_lab_front_telephones() -> void:
	var phone := await enter("FrontPhoneWest") as LabFrontPhone
	await stand(phone, Vector3(0.1, -1.45, 1.0))
	await use(_find(phone, "Use"), "the telephone")
	await _key(KEY_4)
	await wait_until(func() -> bool: return phone.line == "okafor_1", 4.0, "Dr. Okafor")
	await _key(KEY_4)
	await wait_until(func() -> bool: return phone.line == "okafor_2", 4.0, "Dr. Okafor again")
	await press(&"leave")
	check(phone.line.is_empty() and not phone.is_lifted, "it was not hung up")
	for id: String in ["weights", "field", "spin", "life"]:
		SecretLab.stamp(phone, id)
	await wait_until(func() -> bool: return phone.is_ringing, 4.0, "it to ring")
	await use(_find(phone, "Answer"), "the ringing telephone")
	equal(phone.line, "call", "who is calling")
	await press(&"leave")
	await get_tree().create_timer(2.5).timeout
	check(not phone.is_ringing, "it rings again")


func test_lab_front_lockers_mail_and_fountain() -> void:
	var row := await enter("FrontLockersB")
	await stand(row, Vector3(0.6, 0, 1.35))
	await use(row.get(&"_handles")[3] as Interactable, "the guest's locker")
	await get_tree().create_timer(0.7).timeout
	await use(row.get_node(^"Note3") as Document, "the note in it")
	await press(&"leave")
	equal(row.call(&"capture"), [false, false, false, true], "lockers")
	row.call(&"restore", [true, false, false, false])
	check((row.get(&"_things")[0] as Node3D).visible and not (row.get(&"_things")[3] as Node3D).visible, "the wrong things show")
	var mail := await enter("FrontMail")
	await stand(mail, Vector3(0.2, -1.4, 0.95))
	await use(mail.get_node(^"Letter7") as Document, "the letter for nobody")
	await press(&"leave")
	var fountain := await enter("FrontFountain")
	await stand(fountain, Vector3(0, 0, 0.8))
	await use(_find(fountain, "Drink"), "the fountain")
	check((fountain.get(&"_arc") as Node3D).visible, "no water")
	await wait_until(func() -> bool: return not (fountain.get(&"_arc") as Node3D).visible, 5.0, "it to stop")


func test_lab_front_days_turn_back_unseen() -> void:
	var board := await enter("FrontDays")
	await stand(board, Vector3(0, -1.75, 2.2))
	equal(board.get(&"days"), 5610, "days at first")
	await look_at_point(board.global_position)
	await get_tree().create_timer(1.2).timeout
	equal(board.get(&"days"), 5610, "days while looking")
	await stand_on(-8, -0.5)
	game.player.yaw = -PI / 2.0
	await wait_until(func() -> bool: return board.get(&"days") == 0, 4.0, "somebody to turn the numbers")
	await stand(board, Vector3(0, -1.75, 1.4))
	await use(_find(board, "Turn"), "a number")
	equal(board.call(&"capture"), {"days": 1, "told": true}, "days after turning one")
	board.call(&"restore", {})
	equal(board.get(&"days"), 5610, "days after restoring nothing")


func test_lab_front_chairs_are_counted() -> void:
	var chairs := await enter("FrontChairs")
	for i: int in 3:
		await stand(chairs, Vector3(-0.85 + i * 0.85, 0, 1.2))
		(chairs.get_node("Seat%d" % (i + 1)) as Seat).use(game.player)
		await get_tree().create_timer(0.7).timeout
	game.player.stand()
	equal(chairs.call(&"capture"), [1, 1, 1], "chairs sat in")
	chairs.call(&"restore", [0, 4, 0])
	equal((chairs.get(&"_counts")[1] as Label3D).text, "4", "count after restoring")


func test_lab_front_things_to_carry() -> void:
	var shelf := await enter("FrontGeiger")
	await stand(shelf, Vector3(0, -1.12, 1.1))
	await use(_find(shelf, "Take"), "the counter")
	check(Hands.has(shelf, "geiger"), "no counter in hand")
	var counter := Hands.carried(shelf).get_node(^"Counter")
	await physics_frames(4)
	var quiet: float = counter.get(&"rate")
	await stand_on(-9, -3.4)
	await physics_frames(4)
	check(float(counter.get(&"rate")) > quiet * 3.0, "it does not mind the craft: %.1f, then %.1f" % [quiet, counter.get(&"rate")])
	await stand(shelf, Vector3(0, -1.12, 1.1))
	await get_tree().create_timer(0.7).timeout
	await use(_find(shelf, "Put"), "the shelf")
	var hook := await enter("FrontExtinguisherWest")
	await stand(hook, Vector3(0, -0.95, 1.0))
	await use(_find(hook, "Take"), "the extinguisher")
	await press(Hands.USE)
	await get_tree().create_timer(0.7).timeout
	await use(_find(hook, "Hang"), "its bracket")
	equal(Hands.carried(hook), null, "in hand after hanging it up")
	var clock := await enter("FrontPunch")
	await stand(clock, Vector3(0, -1.45, 1.0))
	await use(_find(clock, "Punch"), "the time clock")
	await wait_until(func() -> bool: return (clock.get(&"punches") as Array).size() == 1, 3.0, "the card")
	clock.call(&"restore", ["IN  1:00 PM", "OUT 2:00 PM"])
	equal((clock.get(&"punches") as Array).size(), 2, "punches after restoring")
