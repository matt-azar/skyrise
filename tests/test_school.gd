extends TestSuite
## Harrow Pond Elementary: everything there is to do on both storeys.


## Loads the school and returns the prop with this node name, such as "Desks12".
func _enter(prop := "MasterClock") -> Node3D:
	if game == null:
		await start_on(42)
	if game.floors.level != 42 and game.floors.base != 42:
		await game.floors.load_floor(42)
		game.elevator.place_at(42)
		await physics_frames(5)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + prop) as Node3D
	check(found != null, "no prop called " + prop)
	return found


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to '%s'" % [prop.name, prompt])
	return null


## Feet on the storey's floor beside a prop, `at` from it in its own directions.
func _stand_by(prop: Node3D, at: Vector3) -> void:
	var spot := prop.to_global(at)
	var up := Building.elevation(42)
	spot.y = up + (4.0 if prop.global_position.y - up > 3.9 else 0.0) + 0.02
	game.player.place(spot)
	await physics_frames(4)


func _use_from(prop_name: String, at: Vector3, prompt: String) -> void:
	var prop := await _enter(prop_name)
	await _stand_by(prop, at)
	await use(_handle(prop, prompt), "%s: %s" % [prop_name, prompt])
	if game.player.station != null:
		await get_tree().create_timer(0.4).timeout
		game.player.station.leave()
		await get_tree().create_timer(0.6).timeout
	Hands.of(game.player).discard()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func test_school_things_are_in_reach() -> void:
	await _use_from("Trophies", Vector3(0.3, 0, 1.1), "Read the plate")
	await _use_from("LockersNorth1", Vector3(0, 0, 0.95), "Open locker 101")
	await _use_from("LockersNorth3", Vector3(-0.4, 0, 0.9), "Try the dial on locker 114")
	await _use_from("Fountain", Vector3(0, 0, 0.8), "Drink")
	await _use_from("FountainLow", Vector3(0, 0, 0.8), "Drink")
	await _use_from("CrossBoard", Vector3(0, 0, 1.0), "Look closer")
	await _use_from("ShelvesWest_1_2", Vector3(0, 0, 0.9), "Take a book")
	await _use_from("Checkout", Vector3(0, 0, 0.8), "Stamp the date")
	await _use_from("PictureBook", Vector3(0, 0, 0.8), "Read the picture book")
	await _use_from("Xylophone", Vector3(0, 0, 0.8), "Play the xylophone")
	await _use_from("Metronome", Vector3(0, 0, 0.8), "Start the metronome")
	await _use_from("Recorders", Vector3(0, 0, 0.8), "Take a recorder")
	await _use_from("Triangle", Vector3(0, 0, 0.9), "Ring the triangle")
	await _use_from("MasterClock", Vector3(0, 0, 1.0), "Set the bells")
	await _use_from("LostFound", Vector3(0, 0, 0.9), "Rummage")
	await _use_from("Microphone", Vector3(0, 0, 1.0), "Use the microphone")
	await _use_from("Cot", Vector3(-0.8, 0, 0.1), "Lie down")
	await _use_from("HeightChart", Vector3(0, 0, 0.9), "Stand against it")
	await _use_from("EyeChart", Vector3(0, 0, 1.2), "Look closer")
	await _use_from("RollBook", Vector3(0, 0, -0.75), "Read")
	await _use_from("HallPass", Vector3(0, 0, 0.8), "Take the hall pass")
	await _use_from("Board12", Vector3(0, 0, 0.9), "Write on the board")
	await _use_from("Erasers12", Vector3(0, 0, 0.7), "Clap the erasers")
	await _use_from("Desks12", Vector3(-2.6, 0, 0.6), "Take the chair down")
	await _use_from("Overhead", Vector3(0, 0, 0.9), "Use the overhead")
	await _use_from("Milk", Vector3(-0.2, 0, 0.8), "Slide the lid")
	await _use_from("Polisher", Vector3(0, 0, -1.2), "Take the polisher")
	await _use_from("FoldedTables_1_1", Vector3(1.0, 0, 0), "Unfold the table")


