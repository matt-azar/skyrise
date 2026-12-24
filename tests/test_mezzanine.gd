extends TestSuite
## The mezzanine: its stairs, and everything on it that can be used.

const LEVEL := 2


func test_chess_rules() -> void:
	# The known number of positions after one, two and three moves.
	equal(_count(ChessRules.new(), 1), 20, "first moves")
	equal(_count(ChessRules.new(), 2), 400, "positions after two moves")
	equal(_count(ChessRules.new(), 3), 8902, "positions after three moves")
	# A position with castling, pins, promotions and capturing in passing.
	var hard := _position("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R")
	equal(_count(hard, 1), 48, "moves in the hard position")
	equal(_count(hard, 2), 2039, "positions two moves on")
	# Fool's mate, found by the computer and seen as the end.
	var game := ChessRules.new()
	for move: Vector2i in [Vector2i(13, 21), Vector2i(52, 36), Vector2i(14, 30)]:
		check(move in game.moves(), "%s should be allowed" % move)
		game.play(move)
	equal(game.think(3, false), Vector2i(59, 31), "the mating move")
	game.play(Vector2i(59, 31))
	equal(game.ending(), "mate", "after fool's mate")
	equal(ChessRules.from_data(JSON.parse_string(JSON.stringify(game.to_data()))).ending(), "mate", "after saving")
	var stuck := _position("7k/5Q2/6K1/8/8/8/8/8")
	stuck.white = false
	stuck.castling = 0
	equal(stuck.ending(), "stalemate", "a king with nowhere to go")


func test_the_table_plays_back_and_remembers() -> void:
	await _start()
	var table := _prop("ChessTable")
	table.set("patience", 0.05)
	check(not await table.call("play_white", Vector2i(12, 36)), "a pawn moved three squares")
	check(await table.call("play_white", Vector2i(12, 28)), "the pawn could not move")
	var rules := table.get("rules") as ChessRules
	check(rules.white, "black did not answer")
	equal(rules.squares[28], ChessRules.PAWN, "white's pawn")
	var after := Array(rules.squares)
	await game.floors.load_floor(30)
	await game.floors.load_floor(LEVEL)
	equal(Array((_prop("ChessTable").get("rules") as ChessRules).squares), after, "the board after a ride")


func test_the_model_has_every_stop() -> void:
	await _start()
	var model := _prop("TowerModel")
	for stop: Dictionary in Building.stops_above_ground():
		check(model.find_child("Level%d" % int(stop.level), true, false) is Interactable, "no button for level %d" % int(stop.level))
	await _stand(Vector3(14.4, 0, -8.7), PI * 0.0)
	await use(model.find_child("Level30", true, false) as Interactable, "the button for 30")
	var lit: Dictionary = model.get("lit")
	check(lit.has(30), "level 30 did not light")
	await get_tree().create_timer(1.2).timeout
	model.call("press_level", 30)
	check(not lit.has(30), "level 30 did not go out")
	model.call("_toggle_all")
	equal(lit.size(), Building.stops_above_ground().size(), "levels lit at once")


func test_things_in_the_cafe() -> void:
	await _start()
	# Tea.
	var urn := _prop("TeaUrn")
	await _stand(Vector3(-14.2, 0, -8.0))
	await use(urn.get_node(^"Cups") as Interactable, "the cups")
	equal(_held().get("id"), &"tea_cup", "no cup in hand")
	await urn.call("_pour", game.player)
	equal(_held().get("title"), "Cup of tea", "after filling")
	for i: int in 4:
		(_held().get("on_use") as Callable).call(game.player)
	equal(_held().get("verb"), "", "after the last sip")
	_hands().call("discard")
	# The telescope stays dark until it gets a token.
	var viewer := _prop("Telescope")
	var station := viewer.get_node(^"Station") as PropStation
	await _stand(Vector3(-12.6, 0, -13.35))
	await use(station, "the telescope")
	equal(float(viewer.get("left")), 0.0, "time without a token")
	station.leave()
	await get_tree().create_timer(0.6).timeout
	await use(viewer.get_node(^"Dish") as Interactable, "the dish")
	await use(station, "the telescope")
	check(float(viewer.get("left")) > 80.0, "the token bought nothing")
	equal(_hands().get("item"), null, "the token should be gone")
	# The card tells the truth, and the Watcher waits for the others.
	var card: Array = Building.read_json("res://data/documents/mezzanine.json").sights.pages[0][2].columns
	viewer.set("_zoom", 1)
	for i: int in 4:
		var plate: String = ["reader", "supper", "party", "left_on"][i]
		var way := viewer.call("bearing", plate) as Vector2
		equal(card[i][1], "%d %s, %d up" % [absi(roundi(way.x)), "left" if way.x > 0.0 else "right", roundi(way.y)], "the card on " + plate)
		check(not viewer.call("others_seen"), "the Watcher came early")
		viewer.call("_turn", way - (viewer.get("_aim") as Vector2))
		await get_tree().process_frame
		await get_tree().process_frame
		check(viewer.call("has_seen", plate), "did not notice " + plate)
	check((viewer.get_node(^"Watcher") as Node3D).visible, "the Watcher should have come")
	station.leave()
	# The jukebox.
	var jukebox := _prop("Jukebox")
	jukebox.call("choose", 2)
	await wait_until(func() -> bool: return (jukebox.get("_speaker") as AudioStreamPlayer3D).playing, 8.0, "the record")
	jukebox.call("stop")
	equal(int(jukebox.get("playing")), -1, "after stopping")


