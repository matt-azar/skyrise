extends TestSuite
## The upstairs corridor of the Merrow House and the rooms along it.


func test_haunted_corridor_long_walk() -> void:
	var walk := await _go_to("CorridorWalk", Vector3(0.4, 0, 1.1)) as HauntedLongWalk
	if walk == null:
		return
	var player := game.player
	var level := game.floors.level
	var chair := _prop("CorridorWheelchair") as HauntedWheelchair
	await _walk_to(3.4)
	check(not walk.walking and _x() > 3.0, "the corridor moved the player without being asked")
	# It starts with the bell.
	await _set_out(walk)
	check(chair.is_away and not chair.visible, "the wheelchair is still in the way")
	var news: Array = []
	HauntedHouse.of(walk).news.connect(func(what: StringName, about: Dictionary) -> void: news.append([what, about]))
	player.yaw = -PI / 2.0
	await _walk_to(HauntedLongWalk.WRAP + 0.1, false)
	await wait_until(func() -> bool: return walk.passes == 1, 4.0, "the first pass")
	check(_x() < -6.0 and _x() > -8.5, "moved to %.1f" % _x())
	check(absf(angle_difference(player.yaw, -PI / 2.0)) < 0.01, "the way they face changed")
	check(walk._furthest > 2.5 and walk._furthest < 4.0, "distance walked %.1f" % walk._furthest)
	equal(game.floors.level, level, "level")
	# Turning back ends it.
	player.place(walk._hall.to_global(Vector3(-5, 0.02, -6.1)))
	await physics_frames(3)
	player.place(walk._hall.to_global(Vector3(-7, 0.02, -6.1)))
	await wait_until(func() -> bool: return not walk.walking and not walk._busy, 3.0, "turning back to end it")
	check(chair.visible and not walk._end.visible, "the corridor was not put back")
	equal((_prop("CorridorPictureN2") as HauntedWalkPicture).shown, "stefanina", "picture after the walk")
	# All the way.
	await _set_out(walk)
	for i: int in HauntedLongWalk.LAST:
		player.place(walk._hall.to_global(Vector3(-2, 0.02, -6.1)))
		await physics_frames(2)
		player.place(walk._hall.to_global(Vector3(2.8, 0.02, -6.1)))
		await physics_frames(3)
		equal(walk.passes, i + 1, "passes")
	var room := _prop("CorridorRoomsChanging") as HauntedChangingRoom
	equal(room.now, "end", "the room at the end")
	check(room.door().is_open and walk._end.visible, "the way into the last room")
	player.place(walk._hall.to_global(Vector3(5, 0.02, -8.9)), 0.0)
	await wait_until(func() -> bool: return not walk.walking, 2.0, "arriving")
	check(news.any(func(item: Array) -> bool: return item[0] == &"walked"), "no news of the walk")
	equal(int(HauntedHouse.of(walk).memory.corridor_walks), 1, "walks remembered")
	check(not walk._end.visible, "the end wall is still in the corridor")
	# Leave and shut the door, and it is another room.
	player.place(walk._hall.to_global(Vector3(3, 0.02, -6.2)), 0.0)
	room.door().close()
	await wait_until(func() -> bool: return room.now != "end", 3.0, "the last room to go")


## What is seen just before the player is moved back has to match what is seen after.
func test_haunted_corridor_phones_wait() -> void:
	var room := await _go_to("CorridorRoomsChanging", Vector3(0, 0, 1.2)) as HauntedChangingRoom
	if room == null:
		return
	var walk := _prop("CorridorWalk") as HauntedLongWalk
	var said: Array[String] = []
	var phone := walk._phone
	phone.process_mode = Node.PROCESS_MODE_INHERIT # As it is while the walk goes past it.
	phone._voice.said.connect(func(id: String) -> void: said.append(id.get_file()))
	for turn: int in 2:
		phone._on_answered(game.player)
		await wait_until(func() -> bool: return said.size() == turn + 1, 10.0, "the kitchen, turn %d" % turn)
	phone.stop()
	phone._on_answered(game.player)
	await wait_until(func() -> bool: return said.size() == 3, 10.0, "the kitchen on the next walk")
	equal(said, ["phone_1", "phone_2", "phone_1"] as Array[String], "what the kitchen said")
	for bell: Node in walk.find_children("*", "AudioStreamPlayer3D", true, false) + room.find_children("*", "AudioStreamPlayer3D", true, false):
		var stream := (bell as AudioStreamPlayer3D).stream
		check(stream == null or not stream.resource_path.contains("phone_ring"), "a telephone here has a bell")


func test_haunted_corridor_matches_itself() -> void:
	var walk := await _go_to("CorridorWalk", Vector3(0.4, 0, 1.1)) as HauntedLongWalk
	if walk == null:
		return
	await _set_out(walk)
	for i: int in HauntedLongWalk.LAST:
		var before := _seen(walk)
		walk.passes += 1
		walk._dress()
		var after := _seen(walk)
		for at: Vector3 in before:
			var x := at.x - HauntedLongWalk.PERIOD
			if at.x > -3.6 and at.x < 8.8:
				var there := Vector3(snappedf(x, 0.1), at.y, at.z)
				check(after.get(there, "nothing") == before[at], "pass %d: %s at %s became %s" % [i + 1, before[at], at, after.get(there, "nothing")])