func test_school_upstairs_is_in_reach() -> void:
	await _use_from("Microscope", Vector3(0, 0, 0.75), "Look into")
	await _use_from("Volcano", Vector3(0, 0, 0.75), "Put in the soda")
	await _use_from("Habitat", Vector3(0, 0, 0.75), "Drop in a pellet")
	await _use_from("Paper1", Vector3(0, 0, 0.9), "Paint something")
	await _use_from("Ditto", Vector3(0, 0, 0.8), "Turn the crank")
	await _use_from("Map", Vector3(0, 0, 1.0), "Pull down the map")
	await _use_from("Globe", Vector3(0, 0, 0.7), "Spin the globe")
	await _use_from("Planes", Vector3(0, 0, 0.8), "Fold a paper")
	await _use_from("Filmstrip", Vector3(-0.2, 0, 0.9), "Start the record")
	await _use_from("Filmstrip", Vector3(0.9, 0, 0.1), "Turn the knob")
	await _use_from("NorthA1", Vector3(0, 0, 0.9), "Open locker")
	await _use_from("Gallery", Vector3(0, 0, 1.0), "Look closer")


func test_school_chairs_come_down() -> void:
	var desks := await _enter("Desks12") as SchoolDesks
	equal(desks.is_down.size(), 27, "places in Room 12")
	equal(desks.is_down.count(true), 1, "chairs down")
	desks.put(3, true, true)
	equal(desks.find_children("*", "Seat", true, false).size(), 2, "seats")
	var saved: Variant = JSON.parse_string(JSON.stringify(desks.capture()))
	desks.put(3, false, true)
	desks.restore(saved)
	check(desks.is_down[3], "the chair went back up in a save")
	var seat := (desks.find_children("*", "Seat", true, false)[0]) as Seat
	await _stand_by(desks, Vector3(0.9, 0, 5.75))
	seat.use(game.player)
	desks.put(26, false)
	check(desks.is_down[26], "a chair went up with somebody in it")
	game.player.stand()


func test_school_locker_combination() -> void:
	var bank := await _enter("LockersNorth3") as SchoolLockers
	await _stand_by(bank, Vector3(-0.4, 0, 0.9))
	bank._use(game.player, 1)
	check(game.player.station != null, "no dial")
	bank.turn(1)
	check(not bank.pull(), "it opened without the numbers")
	for step: Array in [[1, 11], [-1, 26], [1, 17]]: # From 1 to 12, back to 26, up to 3.
		for i: int in int(step[1]):
			bank.turn(int(step[0]))
	check(bank.pull(), "12-26-3 did not open 114")
	check(bank.opened[1], "the door stayed shut")
	check(game.player.station == null, "still at the dial")
	var saved: Variant = JSON.parse_string(JSON.stringify(bank.capture()))
	bank.restore(saved)
	check(not bank.is_locked(1) and bank.opened[1], "the save lost the open locker")
	check(bank.is_locked(1) == false and not bank.find_children("*", "Document", true, false).is_empty(), "no note inside")


func test_school_clock_runs_the_building() -> void:
	var school := await _enter() as School
	var rang := [0]
	school.rang.connect(func() -> void: rang[0] += 1)
	school.advance(5)
	equal(school.now, 905, "the time")
	equal(rang[0], 1, "bells at 3:05")
	equal(School.written(905), "3:05", "how it is written")
	school.set_peg(11, false)
	school.advance(1)
	equal(rang[0], 1, "a bell rang without its peg")
	school.set_peg(7, false)
	var saved: Variant = JSON.parse_string(JSON.stringify(school.capture()))
	school.set_peg(7, true)
	school.restore(saved)
	check(not school.pegs[7] and school.now == 906, "the save lost the bells")
	school.set("_left", 0.0)
	await physics_frames(3)
	equal(school.now, School.START, "after 3:06 it is 3:00")


func test_school_boards_keep_what_is_drawn() -> void:
	var board := await _enter("Board26") as SchoolBoard
	equal(board.drawn(), 0, "a clean board")
	board.stroke(Vector2(100, 100), Vector2(400, 200))
	var drawn := board.drawn()
	check(drawn > 500, "chalk left only %d dots" % drawn)
	var saved: Variant = JSON.parse_string(JSON.stringify(board.capture()))
	check(String(saved).length() < 60000, "a big save for one line")
	board.wipe()
	equal(board.drawn(), 0, "wiped")
	board.restore(saved)
	equal(board.drawn(), drawn, "after the save")
	board.tool = SchoolBoard.CHALKS.size()
	board.stroke(Vector2(100, 100), Vector2(400, 200))
	check(board.drawn() < drawn / 4, "the eraser hardly works")
	var written := await _enter("Board12") as SchoolBoard
	check(written.drawn() > 1000, "nothing written in Room 12")
	equal(String(written.capture()), "", "an untouched board takes space in the save")


