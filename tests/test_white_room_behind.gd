extends TestSuite
## The makers' rooms behind the suite, used the way a visitor would.

const HERE := "Generated/Props/"


func _enter(at: Vector3) -> void:
	await start_game()
	await game.floors.load_floor(21)
	_stand(at)
	await physics_frames(20)


func _stand(at: Vector3) -> void:
	game.player.place(Vector3(at.x, Building.elevation(21) + 0.03, at.z))


func _thing(path: String) -> Node:
	return game.floors.floor_root.get_node(NodePath(HERE + path))


## The first thing in a prop whose prompt starts with some words.
func _find(prop: Node, words: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(words) and (node as Interactable).enabled:
			return node as Interactable
	check(false, "nothing called " + words)
	return null


func _named(prop: Node, id: String) -> Interactable:
	return prop.find_child(id, true, false) as Interactable


func test_white_room_behind_console() -> void:
	await _enter(Vector3(18.3, 0, 8.4))
	var room := WhiteRoom.of(game.floors)
	var console := _thing("BehindConsole") as WhiteRoomConsole
	var player := game.player
	await use(_named(console, "Dial"), "the dial")
	check(console.busy, "the dial did nothing")
	equal(room.age, WhiteRoom.ARRIVED, "the age must wait for the shutter")
	await wait_until(func() -> bool: return room.age == WhiteRoom.DINNER, 4.0, "the room to age")
	check(console.shut > 0.98, "the room aged with the shutter open")
	await look_at_point(Vector3(12.6, player.global_position.y + 0.6, 13.5))
	check(not room.is_watched(Vector3(12.6, player.global_position.y + 0.6, 13.5)), "the shutter should hide the bed")
	await wait_until(func() -> bool: return not console.busy, 8.0, "the shutter to open")
	await physics_frames(3)
	check(room.is_watched(Vector3(12.6, player.global_position.y + 0.6, 13.5)), "the bed can be seen through the glass")
	for i: int in 9:
		_named(console, "Dimmer").use(player)
	check(room.glow >= WhiteRoom.DIMMEST and room.glow < 0.7, "the floor should be dim but lit")
	_named(console, "Music").use(player)
	await physics_frames(5)
	check(console._waltz.playing, "no music")
	# The headphone hears who is there.
	await use(console.get_node(^"Station") as Interactable, "the headphone")
	await physics_frames(5)
	check(console._forks.playing and not console._breath.playing, "supper should be heard")
	room.set_age(WhiteRoom.ABED)
	await physics_frames(5)
	check(console._breath.playing and not console._forks.playing, "sleep should be heard")
	(console.get_node(^"Station") as PropStation).leave()
	await physics_frames(3)
	check(not console._breath.playing, "the headphone is hung up")
	await game.floors.load_floor(22)
	equal((Blocks.material("white_room_floor") as ShaderMaterial).get_shader_parameter(&"glow"), 1.0, "the floor's light after leaving")


func test_white_room_behind_log() -> void:
	await _enter(Vector3(4, 0, 9))
	var book := _thing("BehindLog").get_node(^"Log") as WhiteRoomLog
	await wait_until(func() -> bool: return not book.written().is_empty(), 3.0, "the makers to see the guest")
	var before := (Document.find(book.text).pages as Array).size()
	_stand(Vector3(12.6, 0, 11.6))
	(_thing("Bed").get_node(^"Station") as Interactable).use(game.player)
	await physics_frames(5)
	(_thing("Bed").get_node(^"Station") as PropStation).leave()
	Hands.of(game.player).take(WhiteRoomPears.hold())
	WhiteRoom.of(game.floors).tell(&"washed")
	await get_tree().create_timer(1.0).timeout
	var ids := book.written().map(func(line: Dictionary) -> String: return line.id)
	for id: String in ["entered", "lay", "washed", "carried:pear"]:
		check(id in ids, "the log missed: " + id)
	equal(ids.count("entered"), 1, "entered once")
	_stand(Vector3(18.0, 0, 10.4))
	await physics_frames(20)
	await use(book, "the log")
	check((book.data.pages as Array).size() > before, "no pages about the player")
	check("a pear" in str(book.data.pages), "the pear is not in the log")
	while book.turn(1):
		pass
	check(WhiteRoomLog.READING in str(book.data.pages[book.page]), "the last page is about now")
	book.leave()


func test_white_room_behind_office() -> void:
	await _enter(Vector3(6.6, 0, -12.9))
	var player := game.player
	var asker := _thing("BehindAsker") as WhiteRoomAsker
	await use(_named(asker, "No"), "the no button")
	await wait_until(func() -> bool: return not asker._thinking, 4.0, "the machine to think")
	equal(asker._note.text, WhiteRoomKit.data().questions[0].no, "the note")
	check("no" in (_thing("BehindWall").get("_notes") as Array)[0].text, "the wall should have the answer")
	await use(_named(asker, "Next"), "the crank")
	equal(asker.number, 1, "the next question")
	_stand(Vector3(2.6, 0, -6.4))
	await physics_frames(5)
	var catalog := _thing("BehindCatalog")
	var drawer := catalog.get_node(^"Drawer1") as PropStation
	await use(drawer, "a drawer")
	await get_tree().create_timer(0.5).timeout
	await press(&"right")
	equal(catalog.get("card"), 1, "the second card")
	drawer.leave()
	_stand(Vector3(1.5, 0, -13.3))
	await get_tree().create_timer(0.7).timeout
	var viewer := _thing("BehindViewer")
	await use(viewer.get_node(^"Station") as Interactable, "the telescope")
	viewer.set("_aim", viewer.call("way_to", 3))
	viewer.call("_show_aim")
	await physics_frames(5)
	check("Nobody has come" in Captions.showing(player), "the empty room was not recognized")
	(viewer.get_node(^"Station") as PropStation).leave()
	_named(_thing("BehindProgram"), "Switch").use(player)
	_named(_thing("BehindCalm"), "Plum").use(player)
	for id: String in ["Knob", "Ring", "Pull", "Ask"]:
		_named(_thing("BehindHandles"), id).use(player)
	await physics_frames(5)
	equal(_thing("BehindCalm").get("chosen"), 6, "the sample")


func test_white_room_behind_stores() -> void:
	await _enter(Vector3(12.4, 0, -9.2))
	var player := game.player
	await use(_find(_thing("BehindPears"), "Take a pear"), "a pear")
	check(Hands.has(player, "pear"), "no pear")
	var copier := _thing("BehindCopier") as WhiteRoomCopier
	_stand(Vector3(13.4, 0, -6.5))
	await physics_frames(5)
	await use(_named(copier, "Tray"), "the tray")
	check(Hands.of(player).item == null, "the pear should be in the tray")
	await wait_until(func() -> bool: return copier._copy != null and not copier.busy, 6.0, "the copy")
	await use(_named(copier, "Copy"), "the copy")
	equal(Hands.of(player).item.title, "Nearly a pear", "the copy's name")
	Hands.of(player).item.on_use.call(player)
	_named(copier, "Tray").use(player)
	check(Hands.has(player, "pear"), "the pear should come back")
	Hands.of(player).item.on_use.call(player)
	check(Hands.of(player).item == null, "the pear should be eaten")
	_stand(Vector3(9.75, 0, -13.7))
	await physics_frames(5)
	_find(_thing("BehindPackets"), "Take a soup tin").use(player)
	for i: int in 4: # Opened, and then three spoonfuls.
		Hands.of(player).item.on_use.call(player)
	equal(Hands.of(player).item.title, "Empty soup tin", "the tin")
	_find(_thing("BehindBooks"), "Take a book").use(player)
	Hands.of(player).item.on_use.call(player)
	equal(Hands.of(player).item.verb, "Close", "the book is open")
	var lamps := _thing("BehindLamps")
	for i: int in 8: # Each lamp lights the others, so all eight chains light them all.
		lamps.call("pull", i)
	equal(lamps.get("lit"), 255, "every lamp")
	var busts := _thing("BehindBusts")
	var turned: int = busts.get("turned")
	_named(busts, "Turned").use(player)
	player.yaw = 0.0
	await get_tree().create_timer(4.0).timeout
	_stand(Vector3(18.6, 0, -2.0)) # In the gallery, out of sight.
	await wait_until(func() -> bool: return busts.get("turned") != turned, 4.0, "another bust to turn")
	var doors := _thing("BehindDoors")
	for i: int in 5:
		_named(doors, "Door2").use(player)
	_named(doors, "Door4").use(player)
	await get_tree().create_timer(4.0).timeout


## Everything anywhere that is made by a static `hold` can be copied. These are
## the ones with moving parts, lettering and drawn pages.
func test_white_room_behind_copies_anything() -> void:
	await _enter(Vector3(13.4, 0, -6.5))
	var things: Array[Held] = [WhiteRoomPackets.hold(0), WhiteRoomPears.hold(), Office80Sheets.hold(Document.find("white_room_behind/stores"))]
	things.append(WhiteRoomCopier.nearly(things[1]))
	for thing: Held in things:
		add_child(thing)
		await get_tree().process_frame
		var copy := WhiteRoomCopier.nearly(thing)
		check(not copy.find_children("*", "MeshInstance3D", true, false).is_empty(), "nothing to see in the copy of " + thing.title)
		check(copy.id == WhiteRoomCopier.COPY and copy.data.is_empty(), "the copy knows too much")
		thing.free()
		add_child(copy)
		await get_tree().process_frame
		copy.free()


## No page of the log runs off its paper, even when everything was seen.
func test_white_room_behind_pages_fit() -> void:
	await _enter(Vector3(18.0, 0, 10.4))
	var book := _thing("BehindLog").get_node(^"Log") as WhiteRoomLog
	for id: String in WhiteRoomLog.SEEN:
		book.note(id)
	book.note("carried:thing", WhiteRoomLog.CARRIED % "a tin of peaches")
	book.refresh()
	var papers: Array[Dictionary] = [book.data]
	for id: String in ["schedule", "program", "stores", "notice", "window"]:
		papers.append(Document.find("white_room_behind/" + id))
	for paper: Dictionary in papers:
		for number: int in (paper.pages as Array).size():
			var page := DocumentPage.new(paper, number)
			add_child(page)
			await get_tree().process_frame
			await get_tree().process_frame
			var tall := page.column.get_combined_minimum_size().y + 2 * DocumentPage.MARGIN
			check(tall <= page.size.y + 40.0, "%s, page %d is %d tall on %d" % [paper.name, number + 1, tall, page.size.y])
			page.queue_free()