func test_haunted_corridor_room_changes() -> void:
	var room := await _go_to("CorridorRoomsChanging", Vector3(0, 0, 1.2)) as HauntedChangingRoom
	if room == null:
		return
	equal(room.now, "red", "the first room")
	var red := _prop("CorridorRoomsRedBed") as Node3D
	for id: String in HauntedChangingRoom.ROUND.slice(1) + ["red"]:
		room.door().open(game.player.global_position, true)
		await physics_frames(3)
		equal(room.now == "red", red.visible, "the real room shows")
		for other: String in HauntedChangingRoom.ALL:
			equal(room._sets[other].visible, other == room.now, other + " shows")
		if room.now != "red": # There is ground to stand on, and it is not in a wall.
			check(not game.player.test_move(Transform3D(Basis.IDENTITY, room.to_global(Vector3(0, 0.03, -1.3))), Vector3.ZERO), "no room to stand in " + room.now)
		room.door().close(true)
		await physics_frames(3)
		equal(room.now, id, "the next room")
	# Shut in, nothing changes.
	room.door().open(game.player.global_position, true)
	await physics_frames(2)
	game.player.place(room.to_global(Vector3(0, 0.02, -2.0)))
	room.door().close(true)
	await physics_frames(3)
	equal(room.now, "red", "the room with somebody in it")


func test_haunted_corridor_chalk_door_and_lift() -> void:
	var room := await _go_to("CorridorRoomsChanging", Vector3(0, 0, -2.0)) as HauntedChangingRoom
	if room == null:
		return
	room.show_set("white")
	game.player.place(room.to_global(Vector3(0, 0.02, -4.0)), 0.0)
	var white := room.current()
	white.call(&"draw_next")
	equal(white.get(&"drawn"), 1, "things drawn")
	white.call(&"_on_door", game.player)
	await wait_until(func() -> bool: return not white.get(&"_busy"), 4.0, "an answer")
	white.call(&"_on_door", game.player)
	await wait_until(func() -> bool: return _x() < -16.0, 5.0, "the way out")
	equal(HauntedHouse.of(room).player_place(), "corridor", "where the drawing leads")
	room.show_set("lift")
	game.player.place(room.to_global(Vector3(0, 0.02, -1.4)), PI)
	var lift := room.current()
	lift.call(&"ride", 5)
	await physics_frames(20)
	check(lift.call(&"is_moving"), "the elevator that is not one did not move")
	game.player.place(room.to_global(Vector3(0, 0.02, 1.2)))
	await wait_until(func() -> bool: return not lift.call(&"is_moving"), 2.0, "it to stop for nobody")
	equal(game.player.rumble, 0.0, "rumble left behind")


func test_haunted_corridor_ceiling_room() -> void:
	var room := await _go_to("CorridorRoomsUpside", Vector3(1.6, 0, 1.2)) as HauntedUpsideRoom
	if room == null:
		return
	var tea := (room.find_children("*", "Seat", true, false)[0] as Node3D)
	check(tea.global_position.y > room.global_position.y + 2.0, "the furniture is on the floor")
	room._station.use(game.player)
	await wait_until(func() -> bool: return room.is_over and game.player.station == null, 8.0, "the room to turn over")
	check(tea.global_position.y < room.global_position.y + 1.0, "the furniture is still on the ceiling")
	await physics_frames(20)
	check(absf(game.player.global_position.y - room.global_position.y) < 0.1, "standing at the wrong height")
	check(not game.player.test_move(game.player.global_transform, Vector3.ZERO), "standing in the furniture")
	equal(game.floors.level, 67, "level on the ceiling")
	# The chair can be reached again, and so can the door.
	await look_at_point(room._station.global_position)
	equal(game.player.target, room._station, "the chair overhead")
	room._leave_by_door(game.player)
	await wait_until(func() -> bool: return not room.is_over, 2.0, "the door to turn it back")
	# Anyone who leaves some other way finds it as it was.
	room.turn(true)
	game.player.place(room.to_global(Vector3(0, 0.02, 5.0)))
	await physics_frames(4)
	check(not room.is_over, "the room stayed turned over")
	room.drop_marble()