func test_school_projectors() -> void:
	var overhead := await _enter("Overhead")
	overhead.call(&"switch", true)
	for i: int in 6:
		overhead.call(&"lay", i)
	equal((overhead.get("laid") as Array).size(), 6, "sheets on the glass")
	overhead.call(&"restore", JSON.parse_string(JSON.stringify(overhead.call(&"capture"))))
	equal((overhead.get("laid") as Array).size(), 6, "sheets after a save")
	var film := await _enter("Filmstrip")
	film.call(&"start", true)
	film.call(&"turn")
	equal(film.get("frame"), 1, "the frame")
	(film.get_node(^"Voice") as Voice).said.emit("school/film_2")
	check(film.get("is_waiting"), "no beep after the line")
	film.call(&"turn")
	equal(film.get("frame"), 2, "the next frame")
	film.call(&"start", false)


func test_school_science() -> void:
	var tank := await _enter("Habitat")
	tank.set("pellets", 2)
	await _stand_by(tank, Vector3(0, 0, 1.5))
	await look_at_point(tank.to_global(Vector3(0.17, 0.17, 0)))
	tank.set("_unseen", 10.0)
	await physics_frames(5)
	check(not tank.call(&"is_turning"), "the wheel turned while watched")
	await look_at_point(tank.global_position + tank.global_basis.z * 20.0)
	tank.set("_unseen", 10.0)
	await wait_until(func() -> bool: return tank.call(&"is_turning"), 2.0, "the wheel")
	await wait_until(func() -> bool: return int(tank.get("pellets")) == 0, 2.0, "the pellets to go")
	var hill := await _enter("Volcano")
	hill.call(&"use")
	check(hill.get("soda"), "no soda")
	hill.call(&"use")
	equal(hill.get("times"), 1, "eruptions")
	hill.set("_busy", false)
	hill.call(&"use")
	check(hill.get("soda"), "no soda the second time")
	hill.call(&"use")
	equal(hill.get("times"), 2, "eruptions after more soda and vinegar")
	var scope := await _enter("Microscope")
	await _stand_by(scope, Vector3(0, 0, 0.75))
	(scope.get_node(^"Station") as PropStation).use(game.player)
	scope.set("focus", scope.get("_best"))
	check(float(scope.call(&"sharpness")) > 0.99, "it cannot be focused")
	(scope.get_node(^"Station") as PropStation).leave()


func test_school_goodbye_song() -> void:
	var bars := await _enter("Xylophone")
	for bar: int in [5, 3, 5, 3, 6, 5, 3, 2, 3, 4, 2, 3, 1, 1]:
		bars.call(&"strike", bar)
	check(Facts.has("device_used:school_goodbye_song"), "nobody heard the song")


func test_school_carrying() -> void:
	var pass_hook := await _enter("HallPass")
	await _stand_by(pass_hook, Vector3(0, 0, 0.8))
	_handle(pass_hook, "Take").used.emit(game.player)
	check(Hands.has(self, "school_pass"), "no pass in hand")
	check(Facts.has("device_used:school_pass"), "nobody saw the pass go")
	var shelf := await _enter("ShelvesWest_1_2")
	_handle(shelf, "Take").used.emit(game.player)
	(await _enter("Checkout")).call(&"stamp")
	equal(Hands.carried(self).verb, "Read the card", "the stamped book")
	Hands.of(game.player).discard()
	var planes := await _enter("Planes")
	await _stand_by(planes, Vector3(0, 0, 0.8))
	planes.call(&"fold", game.player)
	await look_at_point(planes.to_global(Vector3(0, 0.6, 6)))
	Hands.of(game.player).item.on_use.call(game.player)
	await wait_until(func() -> bool: return not planes.call(&"is_flying"), 12.0, "the plane to land")
	check(float(planes.get("best")) > 1.0, "it flew only %.1f m" % float(planes.get("best")))
	check(Captions.showing(planes).contains("It flew"), "the throw is not measured: " + Captions.showing(planes))


