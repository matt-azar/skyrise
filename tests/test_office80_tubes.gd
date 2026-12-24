extends TestSuite
## The Aerotube network: capsules arrive with what was put in them, slips get
## the right answers, and all of it survives leaving the floor.

const STATION := "res://game/props/generated/office80_tube_station.tscn"


func clean_up() -> void:
	Office80TubeStation.haste = 1.0
	await super()
	await get_tree().create_timer(0.2).timeout # Lets the last sounds go.


func test_answers_match_the_question() -> void:
	for ask: Array in [["my file", "E", "own_file", "E"], ["Please send MY FILE.", "C", "own_file", "E"], ["Where's Ivy?", "A", "a_ivy", "A"],
			["who is there?", "D", "d_who", "D"], ["Coffee, please!", "C", "c_coffee", "C"], ["policy 26-0417", "E", "e_0417", "E"],
			["file on Harold Brandt", "E", "e_brandt", "E"], ["", "?", "w_nothing", "?"], ["my file", "?", "w_fall_1", "?"], ["golf balls or a golf ball", "C", "c_golf", "C"]]:
		var reply := Office80Tubes.answer(ask[0], ask[1], {})
		equal(reply.id, ask[2], "answer to '%s' from %s" % [ask[0], ask[1]])
		equal(reply.from, ask[3], "who answered '%s'" % ask[0])
	var given := {}
	var first := Office80Tubes.answer("ivy", "E", given)
	var second := Office80Tubes.answer("ivy", "E", given)
	check(first.id != second.id, "asking twice gave the same answer")
	for letter: String in Office80Tubes.LETTERS:
		check(not Office80Tubes.answer("zebra", letter, {}).is_empty(), "no answer for anything at " + letter)


func test_every_reply_fits_its_paper() -> void:
	var words := Office80Tubes.data()
	check((words.replies as Array).size() >= 30, "too few replies")
	var pages: Array[DocumentPage] = []
	for reply: Dictionary in (words.replies as Array) + (words.unasked as Array):
		var from: String = reply.get("answers", reply.from)
		var sheet := Office80Tubes.sheet(reply, from, "A request that is about as long as they can get")
		for number: int in (sheet.pages as Array).size():
			var page := DocumentPage.new(sheet, number)
			page.name = reply.id + str(number)
			add_child(page)
			pages.append(page)
	for request: String in words.suggestions:
		pages.append(DocumentPage.new(Office80Tubes.slip_sheet(request, "D", "D"), 0))
		add_child(pages[-1])
	await get_tree().process_frame
	await get_tree().process_frame
	for page: DocumentPage in pages:
		var room := page.size - Vector2.ONE * DocumentPage.MARGIN * 1.4
		var used := page.column.get_combined_minimum_size() + Vector2(0, DocumentPage.MARGIN)
		check(used.y <= room.y and used.x <= room.x, "%s needs %s of %s" % [page.name, used, room])
		page.queue_free()


func test_things_arrive_as_they_were() -> void:
	await start_game()
	var stations := _build(["A", "E", ""])
	Office80TubeStation.haste = 40.0
	var paper := OfficePaper.make({"name": "memo", "style": "typed", "pages": [[{"text": "Not for Ivy."}]]})
	Hands.of(game.player).take(paper)
	stations[0]._choose("E", false)
	stations[0]._use_mouth(game.player)
	equal(Hands.of(game.player).item, null, "in hand after sending")
	equal(stations[0].rack, 3, "capsules left")
	await wait_until(func() -> bool: return stations[1].basket.size() == 1 and stations[1].basket[0].get_parent() == stations[1], 4.0, "the capsule at E")
	stations[1]._use_basket(game.player)
	equal(Hands.of(game.player).item, paper, "taken out at E")
	equal(OfficePaper.sheet_of(paper).pages[0][0].text, "Not for Ivy.", "the words on it")
	# The worn label sends the same page back, improved.
	stations[0]._choose(Office80Tubes.WORN, false)
	stations[0]._use_mouth(game.player)
	await wait_until(func() -> bool: return stations[0].basket.size() == 1, 5.0, "the page back from the worn label")
	var sheet := OfficePaper.sheet_of(stations[0].basket[0].contents)
	equal(sheet.pages[0][0].text, "Not for you.", "the changed words")
	equal((sheet.pages as Array).size(), 2, "pages, with theirs")


