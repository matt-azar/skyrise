extends TestSuite
## The suite's table, mirror, notebook and furniture, used the way a guest would.

const HERE := "Generated/Props/"

var room: WhiteRoom


func _enter(x: float, z: float, age := WhiteRoom.ARRIVED) -> void:
	await start_game()
	await game.floors.load_floor(21)
	room = WhiteRoom.of(game.floors)
	_stand(x, z)
	await physics_frames(20)
	if age != WhiteRoom.ARRIVED:
		game.player.place(Vector3(0, _up(), 8), 0.0) # Out of sight.
		room.set_age(age)
		await get_tree().create_timer(0.6).timeout
		_stand(x, z)
	await physics_frames(10)


func _up() -> float:
	return Building.elevation(21) + 0.03


func _stand(x: float, z: float) -> void:
	game.player.place(Vector3(x, _up(), z))


func _thing(path: String) -> Node:
	return game.floors.floor_root.get_node(NodePath(HERE + path))


func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func test_white_room_suite_dinner() -> void:
	await _enter(8.4, 4.4)
	var dinner := _thing("Dinner") as WhiteRoomDinner
	check(not dinner.visible, "the table should be bare at first")
	await _enter(7.7, 4.9, WhiteRoom.DINNER)
	dinner = _thing("Dinner") as WhiteRoomDinner
	check(dinner.visible and dinner.laid, "dinner should be laid")
	await use(_find(_thing("DiningChair"), "Sit"), "the chair")
	await get_tree().create_timer(1.0).timeout
	check(game.player.seat != null, "not sitting")
	var eye := game.player.camera
	for i: int in 3:
		var cover := dinner._lifts[i]
		await _aim(eye, cover.global_position)
		equal(game.player.target, cover, "looking at cover %d" % i)
		await press(&"interact")
		await get_tree().create_timer(0.8).timeout
	check(not dinner.open.has(false), "the covers should be off")
	for i: int in 3:
		for bite: int in 4:
			await _aim(eye, dinner._eats[i].global_position)
			equal(game.player.target, dinner._eats[i], "looking at dish %d" % i)
			await press(&"interact")
	check(dinner.bites.min() == 4, "bites left over: %s" % [dinner.bites])
	await _aim(eye, dinner._drink.global_position)
	await press(&"interact")
	equal(dinner.wine, 2, "wine left")
	var salt := _find(dinner, "Reach for the salt")
	await _aim(eye, salt.global_position)
	equal(game.player.target, salt, "looking at the salt")
	await press(&"interact")
	await wait_until(func() -> bool: return dinner.is_broken, 5.0, "the glass to break")
	await wait_until(func() -> bool: return room.age == WhiteRoom.ABED, 6.0, "the room to grow older")
	check(dinner.is_broken, "the pieces should stay while someone is near")
	await wait_until(func() -> bool: return dinner._shards.is_empty(), 5.0, "the pieces to settle")
	var saved: Variant = dinner.capture()
	check(bool(saved.broken), "a broken glass should be remembered")
	game.player.stand()
	await get_tree().create_timer(1.0).timeout
	_stand(0, 8)
	await wait_until(func() -> bool: return not dinner.is_broken and dinner.dishes[0] == "broth", 4.0, "the table to be laid again")