func test_school_hopscotch() -> void:
	var court := await _enter("Hopscotch")
	for row: int in 8:
		game.player.place(court.to_global(Vector3(0, 0.02, -0.32 - row * 0.4)))
		await physics_frames(3)
	check(Facts.has("device_used:school_hopscotch"), "home was never reached")


## Walking in never ends for a while. Walking backward gets there, and nobody is kept.
func test_school_north_hall() -> void:
	var hall := await _enter("LongHall") as SchoolLongHall
	var player := game.player
	var line := hall.to_global(Vector3(0, 0.02, -hall.line + 0.3))
	player.place(hall.to_global(Vector3(0, 0.02, -1.0)), hall.global_rotation.y, 0.0)
	await settle()
	for i: int in SchoolLongHall.GIVES_IN:
		player.place(line, hall.global_rotation.y, 0.0)
		await settle()
		player.place(line - hall.global_basis.z * 0.5, hall.global_rotation.y, 0.0)
		await settle()
		equal(hall.carried, i + 1, "times carried back")
		check(absf(-hall.to_local(player.global_position).z - (hall.line + 0.2 - SchoolLongHall.BAY)) < 0.3, "set down in the wrong place")
	player.place(line, hall.global_rotation.y, 0.0)
	await settle()
	player.place(line - hall.global_basis.z * 0.5, hall.global_rotation.y, 0.0)
	await settle()
	check(hall.given_in, "it never gives in")
	player.place(hall.to_global(Vector3(0, 0.02, 3.0)) , hall.global_rotation.y + PI, 0.0)
	await settle()
	check(not hall.given_in, "it did not start over")
	player.place(line, hall.global_rotation.y + PI, 0.0)
	await settle()
	player.place(line - hall.global_basis.z * 0.5, hall.global_rotation.y + PI, 0.0)
	await settle()
	equal(hall.carried, 0, "times carried while walking backward")
	check(hall.given_in, "backward did not work")


func test_school_polisher() -> void:
	var machine := await _enter("Polisher") as Node3D
	await _stand_by(machine, Vector3(0, 0, -1.2))
	(machine.get_node(^"Station") as PropStation).use(game.player)
	var from := machine.global_position
	Input.action_press(&"forward")
	await physics_frames(90)
	Input.action_release(&"forward")
	var went := machine.global_position.distance_to(from)
	check(went > 0.8, "it went only %.2f m" % went)
	(machine.get_node(^"Station") as PropStation).leave()
	await physics_frames(3)
	check(absf(game.player.global_position.y - Building.elevation(42)) < 0.15, "let go in mid air")
	machine.call(&"restore", JSON.parse_string(JSON.stringify(machine.call(&"capture"))))


func test_school_tables_and_milk() -> void:
	var table := await _enter("FoldedTables_2_1") as Node3D
	await _stand_by(table, Vector3(0, 0, 5))
	table.call(&"unfold", true)
	await get_tree().create_timer(1.8).timeout
	equal(table.find_children("*", "Seat", true, false).size(), 8, "places at the table")
	table.call(&"restore", false)
	await physics_frames(3)
	equal(table.find_children("*", "Seat", true, false).size(), 0, "places at a folded table")
	var chest := await _enter("Milk") as Node3D
	await _stand_by(chest, Vector3(-0.3, 0, 0.8))
	chest.call(&"slide", true)
	await get_tree().create_timer(0.5).timeout
	await use(_handle(chest, "Take a milk"), "the milk")
	for i: int in 5:
		Hands.carried(self).on_use.call(game.player)
	equal(Hands.carried(self).title, "Empty carton", "after four sips")


func test_school_survives_leaving() -> void:
	var desks := await _enter("Desks21") as SchoolDesks
	desks.put(0, true, true)
	var hill := await _enter("Volcano")
	hill.set("times", 3)
	var recount := (await _enter("LostFound"))
	recount.set("taken", 2)
	await game.floors.load_floor(1)
	await game.floors.load_floor(43)
	desks = await _enter("Desks21") as SchoolDesks
	check(desks.is_down[0], "a chair went up by itself")
	equal((await _enter("Volcano")).get("times"), 3, "the volcano's count")
	equal((await _enter("LostFound")).get("taken"), 2, "the lost and found's count")