func test_haunted_corridor_clocks() -> void:
	var bench := await _go_to("CorridorClocksBench", Vector3(-0.2, 0, 0.9)) as HauntedClockRoom
	if bench == null:
		return
	equal(bench.whose_hour(HauntedClock.seconds_of("4:04")), "pip", "whose hour")
	equal(bench.whose_hour(HauntedClock.seconds_of("9:40")), "", "nobody's hour")
	check(bench._clocks.size() > 30, "clocks found: %d" % bench._clocks.size())
	bench._station.use(game.player)
	Input.action_press(&"right")
	await get_tree().create_timer(0.7).timeout
	Input.action_release(&"right")
	check(bench.time > HauntedClockRoom.START + 300.0, "the hands did not turn")
	for hour: Dictionary in bench._hours:
		bench.time = HauntedClock.seconds_of(hour.time)
		bench._on_set()
	equal(bench.told.size(), 7, "hours told")
	await press(&"leave")
	bench._on_minute(game.player)
	check(Hands.has(bench, "spare_minute"), "no spare minute")
	for clock: HauntedClock in bench._clocks:
		if not clock.whose.is_empty():
			bench.wind(clock)
	equal(bench.family_wound(), 7, "clocks wound")
	var saved: Variant = bench.capture()
	bench._since = 8.8
	await wait_until(func() -> bool: return bench.is_afternoon, 3.0, "the afternoon")
	bench.restore(saved)
	check(not bench.has_minute, "the minute came back")


func test_haunted_corridor_lodger() -> void:
	var diary := await _go_to("CorridorLodgerDiary", Vector3(0, 0, 0.9))
	if diary == null:
		return
	diary.call(&"_on_used", game.player)
	check(not diary.get(&"is_open"), "it opened without a key")
	_prop("CorridorLodgerLamp").call(&"_on_looked", game.player)
	check(Hands.has(diary, "diary_key"), "no key under the lamp")
	diary.call(&"_on_used", game.player)
	check(diary.get(&"is_open") and game.player.station is Document, "the diary is not being read")
	await press(&"leave")
	var bag := _prop("CorridorLodgerBag")
	bag.call(&"shut", true)
	bag.call(&"_wait_at", 1)
	var saved: Variant = bag.call(&"capture")
	bag.call(&"_wait_at", 0)
	bag.call(&"restore", saved)
	equal(bag.get(&"stage"), 1, "where the bag waits")
	# The wheelchair takes whoever sits in it to the window.
	var chair := _prop("CorridorWheelchair") as HauntedWheelchair
	game.player.place(chair.to_global(Vector3(0, 0.02, 1.0)))
	chair._seat.use(game.player)
	var from := chair.position.x
	await get_tree().create_timer(HauntedWheelchair.WAIT + 2.5).timeout
	check(absf(chair.position.x - from) > 0.3, "the wheelchair stayed where it was")
	game.player.stand()
	await physics_frames(20)
	check(absf(_x() - chair.position.x) < 1.5, "the sitter was left behind")
	check(not game.player.test_move(game.player.global_transform, Vector3.ZERO), "standing up in the furniture")


# --- Getting about


func _set_out(walk: HauntedLongWalk) -> void:
	game.player.place(walk._hall.to_global(Vector3(-17.6, 0.02, -6.2)), -PI / 2.0)
	walk.start(game.player)
	await wait_until(func() -> bool: return walk.walking and not walk._busy, 6.0, "the walk to begin")


## Every picture, lamp and extra thing in the corridor, by where it is.
func _seen(walk: HauntedLongWalk) -> Dictionary:
	var made := {}
	for picture: HauntedWalkPicture in walk._pictures:
		made[_rough(picture.position)] = picture.shown
	for bracket: HauntedBracket in walk._brackets:
		made[_rough(bracket.position)] = "blue" if bracket.flame.cold else "warm"
	for i: int in walk._paper.size():
		made[_rough(walk._paper[i].position)] = "papered" if walk._paper[i].visible else "door"
	for piece: Node3D in [walk._phone, walk._tea, walk._chair]:
		if piece.visible:
			made[_rough(piece.position)] = String(piece.name)
	for slat: MeshInstance3D in walk._slats:
		made[_rough(Vector3(slat.position.x, 9, 0))] = snappedf(slat.position.y, 0.01) if slat.visible else 0.0
	return made


func _rough(at: Vector3) -> Vector3:
	return Vector3(snappedf(at.x, 0.1), snappedf(at.y, 0.5), snappedf(at.z, 0.5))


func _walk_to(x: float, wait := true) -> void:
	game.player.yaw = -PI / 2.0
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	if wait:
		await wait_until(func() -> bool: return _x() > x, 12.0, "walking to %.1f" % x)
	else:
		await wait_until(func() -> bool: return (_prop("CorridorWalk") as HauntedLongWalk).passes > 0, 12.0, "walking past %.1f" % x)
	Input.action_release(&"forward")
	Input.action_release(&"sprint")


func _x() -> float:
	return (_props() as Node3D).to_local(game.player.global_position).x


func _go_to(id: String, spot: Vector3) -> Node3D:
	await start_on(67)
	var prop := _prop(id)
	if prop != null:
		game.player.place(Vector3(prop.global_position.x, Building.elevation(67) + 0.02, prop.global_position.z) + prop.global_basis * spot, prop.global_rotation.y)
		await physics_frames(4)
	return prop


func _prop(id: String) -> Node3D:
	var found := _props().get_node_or_null(NodePath(id)) as Node3D
	check(found != null, "no " + id)
	return found


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")
