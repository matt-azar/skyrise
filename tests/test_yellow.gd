extends TestSuite
## The thirteenth floor: every arrangement can be walked out of, nothing moves in sight,
## and what is there works.

const CELL := 0.25

var yellow: Yellow


func parts(test: String) -> Array[String]:
	var made: Array[String] = []
	if test == "test_walls_stand_as_planned":
		made.assign(["first", "last", "mixed_1", "mixed_2", "mixed_3"])
	return made


func _enter() -> void:
	await start_game()
	await game.floors.load_floor(13)
	game.elevator.place_at(13)
	yellow = game.floors.floor_root.get_node(^"Generated/Props/Yellow") as Yellow
	yellow.shift.paused = true
	await settle()


func _prop(id: String) -> Prop:
	return yellow.get_parent().get_node(id) as Prop


func _stand(x: float, z: float, yaw := 0.0) -> void:
	game.player.place(yellow.global_position + Vector3(x, 0.02, z), yaw, 0.0)
	await settle()


## Every way the panels can stand, counted on the plan: 294,912 of them.
func test_every_arrangement_leads_to_the_elevator() -> void:
	var plan := Yellow.plan()
	var names: Array = plan.panels.keys()
	var slots: Array = plan.slots.keys()
	var from := PackedInt32Array()
	var to := PackedInt32Array()
	for slot: String in slots:
		from.append(int(plan.slots[slot].joins[0]))
		to.append(int(plan.slots[slot].joins[1]))
	# Panels that share no slots fall into groups. One arrangement of a group shuts a set of
	# slots, written as bits.
	var shut: Array[int] = [0]
	for panel: String in names:
		var next: Array[int] = []
		for sofar: int in shut:
			for slot: String in plan.panels[panel]:
				var bit := 1 << slots.find(slot)
				if sofar & bit == 0:
					next.append(sofar | bit)
		shut = next
	check(shut.size() > 100000, "only %d arrangements" % shut.size())
	var everywhere := (1 << int(plan.regions)) - 1
	var cut_off := 0
	for arrangement: int in shut:
		var reached := 1 # The hall is region 0.
		var before := 0
		while reached != before:
			before = reached
			for i: int in from.size():
				if arrangement & (1 << i) == 0 and (reached >> from[i] | reached >> to[i]) & 1:
					reached |= 1 << from[i] | 1 << to[i]
		if reached != everywhere:
			cut_off += 1
	equal(cut_off, 0, "arrangements that cut something off")


## The plan is what is really built: walks the floor for some arrangements, with the loose
## columns in each of their places, and finds every region and no way outside.
func test_walls_stand_as_planned(part: String) -> void:
	await _enter()
	var plan := Yellow.plan()
	seed(part.hash())
	var taken: Array[String] = []
	for panel: String in plan.panels:
		var choices: Array = (plan.panels[panel] as Array).filter(func(slot: String) -> bool: return slot not in taken)
		var slot: String = choices[0] if part == "first" else choices[-1] if part == "last" else choices.pick_random()
		taken.append(slot)
		yellow.shift.put_panel(panel, slot)
	for id: String in plan.movers:
		var count := (plan.movers[id].places as Array).size()
		yellow.shift.put_mover(id, 0 if part == "first" else count - 1 if part == "last" else randi() % count)
	await physics_frames(3)
	var reached := _flood(Vector2(0, 2.2))
	var found := {}
	for cell: Vector2i in reached:
		found[Yellow.region_at(Vector3(cell.x * CELL, 0, cell.y * CELL))] = true
		check(absf(cell.x * CELL) < 19.8 and absf(cell.y * CELL) < 14.8, "a way outside at %s" % cell)
	for region: int in int(plan.regions):
		check(found.has(region), "%s: region %d is cut off" % [part, region])
	for slot: String in plan.slots: # Doorways are open and panels shut, just there.
		var at := Vector2(plan.slots[slot].at[0], plan.slots[slot].at[1])
		equal(_fits(at), slot not in taken, "%s: way through %s" % [part, slot])