func test_slips_are_answered_and_remembered() -> void:
	await start_game()
	var stations := _build(["A", "E"])
	Office80TubeStation.haste = 40.0
	stations[0].send(Office80Capsule.make(Office80Tubes.slip("my file", "E", "A")), "E")
	await wait_until(func() -> bool: return stations[0].basket.size() == 1, 5.0, "a reply at A")
	equal(stations[0].basket[0].from, "E", "who replied")
	equal(stations[0].basket[0].contents.title, "Archive Slip", "the reply")
	check(stations[1].basket.is_empty(), "the slip stayed at E")
	# Nobody built a station C, and Mr. Brandt answers anyway.
	stations[0].send(Office80Capsule.make(Office80Tubes.slip("golf", "C", "A")), "C")
	await wait_until(func() -> bool: return stations[0].basket.size() == 2, 3.0, "a reply from C")
	equal(stations[0].basket[1].contents.id, &"office80_golf_ball", "what Brandt sent")
	# Leave the floor with one on its way.
	Office80TubeStation.haste = 1.0
	stations[0].send(Office80Capsule.make(Office80Tubes.slip("ivy", "E", "A")), "E")
	var saved: Array = []
	for station: Office80TubeStation in stations:
		saved.append(JSON.parse_string(JSON.stringify(station.capture())))
		station.free()
	stations = _build(["A", "E"])
	for i: int in 2:
		stations[i].restore(saved[i])
	equal(stations[0].basket.size(), 2, "capsules still in the basket")
	equal(stations[0].basket[1].contents.id, &"office80_golf_ball", "the ball after coming back")
	Office80TubeStation.haste = 40.0
	await wait_until(func() -> bool: return stations[0].basket.size() == 3, 5.0, "the late reply")
	stations[0]._use_basket(game.player)
	stations[0].send_unasked()
	await wait_until(func() -> bool: return stations[0].basket.size() == 3, 3.0, "a capsule nobody asked for")


func test_typing_a_slip() -> void:
	await start_game()
	var station := _build(["A"])[0]
	station._pad.use(game.player)
	for letter: String in "ivyx":
		_type(station, letter.unicode_at(0), OS.find_keycode_from_string(letter.to_upper()))
	_type(station, 0, KEY_BACKSPACE)
	_type(station, 0, KEY_ENTER)
	equal(game.player.station, null, "station after tearing off the slip")
	var held := Hands.of(game.player).item
	equal(held.data.get("request"), "ivy", "the request on the slip")
	station._use_rack(game.player)
	equal((Hands.of(game.player).item as Office80Capsule).contents, held, "what is in the capsule")


func test_letters_move_between_pigeonholes() -> void:
	await start_game()
	var wall := (load("res://game/props/generated/office80_pigeonholes.tscn") as PackedScene).instantiate() as Office80Pigeonholes
	game.floors.floor_root.add_child(wall)
	var from := wall._names.find("Talley")
	var to := wall._names.find("Abbott")
	wall.use_hole(from, game.player)
	check(wall.letters[from].is_empty(), "the letter is still in its hole")
	wall.use_hole(to, game.player)
	equal(wall.letters[to].name, "letter for G. Talley", "the letter in its new hole")
	equal(Hands.of(game.player).item, null, "in hand after posting it")


func test_mail_cart_rolls_and_stops() -> void:
	await start_game()
	var cart := (load("res://game/props/generated/office80_mail_cart.tscn") as PackedScene).instantiate() as Office80MailCart
	add_child(cart)
	cart.global_position = Vector3(0, 500, 0)
	cart.roll(Vector3(0.6, 0, 0))
	await wait_until(func() -> bool: return cart.speed == Vector3.ZERO, 2.5, "the cart to stop")
	check(cart.global_position.x > 0.15 and cart.global_position.x < 0.6, "the cart rolled %s" % cart.global_position.x)
	check(not cart.is_physics_processing(), "a cart at rest is still working")
	# Walk into it.
	cart.global_position = game.player.global_position + Vector3(0, 0, -1.0)
	game.player.yaw = 0.0
	var before := cart.global_position.z
	Input.action_press(&"forward")
	await physics_frames(60)
	Input.action_release(&"forward")
	check(cart.global_position.z < before - 0.2, "walking into the cart moved it %s" % (cart.global_position.z - before))
	cart.free()


func test_every_part_can_be_pointed_at() -> void:
	await start_game()
	for kind: String in ["office80_tube_station", "office80_pigeonholes"]:
		var prop := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Prop
		game.floors.floor_root.add_child(prop)
		prop.global_position = game.player.global_position + Vector3(0, 0, -0.85 if kind == "office80_tube_station" else -1.0)
		await physics_frames(2)
		for part: Node in prop.find_children("*", "Interactable", true, false):
			await look_at_point((part as Node3D).global_position)
			await wait_until(func() -> bool: return game.player.target == part, 1.0, "a look at " + (part as Interactable).prompt)
		if prop is Office80Pigeonholes:
			var wall := prop as Office80Pigeonholes
			for hole: int in [0, 11, 30]:
				await look_at_point(wall.to_global(wall._corner(hole) + Vector3(0, Office80Pigeonholes.CELL.y / 2.0, 0)))
				await wait_until(func() -> bool: return wall._pointed == hole, 1.0, "hole %d, not %d" % [hole, wall._pointed])
		prop.free()


func _type(station: Office80TubeStation, unicode: int, code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.unicode = unicode
	event.keycode = code
	station._pad._station_input(event)


## Far from the player, so nobody is shy.
func _build(letters: Array) -> Array[Office80TubeStation]:
	var built: Array[Office80TubeStation] = []
	for i: int in letters.size():
		var station := (load(STATION) as PackedScene).instantiate() as Office80TubeStation
		station.letter = letters[i]
		station.position = Vector3(100 + i * 5, 0, 0)
		game.floors.floor_root.add_child(station)
		built.append(station)
	return built