func test_things_in_the_other_rooms() -> void:
	await _start()
	var fire := _prop("HangingFire")
	fire.call("_light", true)
	_prop("Globe").call("push")
	_prop("CardCatalog").call("pull", 5)
	check(Captions.showing(self).begins_with("INTERIORS"), "the card was not read out")
	_prop("Bookwall").call("_take", game.player)
	equal(_held().get("id"), &"library_book", "no book in hand")
	_hands().call("discard")
	var projector := _prop("SlideProjector")
	projector.call("_switch", true)
	for i: int in 9:
		await projector.call("advance", 1)
	equal(int(projector.get("number")), 1, "the slide after going round once")
	var beam := _prop("SignedBeam")
	for i: int in 4:
		(beam.get("_handle") as Interactable).use(game.player)
	equal(int(beam.get("signed")), 3, "names added to the beam")
	var capsule := _prop("TimeCapsule")
	var letter := capsule.get_node(^"CapsuleLetter") as Document
	check(not letter.enabled, "the letter can be read through the lid")
	capsule.call("_swing", true)
	check(letter.enabled, "the letter cannot be read")
	await get_tree().create_timer(1.2).timeout
	await game.floors.load_floor(30)
	await game.floors.load_floor(LEVEL)
	check(_prop("HangingFire").get("burning"), "the fire went out")
	check(_prop("TimeCapsule").get("is_open"), "the capsule shut itself")
	equal(int(_prop("SlideProjector").get("number")), 1, "the slide after a ride")
	equal(int(_prop("SignedBeam").get("signed")), 3, "the names after a ride")


func test_nobody_falls_off() -> void:
	await _start()
	# Walk hard at every railing.
	for from: Array in [[-15.0, 2.6, PI], [-15.0, 2.6, 0.0], [15.0, 2.6, PI], [15.0, 2.6, 0.0], [0.0, 2.6, PI], [-6.5, 3.0, PI], [-9.2, -2.0, PI / 2.0], [9.2, -2.0, -PI / 2.0]]:
		await _stand(Vector3(from[0], 0, from[1]), from[2])
		Input.action_press(&"forward")
		Input.action_press(&"sprint")
		await get_tree().create_timer(0.8).timeout
		Input.action_release(&"forward")
		Input.action_release(&"sprint")
		check(absf(game.player.global_position.y - Building.elevation(LEVEL)) < 0.1, "fell from %s" % [from])


func _start() -> void:
	await start_game()
	await game.floors.load_floor(LEVEL)
	game.elevator.place_at(LEVEL)
	await physics_frames(2)


func _prop(id: String) -> Node:
	return game.floors.floor_root.get_node("Generated/Props/" + id)


## Not `Hands.of`: naming that class here makes Godot report leaks when it quits.
func _hands() -> Node:
	return game.player.camera.get_node(^"Hands")


func _held() -> Node:
	return _hands().get("item") as Node


func _stand(at: Vector3, yaw := 0.0) -> void:
	game.player.place(at + Vector3.UP * (Building.elevation(LEVEL) + 0.02), yaw, 0.0)
	await physics_frames(4)


func _count(rules: ChessRules, depth: int) -> int:
	var total := 0
	for move: Vector2i in rules.moves():
		if depth == 1:
			total += 1
		else:
			var next := rules.copy()
			next.play(move)
			total += _count(next, depth - 1)
	return total


## Reads the first part of a position in the usual notation, top rank first.
func _position(text: String) -> ChessRules:
	var rules := ChessRules.new()
	rules.squares.fill(0)
	var rank := 7
	for row: String in text.split("/"):
		var file := 0
		for letter: String in row:
			if letter.is_valid_int():
				file += int(letter)
			else:
				var kind := "pnbrqk".find(letter.to_lower()) + 1
				rules.squares[rank * 8 + file] = kind if letter == letter.to_upper() else -kind
				file += 1
		rank -= 1
	return rules