func _aim(eye: Camera3D, point: Vector3) -> void:
	var way := (point - eye.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()


func test_white_room_suite_broken_glass_twice() -> void:
	await _enter(8.4, 4.4, WhiteRoom.SLAB)
	var dinner := _thing("Dinner") as WhiteRoomDinner
	dinner.reach_for_salt(game.player)
	await wait_until(func() -> bool: return dinner.is_broken, 5.0, "the glass to break")
	dinner.restore(dinner.capture())
	check(dinner.is_broken, "still broken")
	await get_tree().create_timer(3.2).timeout
	equal(room.age, int(WhiteRoom.SLAB), "the room should not get younger")
	_stand(0, 8)
	await wait_until(func() -> bool: return not dinner.is_broken, 4.0, "a whole glass in an old room")


func test_white_room_suite_supper() -> void:
	await _enter(12, 0, WhiteRoom.DINNER)
	var dinner := _thing("Dinner") as WhiteRoomDinner
	await wait_until(func() -> bool: return dinner._supper.playing, 3.0, "cutlery")
	dinner._heard = 9.0
	_stand(12, 6)
	await wait_until(func() -> bool: return not dinner._supper.playing, 3.0, "quiet")
	equal(dinner.bites[0], 1, "somebody should have had a bite")


func test_white_room_suite_mirror() -> void:
	await _enter(14, 8)
	var mirror := _thing("Mirror")
	mirror.set_process(true) # Nothing is on a screen here.
	await look_at_point(Vector3(17, _up() + 1.6, 8))
	await wait_until(func() -> bool: return mirror.get(&"drawing"), 3.0, "a reflection")
	_stand(18.7, 8)
	await look_at_point(Vector3(17, _up() + 1.6, 8))
	check(not mirror.get(&"drawing"), "nothing to draw from behind")
	equal(game.player.target, null, "nothing to use from behind the mirror")


func test_white_room_suite_notebook() -> void:
	await _enter(15.0, 4.3)
	var notes := _thing("Notebook/Station") as WhiteRoomNotes
	equal(notes.written, 1, "entries at first")
	await use(notes, "the notebook")
	equal(game.player.station, notes, "reading")
	equal(notes.page, 1, "it should open at the last entry")
	notes.leave()
	room.lives = 1
	room.set_age(WhiteRoom.SLAB)
	equal(notes.written, 8, "entries in a second life")


func test_white_room_suite_things() -> void:
	await _enter(15.6, 5.0, WhiteRoom.ABED)
	for id: String in ["Spectacles", "Slippers", "Cane", "Shawl", "Medicine"]:
		check((_thing(id) as Node3D).visible, id + " should be here by now")
	var clock := _thing("Clock")
	var before: float = clock.get(&"minutes")
	await wait_until(func() -> bool: return float(clock.get(&"minutes")) > before, 3.0, "the clock to go unseen")
	_stand(15.4, 12.3)
	await look_at_point(Vector3(16.9, _up() + 1.1, 12.3))
	await wait_until(func() -> bool: return not clock.get(&"is_going"), 2.0, "the clock to stop")
	_stand(11.0, 13.75)
	await physics_frames(3)
	var medicine := _find(_thing("Medicine"), "Take")
	await use(medicine, "the medicine")
	equal(int(_thing("Medicine").get(&"taken")), 1, "glasses taken")
	_stand(10.6, 14.0)
	await physics_frames(3)
	await use(_find(_thing("Cane"), "Take"), "the cane")
	check(Hands.has(game.player, "white_room_cane"), "no cane")
	_stand(14.1, 13.7)
	await physics_frames(3)
	var stand := _thing("NightstandEast") as WhiteRoomDrawers
	await use(stand._handles[0], "the drawer")
	check(stand.opened[0], "the drawer did not open")
	await get_tree().create_timer(0.7).timeout
	await use(_find(stand, "Read"), "the card")
	equal(game.player.station, _find(stand, "Read"), "reading the card")
	game.player.station.leave()


func test_white_room_suite_within_reach() -> void:
	await _enter(5.2, 11.4)
	for spot: Array in [[5.0, 11.7, "Books", "Read \"Birds"], [5.0, 11.7, "Books", "Read \"Dinner"], [16.0, 4.6, "Directory", "Read"], [8.9, 4.6, "PaintingDancers", "Look"], [3.1, 5.6, "PaintingVineyard", "Look"],
			[7.6, 13.4, "PaintingSwing", "Look"], [15.7, 12.3, "PaintingDeclaration", "Look"], [9.7, 13.6, "StatueWest", "Look"], [2.9, 11.0, "Bust", "Look"], [11.0, 13.6, "LampWest", "Turn"], [9.2, 4.3, "VaseNorthEast", "Smell"]]:
		_stand(spot[0], spot[1])
		await physics_frames(4)
		await use(_find(_thing(spot[2]), spot[3]), "%s %s" % [spot[2], spot[3]])
		if game.player.station != null:
			game.player.station.leave()
		await physics_frames(3)