func test_school_volcano_erupts() -> void:
	var volcano := await _enter("Volcano")
	check(not volcano.is_processing(), "it works before anybody used it")
	volcano.call(&"use")
	check(volcano.get(&"soda"), "no soda")
	volcano.call(&"use")
	await wait_until(func() -> bool: return volcano.is_processing(), 3.0, "the foam")
	var foam := volcano.get(&"_foam") as MeshInstance3D
	check(foam != null and foam.mesh != null and foam.visible, "nothing to see")
	await wait_until(func() -> bool: return volcano.get(&"_spray") != null, 1.0, "the drops")
	volcano.call(&"_process", 60.0)
	check(not volcano.is_processing(), "it goes on once it is dry")
	check(volcano.get(&"_spray") == null, "drops from a dry volcano")
	check(foam.visible, "no stain")
	check(not volcano.get(&"_busy"), "it can't be used again")
	equal(volcano.call(&"capture"), [false, 1], "saved state")
	await game.floors.load_floor(1)
	await game.floors.load_floor(43)
	volcano = await _enter("Volcano")
	check(volcano.get(&"_foam") != null, "the stain is gone after a return")
	check(not volcano.is_processing(), "a stain that works")


func test_school_present_in_room_27() -> void:
	var gift := await _enter("Gift27") as SchoolGift
	var hands := Hands.of(game.player)
	await _stand_by(gift, Vector3(-0.2, 0, 1.0))
	await use(_handle(gift, "Open the box"), "the box")
	check(gift.opened, "still shut")
	await get_tree().create_timer(1.2).timeout
	check(gift.get_node_or_null(^"Card") != null, "no card")
	await use(gift._take, "the lamp")
	check(Hands.has(gift, "school_star_lamp"), "no lamp in hand")
	check(not gift._can.visible, "a second lamp in the box")
	await use(gift._take, "the lamp's place")
	check(hands.item == null and gift._can.visible, "it can't be put back")
	await use(gift._take, "the lamp again")
	check(not gift.together, "the chairs came too soon")
	await press(Hands.USE)
	var lamp := hands.item as SchoolStarLamp
	check(lamp.is_on, "the lamp is off")
	await wait_until(func() -> bool: return gift.lit, 3.0, "the stars in the room")
	# Nothing comes while the player stands in the room looking.
	await look_at_point(gift.to_global(SchoolGift.CHAIRS[0]))
	await get_tree().create_timer(SchoolGift.UNSEEN * 1.5).timeout
	check(not gift.together, "the chairs came in plain sight")
	# It is a lamp anywhere.
	var lying := hands.put_down()
	await physics_frames(5)
	check(lamp.is_on and lamp.is_processing(), "it went out when it was put down")
	check(gift.is_out(), "the box is full again while the lamp lies about")
	lamp.switch(false)
	await wait_until(func() -> bool: return not lamp.is_processing(), 3.0, "the lamp to rest")
	hands.take(lamp)
	lying.queue_free()
	await _stand_by(await _enter("Volcano"), Vector3(0, 0, 0.8))
	await wait_until(func() -> bool: return gift.together, 15.0, "the chairs")
	var seats := gift.find_children("*", "Seat", true, false)
	equal(seats.size(), 2, "chairs beside hers")
	check(gift.get_node_or_null(^"Drawing") != null, "no drawing")
	var wall := game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			gift.to_global(SchoolGift.DRAWING - Vector3(0, 0, 0.6)), gift.to_global(SchoolGift.DRAWING + Vector3(0, 0, 0.12)), 1))
	check(not wall.is_empty() and gift.to_local(wall.position).z > SchoolGift.DRAWING.z - 0.005, "the drawing is not on the wall")
	await game.floors.load_floor(1)
	check(Hands.has(game, "school_star_lamp"), "the lamp stayed behind")
	hands.discard()
	await game.floors.load_floor(43)
	gift = await _enter("Gift27") as SchoolGift
	check(gift.opened and gift.lit and gift.together, "the room forgot")
	await get_tree().create_timer(0.6).timeout
	check(gift._can.visible, "the box is empty though nobody has the lamp")


func test_school_trail_leads_to_the_present() -> void:
	await _enter()
	var letters := JSON.parse_string(FileAccess.get_file_as_string("res://data/documents/school.json")) as Dictionary
	check("Room 27" in JSON.stringify(letters.note_last), "the last note doesn't name the room")
	check("present" in JSON.stringify(letters.note_last), "the last note doesn't name the present")