func _flood(start: Vector2) -> Dictionary[Vector2i, bool]:
	var first := Vector2i((start / CELL).round())
	var reached: Dictionary[Vector2i, bool] = {first: true}
	var edge: Array[Vector2i] = [first]
	while not edge.is_empty():
		var from: Vector2i = edge.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := from + step
			if not reached.has(next) and next.length() < 200 and _fits(Vector2(next) * CELL):
				reached[next] = true
				edge.append(next)
	return reached


func _fits(at: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = 1.6
	query.shape = body
	query.collision_mask = 1
	query.transform.origin = yellow.global_position + Vector3(at.x, 0.95, at.y)
	return game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## A doorway shuts behind the player, and never in front of them or on them.
func test_nothing_moves_in_sight() -> void:
	await _enter()
	var shift := yellow.shift
	equal(shift.stands["l"], "l1", "where panel l starts")
	await _stand(0, 5.0, PI) # Looking at the open doorway l2.
	check(not shift.try_panel("l", "l2"), "a wall moved into a doorway in sight")
	await _stand(-4.6, 6.0, PI) # Looking at the panel itself.
	check(not shift.try_panel("l", "l2"), "a wall in sight moved away")
	await _stand(0, 9.0, 0.0) # Standing in the doorway, looking away.
	check(not shift.try_panel("l", "l2"), "a wall closed on the player")
	await _stand(0, 7.6, 0.0)
	check(not shift.try_panel("l", "l2"), "a wall moved right behind the player")
	await _stand(0, 4.0, 0.0)
	var chair := YellowChair.set_out(game.player, yellow.global_position + Vector3(0.2, 0, 9.0), 0.0)
	check(not shift.try_panel("l", "l2"), "a wall moved onto a chair")
	chair.free()
	check(shift.try_panel("l", "l2"), "a wall would not move out of sight")
	equal(shift.stands["l"], "l2", "where the panel stands now")
	await physics_frames(2)
	check(not _fits(Vector2(0, 9)) and _fits(Vector2(-4.6, 9)), "the doorway did not move")
	# Left to itself it moves things, and none that can be seen.
	for i: int in 60:
		var before := {}
		for id: String in shift.stands:
			before[id] = shift.body_of(id).transform
		var spot: Array = [[0, 3.0, 0.0], [-15, 3, PI], [11, 6.5, 1.0], [0, -5, 2.0], [16, 0.0, PI]][i % 5]
		await _stand(spot[0], spot[1], spot[2])
		var seen: Array[String] = []
		for id: String in shift.stands:
			if yellow.is_box_seen(shift.global_transform * shift.body_of(id).transform, Vector3(1.4, 2.7, 0.2), [shift.body_of(id).get_rid()]):
				seen.append(id)
		shift.step()
		for id: String in seen:
			equal(shift.body_of(id).transform, before[id], "%s, in sight," % id)
	check(shift.moves > 20, "only %d moves in 60 tries" % shift.moves)


## Walking east the corridor goes on, then lets go. Walking back leads straight out.
func test_corridor_goes_on() -> void:
	await _enter()
	await _stand(-2.0, -12.65, -PI / 2.0)
	for turn: int in YellowLoop.TURNS:
		equal(yellow.corridor.turns, turn, "turns so far")
		game.player.place(yellow.global_position + Vector3(3.6, 0.02, -12.65))
		await physics_frames(2)
		var before := game.player.camera.global_position
		Input.action_press(&"forward")
		await wait_until(func() -> bool: return yellow.corridor.turns == turn + 1, 3.0, "turn %d" % turn)
		Input.action_release(&"forward")
		check(before.x - game.player.global_position.x > 5.0, "the player was not carried back")
		check(absf(game.player.global_position.z - yellow.global_position.z + 12.65) < 0.1, "carried sideways")
	check(yellow.hum.presence_at(Vector2(0, -12.65)) < 0.2, "the hum has not faded")
	await _stand(3.6, -12.65, -PI / 2.0)
	Input.action_press(&"forward")
	await wait_until(func() -> bool: return game.player.global_position.x > 4.3, 3.0, "the way on")
	Input.action_release(&"forward")
	await _stand(-15, -10)
	equal(yellow.corridor.turns, 0, "turns after leaving")


## Its turns are the same: walls, lights and all.
func test_corridor_repeats() -> void:
	var plan := Yellow.plan()
	var lines := {}
	for wall: Dictionary in plan.walls:
		if String(wall.id).begins_with("loop_") and wall.id != "loop_south":
			lines[(wall.line as Array).map(func(one: float) -> int: return roundi(one * 100))] = true
	for line: Array in lines.keys():
		if line[0] >= -1200 and line[2] <= 600 and not (line[0] == -1200 and line[2] == -1200):
			var next := [line[0] + 600, line[1], line[2] + 600, line[3]]
			check(lines.has(next), "no wall at %s" % [next])
	var tubes := {}
	for one: Dictionary in plan.fixtures:
		if one.bay == "loop":
			equal((one.places as Array).size(), 1, "places of a light in the corridor")
			tubes[Vector2i(roundi(one.places[0][0] * 100), roundi(one.places[0][1] * 100))] = true
	equal(tubes.size(), 8, "lights in the corridor")
	for at: Vector2i in tubes:
		check(at.x > 600 or tubes.has(at + Vector2i(600, 0)), "no light after %s" % at)


func test_silence_in_one_room() -> void:
	await _enter()
	await _stand(0, 4)
	await get_tree().create_timer(2.0).timeout
	check(yellow.hum.presence > 0.8 and yellow.hum.level > 0.4, "the hall does not hum")
	await _stand(17, -11)
	await get_tree().create_timer(4.5).timeout
	equal(yellow.hum.presence, 0.0, "the hum in the quiet room")
	var vents := game.get_node(^"Ambience").get_child(0) as AudioStreamPlayer
	check(vents.volume_linear < 0.001, "the vents are heard in the quiet room")
	var door := _prop("QuietDoor") as YellowDoor
	door.swing(true, true)
	await _stand(17, -5, PI)
	door.call(&"_shut_unseen")
	check(not door.is_open, "the door did not shut itself")


func test_lights_heat_and_wallpaper() -> void:
	await _enter()
	var switch := _prop("SwitchHall")
	await _stand(1.7, 2.2)
	await use(switch.find_children("*", "Interactable", true, false)[0] as Interactable, "the light switch")
	check(not yellow.light.is_on("hall"), "the hall is still lit")
	check(yellow.light.around(Vector2(0, 5)) < 1.0, "the hall still hums as before")
	_prop("Thermostat").call(&"turn", 6.0)
	equal(yellow.memory["heat"], 78.0, "the thermostat")
	_prop("Swatches").call(&"turn", 1)
	equal(yellow.memory["sample"], 1, "the wallpaper on top")
	yellow.shift.put_panel("a", "a1")
	yellow.shift.put_mover("mover_hall", 2)
	yellow.marks.stick(yellow.to_global(Vector3(-6.9, 1.4, 2.5)), Vector3.RIGHT, 0.0)
	await game.floors.load_floor(1)
	await game.floors.load_floor(13)
	yellow = game.floors.floor_root.get_node(^"Generated/Props/Yellow") as Yellow
	check(not yellow.light.is_on("hall"), "the lights came back on")
	equal(yellow.shift.stands["a"], "a1", "a wall after coming back")
	equal(yellow.shift.rests["mover_hall"], 2, "a column after coming back")
	equal(yellow.marks.own(), 1, "marks after coming back")
	equal(float(yellow.memory["heat"]), 78.0, "the thermostat after coming back")


func test_surveyors_tools() -> void:
	await _enter()
	var player := game.player
	await _stand(-3, 2.2, PI / 2.0)
	var laser := YellowTools.make("measure")
	Hands.of(player).take(laser)
	laser.on_use.call(player)
	var west: String = laser.data["reading"]
	check(west.contains("'"), "no reading: " + west)
	check(YellowTools.measured(10.0, Vector3.LEFT) > YellowTools.measured(10.0, Vector3.RIGHT) + 0.5, "both ways are as long")
	equal(YellowTools.in_feet(3.048), "10' 0\"", "ten feet")
	# Tape goes on walls, comes with a wall that moves, and is on every turn of the corridor.
	Hands.of(player).discard()
	var tape := YellowTools.make("tape")
	Hands.of(player).take(tape)
	await _stand(-4.6, 7.6, PI)
	tape.on_use.call(player)
	equal(yellow.marks.own(), 1, "marks")
	equal(yellow.marks.strips[0].on, "l", "the wall it is on")
	await _stand(-2.2, -12.65, 0.0)
	tape.on_use.call(player)
	equal(yellow.marks.own(), 2, "marks")
	equal((yellow.marks.get(&"_nodes") as Array).size(), 5, "strips to see")
	await _stand(1.0, 4.0, PI / 2.0)
	check(not yellow.marks.leave_one(), "someone else's mark came too soon")
	yellow.marks.stick(yellow.to_global(Vector3(-6.9, 1.4, 2.5)), Vector3.RIGHT, 0.0)
	check(yellow.marks.leave_one(), "nobody else leaves marks")
	check(yellow.marks.strips.size() > 3 and yellow.marks.own() == 3, "the mark counts as the player's")
	yellow.marks.peel(0)
	equal(yellow.marks.own(), 2, "marks after peeling one")
	# The night-light.
	Hands.of(player).discard()
	Hands.of(player).take(YellowTools.make("night_light"))
	var socket := _prop("Socket0")
	socket.call(&"_use", player)
	check(bool(socket.get(&"lit")) and Hands.of(player).item == null, "the night-light is not in the socket")
	socket.call(&"_use", player)
	check(Hands.has(player, "yellow_night_light"), "the night-light is not back in hand")
	# The kit gives each thing once.
	Hands.of(player).discard()
	var kit := _prop("Kit")
	await _stand(5.4, 8.35, -PI / 2.0)
	await use((kit.get(&"_handles") as Dictionary)["tape"] as Interactable, "the tape in the case")
	check(Hands.has(player, "yellow_tape"), "no tape in hand")


func test_floor_plan_corrects_itself() -> void:
	await _enter()
	var board := _prop("Clipboard")
	await _stand(5.4, 7.7, -PI / 2.0)
	await use(board.get(&"_handle") as Interactable, "the floor plan")
	var plan := Hands.of(game.player).item
	equal(plan.id, &"yellow_plan", "in hand")
	plan.on_use.call(game.player)
	var known: Dictionary = (board.get(&"_drawing") as Object).get(&"known")
	equal(known["l1"], "shut", "the wall on the plan")
	plan.on_use.call(game.player)
	equal((board.get(&"crosses") as Array).size(), 1, "crosses")
	yellow.shift.put_panel("l", "l2")
	plan.on_use.call(game.player)
	equal(known["l1"], "was", "the wall that moved, on the plan")
	equal(known["l2"], "shut", "where it is now, on the plan")


func test_telephone_runs_out_of_people() -> void:
	await _enter()
	var phone := _prop("Phone")
	await _stand(19.0, 0.2, -PI / 2.0)
	var station := phone.get_node(^"Station") as PropStation
	for number: int in 9:
		await use(station, "the telephone")
		phone.call(&"dial", number)
		equal(phone.get(&"_called"), number, "the number dialed")
		if number == 0:
			await wait_until(func() -> bool: return Captions.showing(phone).contains("Leasing"), 5.0, "leasing")
		if number == 8:
			await wait_until(func() -> bool: return Captions.showing(phone).contains("busy"), 5.0, "the busy signal")
		await press(&"leave")
		phone.call(&"_tidy")
		check(bool(phone.call(&"is_listed", number)), "a name went while the card was in sight")
		await _stand(19.0, 0.2, PI / 2.0)
		await get_tree().create_timer(0.6).timeout # The camera is on its way back.
		phone.call(&"_tidy")
		equal(phone.call(&"is_listed", number), number == 8, "listed after a call")
		await _stand(19.0, 0.2, -PI / 2.0)
	await _stand(9.0, 0.0, PI / 2.0)
	phone.call(&"_tidy")
	check(bool(phone.get(&"ringing")), "the telephone did not ring back")


func test_chairs_and_doors() -> void:
	await _enter()
	var player := game.player
	var rack := _prop("Rack")
	rack.call(&"_use", player)
	equal(rack.get(&"left"), 7, "chairs on the rack")
	await _stand(0, 3.4, PI)
	Hands.of(player).item.on_use.call(player)
	equal(Hands.of(player).item, null, "in hand after unfolding")
	await settle()
	var chair: YellowChair
	for node: Node in get_tree().get_nodes_in_group(&"yellow_chair"):
		if (node as YellowChair).loose:
			chair = node as YellowChair
	check(chair != null, "no chair on the floor")
	check(not chair.turn_away(), "a chair turned in sight")
	(chair.get(&"_seat") as Seat).use(player)
	equal(player.seat, chair.get(&"_seat"), "seat")
	player.stand()
	await _stand(-12, 12, 0.0)
	await get_tree().create_timer(0.7).timeout # The camera is still getting up.
	chair.rotation.y = 0.7
	check(chair.turn_away(), "a chair left alone did not turn")
	var state: Array = rack.call(&"capture")
	equal(state.size(), 1, "chairs in the save")
	# A door on brick, then on wallpaper, then on a door.
	var door := _prop("Brick")
	for wanted: int in [0, 1, 2, 0]:
		door.call(&"swing", true, true)
		equal(door.get(&"behind"), wanted, "what is behind the door")
		door.call(&"swing", false, true)


func test_open_house() -> void:
	await _enter()
	var book := _prop("GuestBook")
	book.call(&"sign_in")
	book.call(&"sign_in")
	equal(book.get(&"signed"), 1, "lines signed")
	await _stand(15, 6, PI)
	book.call(&"_sign_out")
	equal(book.get(&"left"), 1, "lines signed out")
	var tour := _prop("TapePlayer")
	tour.call(&"_take", game.player)
	Hands.of(game.player).item.on_use.call(game.player)
	await wait_until(func() -> bool: return Captions.showing(tour).contains("Welcome to thirteen"), 5.0, "the tour")
	Hands.of(game.player).item.on_use.call(game.player)
	check(not bool(tour.get(&"playing")), "the tour would not stop")
	_prop("Lift").call(&"call_car")
	check(bool(_prop("Lift").call(&"is_waiting")), "the button does nothing")
	# The photograph is of the room before.
	await _stand(11.0, 12.0, -PI / 2.0)
	_prop("Picture").call(&"_watch")
	await _stand(15.5, 12.0, -PI / 2.0)
	_prop("Picture").call(&"_watch")
	equal(_prop("Picture").get(&"room"), "s4", "the room in the picture")
	var drip := _prop("Drip")
	drip.call(&"_use", game.player)
	check(Hands.has(drip, "yellow_bucket") and not bool(drip.get(&"has_bucket")), "the bucket")
	drip.call(&"_use", game.player)
	check(bool(drip.get(&"has_bucket")), "the bucket is not back")
